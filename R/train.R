#' Calibrate a model against expert-coded training data
#'
#' The heart of the workflow. Training data is split into batches. For each
#' batch the model codes blind, its codes are scored against the reconciled
#' expert standard, the disagreements are shown to it, and it rewrites a
#' cumulative learning log that is carried into the next batch. After the last
#' batch the log is the trained artifact, and [steer_classify()] applies it to
#' the full response universe.
#'
#' This is prompt calibration, not fine-tuning. No weights change. Everything
#' the model learned lives in a piece of text you can read, edit, version and
#' publish -- which is the point, and also the limit: a log calibrated against
#' one model is not automatically valid for another. [steer_classify()] warns
#' when you cross that line.
#'
#' @param training A `steer_training` object.
#' @param provider A `steer_provider`.
#' @param batch_size Responses per batch. Ten keeps each reflection specific
#'   enough to be useful.
#' @param batches Maximum number of batches. `Inf` uses all the data.
#' @param review Pause after each batch for the researcher to read and optionally
#'   edit the learning log before continuing. Requires an interactive session.
#' @param sleep Seconds to wait between batches.
#' @param quiet Suppress progress output.
#' @param on_batch Optional function called after each batch with the running
#'   `steer_fit`; useful for custom logging or checkpointing.
#'
#' @return An object of class `steer_fit` containing the final learning log, the
#'   per-response results, per-batch metrics, the full dialogue transcript and a
#'   run manifest.
#'
#' @seealso [steer_classify()], [steer_transcript()]
#' @examples
#' demo <- steer_demo()
#'
#' # The mock provider runs the whole loop offline. Its agreement numbers are
#' # meaningless; what it shows is the mechanism.
#' fit <- steer_train(demo$training, steer_provider_mock(),
#'                    batch_size = 3, batches = 2, quiet = TRUE)
#' fit
#'
#' # the model's own instructions, rewritten after each batch
#' steer_transcript(fit)[c("batch", "batch_lessons")]
#' @export
steer_train <- function(training,
                        provider,
                        batch_size = 10L,
                        batches = 20L,
                        review = FALSE,
                        sleep = 0,
                        quiet = FALSE,
                        on_batch = NULL) {
  if (!inherits(training, "steer_training")) {
    abort_steer("`training` must come from `steer_training()`.")
  }
  stopifnot(inherits(provider, "steer_provider"))
  steer_check_provider(provider)
  if (isTRUE(review) && !interactive()) {
    cli::cli_warn("`review = TRUE` needs an interactive session; continuing without pauses.")
    review <- FALSE
  }

  codebook <- attr(training, "steer_codebook")
  task <- attr(training, "steer_task")
  k <- steer_k(codebook)

  n_use <- if (is.finite(batches)) min(nrow(training), batch_size * batches) else nrow(training)
  dat <- training[seq_len(n_use), , drop = FALSE]
  idx <- chunk_indices(nrow(dat), batch_size)

  system_prompt <- steer_prompt_system(codebook, task)
  schema_c <- steer_schema_classify(k)
  schema_l <- steer_schema_learn()
  learning_log <- task$seed_log

  results <- vector("list", length(idx))
  metrics <- vector("list", length(idx))
  transcript <- vector("list", length(idx))

  if (!quiet) {
    cli::cli_h2("Calibrating: {task$name}")
    cli::cli_alert_info(
      "{nrow(dat)} responses in {length(idx)} batches of {batch_size} against {k} codes"
    )
  }

  for (b in seq_along(idx)) {
    batch <- dat[idx[[b]], , drop = FALSE]
    prior_log <- learning_log

    # 1. blind classification. The prompt is built here rather than inside the
    # transcript tibble below: tibble() evaluates its arguments in a data mask,
    # where `batch` would resolve to the column of batch numbers rather than to
    # this data frame.
    class_prompt <- steer_prompt_classify(batch, prior_log, task)
    call_c <- steer_call(
      provider, system_prompt, class_prompt,
      schema_c, "steer_classification"
    )
    coded <- steer_parse_classifications(call_c$parsed, k)
    scored <- steer_score_batch(batch, coded, k = k, batch_number = b)

    # 2. reveal the human codes and let the model revise its own instructions
    call_l <- steer_call(
      provider, system_prompt,
      steer_prompt_learn(scored, prior_log, task),
      schema_l, "steer_learning_update"
    )
    learning_log <- safe_chr(call_l$parsed$updated_learning_log %||% learning_log)

    results[[b]] <- scored
    metrics[[b]] <- steer_summarise_batch(scored)
    transcript[[b]] <- tibble::tibble(
      batch = b,
      prior_learning_log = prior_log,
      classification_prompt = class_prompt,
      classification_json = call_c$raw,
      learning_json = call_l$raw,
      batch_summary = safe_chr(call_l$parsed$batch_summary),
      batch_lessons = safe_chr(call_l$parsed$batch_lessons),
      code_adjustments = safe_chr(call_l$parsed$code_specific_adjustments),
      examples = safe_chr(call_l$parsed$examples_to_remember),
      updated_learning_log = learning_log
    )

    if (!quiet) {
      m <- metrics[[b]]
      cli::cli_alert_success(
        "batch {b}/{length(idx)}  exact {sprintf('%.2f', m$exact_match_rate)}  kappa {sprintf('%.3f', m$mean_kappa)}"
      )
    }

    if (is.function(on_batch)) {
      on_batch(new_steer_fit(learning_log, results[seq_len(b)], metrics[seq_len(b)],
                             transcript[seq_len(b)], codebook, task, provider,
                             batch_size, complete = FALSE))
    }

    if (isTRUE(review)) {
      learning_log <- steer_review_log(learning_log, b, metrics[[b]])
      if (identical(learning_log, "__steer_stop__")) {
        cli::cli_alert_warning("Stopped at batch {b} by request.")
        results <- results[seq_len(b)]; metrics <- metrics[seq_len(b)]
        transcript <- transcript[seq_len(b)]
        break
      }
      transcript[[b]]$updated_learning_log <- learning_log
    }

    if (sleep > 0 && b < length(idx)) Sys.sleep(sleep)
  }

  fit <- new_steer_fit(learning_log, results, metrics, transcript,
                       codebook, task, provider, batch_size, complete = TRUE)
  if (!quiet) {
    overall <- steer_fit_agreement(fit)
    cli::cli_alert_info(
      "Calibration complete. Training-set kappa {sprintf('%.3f', overall$kappa)}, micro-F1 {sprintf('%.3f', overall$micro_f1)}."
    )
  }
  fit
}

