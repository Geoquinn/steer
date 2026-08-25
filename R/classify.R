#' Apply a calibrated learning log to the full response universe
#'
#' Takes the trained artifact from [steer_train()] and codes every remaining
#' response with it. This is the long, expensive stage -- thousands of responses,
#' hundreds of requests -- so it checkpoints after every batch and can be
#' resumed. A crash in hour three costs one batch, not the run.
#'
#' @param data A data frame of uncoded responses.
#' @param fit A `steer_fit` from [steer_train()], or a character learning log
#'   together with `codebook` and `task`.
#' @param id,text Column names holding the identifier and the response text.
#' @param codebook,task Required only when `fit` is a bare learning log.
#' @param provider A `steer_provider`. Defaults to the one used for training;
#'   supplying a different one triggers a warning, because a log calibrated
#'   against one model is not automatically valid for another.
#' @param batch_size Responses per request.
#' @param checkpoint Path to an `.rds` file for resumable progress. `NULL`
#'   disables checkpointing.
#' @param resume Re-use an existing checkpoint and code only what is missing.
#' @param sleep Seconds between requests.
#' @param quiet Suppress progress output.
#'
#' @return An object of class `steer_coded`: a tibble of coded responses with
#'   the run manifest attached.
#' @seealso [steer_train()], [steer_validate()], [steer_drift()]
#' @examples
#' demo <- steer_demo()
#' fit <- steer_train(demo$training, steer_provider_mock(),
#'                    batch_size = 3, batches = 2, quiet = TRUE)
#'
#' coded <- steer_classify(demo$responses, fit, id = "id", text = "text",
#'                         batch_size = 4, quiet = TRUE)
#' coded
#'
#' # Long runs checkpoint after every batch and resume where they stopped.
#' cp <- file.path(tempdir(), "steer_demo.rds")
#' coded <- steer_classify(demo$responses, fit, id = "id", text = "text",
#'                         checkpoint = cp, quiet = TRUE)
#' file.remove(cp)
#' @export
steer_classify <- function(data,
                           fit,
                           id,
                           text,
                           codebook = NULL,
                           task = NULL,
                           provider = NULL,
                           batch_size = 25L,
                           checkpoint = NULL,
                           resume = TRUE,
                           sleep = 0,
                           quiet = FALSE) {
  if (inherits(fit, "steer_fit")) {
    learning_log <- fit$learning_log
    codebook <- codebook %||% fit$codebook
    task <- task %||% fit$task
    trained_with <- fit$provider
  } else if (is_string(fit)) {
    learning_log <- fit
    trained_with <- NULL
    if (is.null(codebook) || is.null(task)) {
      abort_steer("When `fit` is a bare learning log, supply `codebook` and `task` too.")
    }
  } else {
    abort_steer("`fit` must be a `steer_fit` or a learning-log string.")
  }

  provider <- provider %||% trained_with
  if (is.null(provider)) abort_steer("No `provider` supplied and none stored in `fit`.")
  stopifnot(inherits(provider, "steer_provider"))
  steer_check_provider(provider)

  if (!is.null(trained_with) &&
      !identical(trained_with$model, provider$model)) {
    cli::cli_warn(c(
      "The learning log was calibrated on {.val {trained_with$model}} but you are classifying with {.val {provider$model}}.",
      i = "That is a portability test, not a replication. Re-run {.fn steer_train} on the new model for a like-for-like result."
    ))
  }

  for (col in c(id, text)) {
    if (!col %in% names(data)) {
      abort_steer(paste0("Column `", col, "` not found in `data`."))
    }
  }
  k <- steer_k(codebook)

  work <- tibble::tibble(
    response_id = as.character(data[[id]]),
    response_text = trimws(as.character(data[[text]]))
  )
  n0 <- nrow(work)
  work <- work[!is.na(work$response_text) & nzchar(work$response_text), , drop = FALSE]
  if (n0 > nrow(work) && !quiet) {
    cli::cli_alert_info("Skipped {n0 - nrow(work)} row{?s} with no response text.")
  }

  done <- NULL
  if (!is.null(checkpoint) && isTRUE(resume) && file.exists(checkpoint)) {
    done <- readRDS(checkpoint)
    already <- intersect(done$response_id, work$response_id)
    work <- work[!work$response_id %in% already, , drop = FALSE]
    if (!quiet) {
      cli::cli_alert_info("Resuming: {length(already)} already coded, {nrow(work)} to go.")
    }
  }

  system_prompt <- steer_prompt_system(codebook, task)
  schema <- steer_schema_classify(k)
  idx <- chunk_indices(nrow(work), batch_size)

  if (!quiet && length(idx)) {
    cli::cli_h2("Classifying: {task$name}")
    cli::cli_alert_info("{nrow(work)} responses in {length(idx)} batches of {batch_size}")
  }

  acc <- list()
  for (b in seq_along(idx)) {
    batch <- work[idx[[b]], , drop = FALSE]
    call <- steer_call(
      provider, system_prompt,
      steer_prompt_apply(batch, learning_log, task),
      schema, "steer_full_classification"
    )
    coded <- steer_parse_classifications(call$parsed, k)
    merged <- merge(
      as.data.frame(batch, stringsAsFactors = FALSE),
      as.data.frame(coded, stringsAsFactors = FALSE),
      by = "response_id", all.x = TRUE, sort = FALSE
    )
    merged$ai_codes <- ifelse(is.na(merged$ai_codes), "", merged$ai_codes)
    merged$batch <- b
    acc[[length(acc) + 1L]] <- tibble::as_tibble(merged)

    if (!is.null(checkpoint)) {
      saveRDS(rbind(done, do.call(rbind, acc)), checkpoint)
    }
    if (!quiet && (b %% 10L == 0L || b == length(idx))) {
      cli::cli_alert_success("batch {b}/{length(idx)}")
    }
    if (sleep > 0 && b < length(idx)) Sys.sleep(sleep)
  }

  out <- rbind(done, do.call(rbind, acc))
  if (is.null(out) || !nrow(out)) abort_steer("Nothing was coded.")

  missing_codes <- sum(!nzchar(out$ai_codes))
  if (missing_codes > 0L && !quiet) {
    cli::cli_alert_warning(
      "{missing_codes} response{?s} came back with no codes; re-run with `resume = TRUE` to retry."
    )
  }
  if (isTRUE(attr(codebook, "steer_has_groups"))) {
    out$ai_groups <- vapply(out$ai_codes, function(v) {
      steer_codes_to_string(steer_to_group(codebook, steer_parse_codes(v, k)))
    }, character(1), USE.NAMES = FALSE)
  }
  out$n_codes <- vapply(out$ai_codes, function(v) length(steer_parse_codes(v, k)),
                        integer(1), USE.NAMES = FALSE)

  structure(
    tibble::as_tibble(out),
    class = c("steer_coded", class(tibble::as_tibble(out))),
    steer_codebook = codebook,
    steer_task = task,
    steer_provider = provider,
    steer_log_hash = hash_string(learning_log)
  )
}

