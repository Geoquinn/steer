#' Define a coding task
#'
#' A task is everything that varies between the prompts sharing one codebook:
#' the question the text answers, and the boundary rules specific to it. Several
#' near-identical scripts collapse into several short task objects.
#'
#' @param name Short identifier, e.g. `"Reasons for leaving"`.
#' @param question The prompt the text is responding to, in plain words --
#'   a survey item, an interview question, a review form's field label. Appears
#'   in the request so the model knows what it is reading.
#' @param rules Condition-specific coding rules, one per line, each beginning
#'   with `- `. This is where the boundary cases live: which code wins when a
#'   response mentions the running mate, when a comparison to the opponent is
#'   the reason rather than an aside. Carried verbatim into the prompt.
#' @param seed_log The learning log the first batch starts from. Keep it short;
#'   the point is for the model to write this itself.
#' @param focus Extra guidance for the reflection step, naming the code
#'   distinctions this task keeps getting wrong.
#'
#' @return An object of class `steer_task`.
#' @examples
#' steer_task(
#'   name = "Reasons for leaving",
#'   question = "Why did you decide to leave your last job?",
#'   rules = "- 'No room to grow' is progression, not management."
#' )
#' @export
steer_task <- function(name,
                       question,
                       rules = "",
                       seed_log = NULL,
                       focus = "") {
  if (!is_string(name)) abort_steer("`name` must be a single string.")
  if (!is_string(question)) abort_steer("`question` must be a single string.")
  seed_log <- seed_log %||% paste(
    "No prior batch-specific lessons yet.",
    "Start from the codebook.",
    paste0("For ", name, ", assign every distinct reason the response gives."),
    sep = "\n"
  )
  structure(
    list(
      name = name,
      question = question,
      rules = paste(rules, collapse = "\n"),
      seed_log = paste(seed_log, collapse = "\n"),
      focus = paste(focus, collapse = "\n")
    ),
    class = "steer_task"
  )
}

#' @export
print.steer_task <- function(x, ...) {
  cli::cli_h3("steer task {.val {x$name}}")
  cli::cli_text("{.emph {x$question}}")
  n_rules <- length(Filter(nzchar, strsplit(x$rules, "\n")[[1L]]))
  cli::cli_text("{n_rules} condition-specific rule{?s}")
  invisible(x)
}

#' Bundle training responses for a task
#'
#' The researcher-facing entry point. Point it at a data frame with an id
#' column, the response text and the expert codes, and it returns the object the
#' rest of the workflow consumes. Column names are yours to specify; nothing
#' assumes an ANES layout.
#'
#' Rows with no text, or no expert codes, are dropped with a message: a response
#' the humans could not code cannot calibrate the model.
#'
#' @param data A data frame of expert-coded responses.
#' @param id,text,codes Column names holding the identifier, the response text
#'   and the reconciled human codes.
#' @param codebook A `steer_codebook`, used to validate the codes.
#' @param task A `steer_task`.
#' @return An object of class `steer_training`.
#' @examples
#' cb <- steer_codebook(steer_codebook_template())
#' tk <- steer_task("demo", "What do you like?")
#' d <- data.frame(id = 1:2, text = c("good person", "tax policy"), codes = c("1", "2"))
#' steer_training(d, "id", "text", "codes", cb, tk)
#' @export
steer_training <- function(data, id, text, codes, codebook, task) {
  if (!is.data.frame(data)) abort_steer("`data` must be a data frame.")
  if (!inherits(codebook, "steer_codebook")) abort_steer("`codebook` must be a `steer_codebook`.")
  if (!inherits(task, "steer_task")) abort_steer("`task` must be a `steer_task`.")
  for (col in c(id, text, codes)) {
    if (!col %in% names(data)) {
      abort_steer(paste0(
        "Column `", col, "` not found. Available: ",
        paste(names(data), collapse = ", "), "."
      ))
    }
  }

  k <- steer_k(codebook)
  out <- tibble::tibble(
    response_id = as.character(data[[id]]),
    response_text = trimws(as.character(data[[text]])),
    hand_codes_raw = as.character(data[[codes]])
  )
  out$hand_codes <- vapply(
    out$hand_codes_raw,
    function(v) steer_codes_to_string(steer_parse_codes(v, k)),
    character(1), USE.NAMES = FALSE
  )

  # Warn about codes the humans used that the codebook cannot express. This
  # comes before the row filter, because a row whose only codes are out of
  # range is exactly the row that gets dropped -- diagnosing the mismatch after
  # discarding the evidence would mean the commonest case never warns at all.
  raw_all <- unlist(lapply(out$hand_codes_raw, function(v) {
    if (is.na(v)) return(integer(0))
    suppressWarnings(as.integer(regmatches(v, gregexpr("-?[0-9]+", v))[[1L]]))
  }))
  out_of_range <- sort(unique(raw_all[!is.na(raw_all) & (raw_all < 1L | raw_all > k)]))
  if (length(out_of_range)) {
    cli::cli_warn(c(
      "Expert codes outside 1:{k} were dropped: {.val {out_of_range}}.",
      i = "If these are real codes, the codebook is the wrong one for this data."
    ))
  }

  n0 <- nrow(out)
  keep <- !is.na(out$response_text) & nzchar(out$response_text) & nzchar(out$hand_codes)
  dropped <- n0 - sum(keep)
  out <- out[keep, , drop = FALSE]
  if (dropped > 0L) {
    cli::cli_alert_info(
      "Dropped {dropped} of {n0} training row{?s} with no text or no expert codes."
    )
  }
  if (!nrow(out)) abort_steer("No usable training rows remain.")

  structure(
    out[c("response_id", "response_text", "hand_codes")],
    class = c("steer_training", class(out)),
    steer_codebook = codebook,
    steer_task = task
  )
}

#' @export
print.steer_training <- function(x, ...) {
  task <- attr(x, "steer_task")
  cb <- attr(x, "steer_codebook")
  cli::cli_h3("steer training data: {.val {task$name}}")
  cli::cli_text("{nrow(x)} expert-coded responses against {steer_k(cb)} codes")
  cli::cli_text("mean codes per response: {round(mean(lengths(lapply(x$hand_codes, steer_parse_codes, k = steer_k(cb)))), 2)}")
  invisible(x)
}