#' Turn a provider's structured reply into a tidy data frame
#'
#' Every returned code passes through [steer_parse_codes()], so a model that
#' ignores the schema cannot inject an out-of-range code into the results.
#'
#' @param parsed The `parsed` element from [steer_call()].
#' @param k Size of the label space.
#' @return A tibble with `response_id`, `ai_codes`, `ai_reasoning`, `uncertain`.
#' @export
steer_parse_classifications <- function(parsed, k) {
  items <- parsed$classifications %||% list()
  if (!length(items)) {
    return(tibble::tibble(
      response_id = character(0), ai_codes = character(0),
      ai_reasoning = character(0), uncertain = logical(0)
    ))
  }
  tibble::tibble(
    response_id = vapply(items, function(it) safe_chr(it$response_id), character(1)),
    ai_codes = vapply(items, function(it) {
      steer_codes_to_string(steer_parse_codes(
        paste(unlist(it$codes %||% list()), collapse = ","), k
      ))
    }, character(1)),
    ai_reasoning = vapply(items, function(it) safe_chr(it$reasoning %||% NA), character(1)),
    uncertain = vapply(items, function(it) isTRUE(it$uncertain), logical(1))
  )
}

#' Score one batch against the expert standard
#'
#' @param batch The batch sent, with `response_id`, `response_text`, `hand_codes`.
#' @param coded The parsed model output.
#' @param k Size of the label space.
#' @param batch_number Batch number, recorded in the result.
#' @return A tibble, one row per response.
#' @export
steer_score_batch <- function(batch, coded, k, batch_number = NA_integer_) {
  out <- merge(
    as.data.frame(batch[c("response_id", "response_text", "hand_codes")],
                  stringsAsFactors = FALSE),
    as.data.frame(coded, stringsAsFactors = FALSE),
    by = "response_id", all.x = TRUE, sort = FALSE
  )
  out$ai_codes <- ifelse(is.na(out$ai_codes), "", out$ai_codes)
  ai <- lapply(out$ai_codes, steer_parse_codes, k = k)
  hc <- lapply(out$hand_codes, steer_parse_codes, k = k)

  tibble::tibble(
    batch = as.integer(batch_number),
    response_id = out$response_id,
    response_text = out$response_text,
    ai_codes = out$ai_codes,
    hand_codes = out$hand_codes,
    exact_match = mapply(setequal, ai, hc),
    precision = mapply(function(a, h) if (!length(a)) NA_real_ else length(intersect(a, h)) / length(a), ai, hc),
    recall = mapply(function(a, h) if (!length(h)) NA_real_ else length(intersect(a, h)) / length(h), ai, hc),
    f1 = mapply(response_f1_one, ai, hc),
    kappa = mapply(function(a, h) {
      disagree <- length(setdiff(a, h)) + length(setdiff(h, a))
      po <- (k - disagree) / k
      pe <- (length(a) / k) * (length(h) / k) + (1 - length(a) / k) * (1 - length(h) / k)
      if (pe >= 1) NA_real_ else (po - pe) / (1 - pe)
    }, ai, hc),
    missed_codes = mapply(function(a, h) steer_codes_to_string(setdiff(h, a)), ai, hc),
    extra_codes = mapply(function(a, h) steer_codes_to_string(setdiff(a, h)), ai, hc),
    ai_reasoning = out$ai_reasoning %||% NA_character_,
    uncertain = out$uncertain %||% NA
  )
}