#' Validate a coded database against held-out human coding
#'
#' The test that matters. Training-set agreement shows the model can be
#' calibrated; this shows whether the calibration generalises to responses it
#' never saw during training.
#'
#' @param coded A `steer_coded` object, or a data frame with `response_id` and
#'   `ai_codes`.
#' @param validation A data frame of independently human-coded responses.
#' @param id,codes Column names in `validation`.
#' @param codebook A `steer_codebook`. Taken from `coded` when available.
#' @param levels Which label spaces to report.
#'
#' @return A tibble of agreement statistics, with the matched per-response
#'   comparison attached as the `"detail"` attribute.
#' @examples
#' demo <- steer_demo()
#' fit <- steer_train(demo$training, steer_provider_mock(),
#'                    batch_size = 3, batches = 2, quiet = TRUE)
#' coded <- steer_classify(demo$responses, fit, id = "id", text = "text",
#'                         quiet = TRUE)
#'
#' steer_validate(coded, demo$validation, id = "id", codes = "human_codes")
#' @export
steer_validate <- function(coded, validation, id, codes,
                           codebook = NULL, levels = c("code", "group")) {
  codebook <- codebook %||% attr(coded, "steer_codebook")
  if (is.null(codebook)) abort_steer("Supply a `codebook`.")
  k <- steer_k(codebook)

  ref <- tibble::tibble(
    response_id = as.character(validation[[id]]),
    human_codes = as.character(validation[[codes]])
  )
  joined <- merge(
    as.data.frame(coded[c("response_id", "ai_codes")], stringsAsFactors = FALSE),
    as.data.frame(ref, stringsAsFactors = FALSE),
    by = "response_id", sort = FALSE
  )
  unmatched <- nrow(ref) - nrow(joined)
  if (unmatched > 0L) {
    cli::cli_alert_warning(
      "{unmatched} validation response{?s} had no match in the coded data and {?was/were} excluded."
    )
  }
  if (!nrow(joined)) abort_steer("No validation responses matched the coded data.")

  levels <- match.arg(levels, c("code", "group"), several.ok = TRUE)
  if ("group" %in% levels && !isTRUE(attr(codebook, "steer_has_groups"))) {
    levels <- setdiff(levels, "group")
  }

  ai <- lapply(joined$ai_codes, steer_parse_codes, k = k)
  hu <- lapply(joined$human_codes, steer_parse_codes, k = k)

  rows <- list()
  if ("code" %in% levels) {
    r <- steer_agreement(ai, hu, k = k, label = "coded database vs validation coder")
    r$level <- "code"
    rows[[length(rows) + 1L]] <- r
  }
  if ("group" %in% levels) {
    g <- length(unique(codebook$group))
    r <- steer_agreement(
      lapply(ai, function(v) steer_to_group(codebook, v)),
      lapply(hu, function(v) steer_to_group(codebook, v)),
      k = g, label = "coded database vs validation coder"
    )
    r$level <- "group"
    rows[[length(rows) + 1L]] <- r
  }

  out <- do.call(rbind, rows)
  attr(out, "detail") <- tibble::as_tibble(joined)
  out
}

