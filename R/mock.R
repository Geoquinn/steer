#' A provider that never leaves the machine
#'
#' Returns canned structured responses instead of calling an API. This is how
#' the package is tested, and how a researcher can rehearse a whole run --
#' prompts, batching, scoring, learning-log carry-forward, checkpointing -- for
#' free before spending a token.
#'
#' The default `responder` is deliberately naive: it assigns codes by keyword
#' overlap between the response text and the codebook labels. It is not a model
#' and its agreement statistics mean nothing. Supply your own `responder` to
#' simulate a specific failure -- a provider that omits a response, returns an
#' out-of-range code, or degrades over batches.
#'
#' @param responder A function of `(system_prompt, user_prompt, schema,
#'   schema_name)` returning the parsed structured payload. Defaults to
#'   [steer_mock_responder()].
#' @param log Whether to record every exchange, retrievable with
#'   [steer_mock_log()].
#' @return An object of class `steer_provider` with `provider = "mock"`.
#' @examples
#' p <- steer_provider_mock()
#' p
#' @export
steer_provider_mock <- function(responder = NULL, log = TRUE) {
  structure(
    list(
      provider = "mock",
      model = "mock-0",
      reasoning_effort = NULL,
      temperature = NULL,
      max_tokens = 0L,
      api_key_env = "STEER_MOCK_KEY",
      base_url = NULL,
      max_tries = 1L,
      extra = list(),
      responder = responder %||% steer_mock_responder(),
      log_env = if (isTRUE(log)) new.env(parent = emptyenv()) else NULL
    ),
    class = c("steer_provider_mock", "steer_provider")
  )
}

#' Default keyword responder for the mock provider
#'
#' @param seed Optional integer to make the assignment reproducible.
#' @return A function suitable for `steer_provider_mock(responder = )`.
#' @export
steer_mock_responder <- function(seed = NULL) {
  function(system_prompt, user_prompt, schema, schema_name) {
    if (!is.null(seed)) set.seed(seed)

    if (identical(schema_name, "steer_learning_update")) {
      return(list(
        updated_learning_log = paste0(
          "Mock learning log revised at ", format(Sys.time(), "%H:%M:%S"), ". ",
          "Prefer specific codes over general ones."
        ),
        batch_summary = "Mock batch summary.",
        batch_lessons = "- Mock lesson.",
        code_specific_adjustments = "Code 1: use sparingly.",
        examples_to_remember = "none"
      ))
    }

    ids <- mock_extract_field(user_prompt, "response_id")
    k <- mock_k_from_schema(schema)
    labels <- mock_labels_from_prompt(system_prompt, k)

    texts <- mock_extract_field(user_prompt, "response_text")
    if (length(texts) < length(ids)) {
      texts <- c(texts, rep("", length(ids) - length(texts)))
    }
    classifications <- lapply(seq_along(ids), function(i) {
      codes <- mock_match_codes(texts[[i]] %||% "", labels)
      if (!length(codes)) codes <- 1L
      list(
        response_id = ids[[i]],
        codes = as.list(as.integer(codes)),
        reasoning = "Mock keyword match.",
        uncertain = FALSE
      )
    })
    list(classifications = classifications)
  }
}

#' Exchanges recorded by a mock provider
#' @param provider A mock provider.
#' @return A list of recorded calls.
#' @export
steer_mock_log <- function(provider) {
  if (is.null(provider$log_env)) return(list())
  mget(ls(provider$log_env), envir = provider$log_env)
}

#' @keywords internal
mock_k_from_schema <- function(schema) {
  e <- schema$properties$classifications$items$properties$codes$items$enum
  if (is.null(e)) 35L else length(e)
}

#' @keywords internal
mock_labels_from_prompt <- function(system_prompt, k) {
  lines <- strsplit(system_prompt, "\n", fixed = TRUE)[[1L]]
  hits <- regmatches(lines, regexec("^([0-9]+)\\) ([^:]+)", lines))
  out <- stats::setNames(rep("", k), seq_len(k))
  for (h in hits) {
    if (length(h) == 3L) {
      code <- suppressWarnings(as.integer(h[[2L]]))
      if (!is.na(code) && code >= 1L && code <= k) out[[code]] <- trimws(h[[3L]])
    }
  }
  out
}

#' Pull a named field out of either prompt shape
#'
#' Deliberately avoids lookbehind. PCRE requires a lookbehind assertion to be
#' fixed length, so a pattern like `(?<="id"\\s?:\\s?")` is not merely slow --
#' it is rejected outright and `gregexpr()` throws. Matching the whole
#' `"field": "value"` pair and then keeping the capture group does the same job
#' with the default engine.
#'
#' @param txt The prompt.
#' @param field Field name to extract.
#' @return A character vector, one element per occurrence.
#' @keywords internal
mock_extract_field <- function(txt, field) {
  # JSON form, produced by steer_prompt_classify()
  pat <- paste0('"', field, '"[ ]*:[ ]*"([^"]*)"')
  hits <- regmatches(txt, gregexpr(pat, txt))[[1L]]
  if (length(hits)) return(trimws(sub(pat, "\\1", hits)))

  # plain-text form, produced by steer_prompt_apply()
  lines <- strsplit(txt, "\n", fixed = TRUE)[[1L]]
  prefix <- paste0("^", field, ": ")
  idx <- grep(prefix, lines)
  if (length(idx)) return(trimws(sub(prefix, "", lines[idx])))

  character(0)
}

#' @keywords internal
mock_match_codes <- function(text, labels) {
  words <- unlist(strsplit(tolower(text), "[^a-z]+"))
  words <- words[nchar(words) > 3L]
  if (!length(words)) return(integer(0))
  hit <- vapply(labels, function(lab) {
    lw <- unlist(strsplit(tolower(lab), "[^a-z]+"))
    lw <- lw[nchar(lw) > 3L]
    length(intersect(words, lw)) > 0L
  }, logical(1))
  as.integer(names(labels)[hit])
}