#' @keywords internal
steer_summarise_batch <- function(scored) {
  tibble::tibble(
    batch = scored$batch[[1L]],
    n = nrow(scored),
    exact_match_rate = mean(scored$exact_match, na.rm = TRUE),
    mean_precision = mean(scored$precision, na.rm = TRUE),
    mean_recall = mean(scored$recall, na.rm = TRUE),
    mean_f1 = mean(scored$f1, na.rm = TRUE),
    mean_kappa = mean(scored$kappa, na.rm = TRUE),
    n_uncertain = sum(scored$uncertain %in% TRUE)
  )
}

#' @keywords internal
steer_review_log <- function(learning_log, b, metrics) {
  cli::cli_h3("Batch {b} review")
  cli::cli_text("exact {sprintf('%.2f', metrics$exact_match_rate)}, kappa {sprintf('%.3f', metrics$mean_kappa)}")
  cat("\n--- current learning log ---\n", learning_log, "\n---\n\n", sep = "")
  ans <- readline("[Enter] continue, [e] edit the log, [q] stop: ")
  if (identical(tolower(trimws(ans)), "q")) return("__steer_stop__")
  if (identical(tolower(trimws(ans)), "e")) {
    edited <- utils::edit(learning_log)
    if (is.character(edited) && length(edited)) {
      return(paste(edited, collapse = "\n"))
    }
  }
  learning_log
}

#' @keywords internal
new_steer_fit <- function(learning_log, results, metrics, transcript,
                          codebook, task, provider, batch_size, complete) {
  structure(
    list(
      learning_log = learning_log,
      results = do.call(rbind, results),
      metrics = do.call(rbind, metrics),
      transcript = do.call(rbind, transcript),
      codebook = codebook,
      task = task,
      provider = provider,
      manifest = tibble::tibble(
        item = c("provider", "model", "reasoning_effort", "batch_size",
                 "n_batches", "codebook", "codebook_hash", "log_hash",
                 "task", "run_time", "steer_version", "complete"),
        value = c(
          provider$provider, provider$model,
          as.character(provider$reasoning_effort %||% ""),
          as.character(batch_size), as.character(length(metrics)),
          attr(codebook, "steer_name"),
          hash_string(steer_codebook_text(codebook)),
          hash_string(learning_log), task$name,
          format(Sys.time(), "%Y-%m-%d %H:%M:%S %Z"),
          tryCatch(as.character(utils::packageVersion("steer")),
                   error = function(e) "dev"),
          as.character(complete)
        )
      )
    ),
    class = "steer_fit"
  )
}

#' Overall agreement on the training data
#' @param fit A `steer_fit`.
#' @param level `"code"` or `"group"`.
#' @return A one-row tibble from [steer_agreement()].
#' @examples
#' fit <- steer_train(steer_demo()$training, steer_provider_mock(),
#'                    batch_size = 3, batches = 2, quiet = TRUE)
#' steer_fit_agreement(fit)
#' @export
steer_fit_agreement <- function(fit, level = c("code", "group")) {
  level <- match.arg(level)
  k <- steer_k(fit$codebook)
  ai <- lapply(fit$results$ai_codes, steer_parse_codes, k = k)
  hc <- lapply(fit$results$hand_codes, steer_parse_codes, k = k)
  if (level == "group") {
    ai <- lapply(ai, function(v) steer_to_group(fit$codebook, v))
    hc <- lapply(hc, function(v) steer_to_group(fit$codebook, v))
    k <- length(unique(fit$codebook$group))
  }
  steer_agreement(ai, hc, k = k, label = "model vs expert standard")
}

#' The dialogue transcript
#'
#' Every prompt, every raw response and every revision of the learning log, in
#' order. This is what makes a run auditable after the fact, and what you cite
#' when a reviewer asks how the model was calibrated.
#'
#' @param fit A `steer_fit`.
#' @return A tibble, one row per batch.
#' @examples
#' fit <- steer_train(steer_demo()$training, steer_provider_mock(),
#'                    batch_size = 3, batches = 1, quiet = TRUE)
#' names(steer_transcript(fit))
#' @export
steer_transcript <- function(fit) {
  stopifnot(inherits(fit, "steer_fit"))
  fit$transcript
}

#' @export
print.steer_fit <- function(x, ...) {
  cli::cli_h3("steer fit: {.val {x$task$name}}")
  cli::cli_text("{x$provider$provider}/{x$provider$model}, {nrow(x$metrics)} batches, {nrow(x$results)} responses")
  a <- steer_fit_agreement(x)
  cli::cli_text("training kappa {sprintf('%.3f', a$kappa)} | micro-F1 {sprintf('%.3f', a$micro_f1)} | exact {sprintf('%.2f', a$exact_set)}")
  cli::cli_text("learning log: {nchar(x$learning_log)} characters")
  invisible(x)
}