#' Measure drift between a fresh run and an archived one
#'
#' These APIs are not bit-for-bit deterministic, so a re-run will not reproduce
#' an earlier one exactly. Rather than claim determinism, measure it: this
#' compares a fresh classification against archived codes for the same
#' responses and reports how far it moved.
#'
#' @param new,old Data frames with `response_id` and `ai_codes`.
#' @param codebook A `steer_codebook`.
#' @return A one-row tibble from [steer_agreement()].
#' @examples
#' cb <- steer_codebook(steer_codebook_template())
#' run_a <- data.frame(response_id = c("1", "2"), ai_codes = c("1", "2"))
#' run_b <- data.frame(response_id = c("1", "2"), ai_codes = c("1", "3"))
#'
#' # exact_set of 0.5: one of the two responses moved between runs
#' steer_drift(run_a, run_b, codebook = cb)
#' @export
steer_drift <- function(new, old, codebook = NULL) {
  codebook <- codebook %||% attr(new, "steer_codebook")
  if (is.null(codebook)) abort_steer("Supply a `codebook`.")
  k <- steer_k(codebook)
  j <- merge(
    as.data.frame(new[c("response_id", "ai_codes")], stringsAsFactors = FALSE),
    as.data.frame(old[c("response_id", "ai_codes")], stringsAsFactors = FALSE),
    by = "response_id", suffixes = c("_new", "_old"), sort = FALSE
  )
  if (!nrow(j)) abort_steer("No shared response ids between the two runs.")
  steer_agreement(
    lapply(j$ai_codes_new, steer_parse_codes, k = k),
    lapply(j$ai_codes_old, steer_parse_codes, k = k),
    k = k, label = "fresh run vs archived run"
  )
}

#' @export
print.steer_coded <- function(x, ...) {
  task <- attr(x, "steer_task")
  cli::cli_h3("steer coded data: {.val {task$name}}")
  cli::cli_text("{nrow(x)} responses, mean {round(mean(x$n_codes), 2)} codes each")
  blank <- sum(!nzchar(x$ai_codes))
  if (blank) cli::cli_text("{blank} with no codes assigned")
  invisible(x)
}
