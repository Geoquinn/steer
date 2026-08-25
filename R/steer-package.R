#' steer: human-supervised LLM classification of open-ended text
#'
#' Four objects and four verbs.
#'
#' **Objects.** [steer_codebook()] holds the fixed scheme; [steer_task()] holds
#' what varies between questions sharing that scheme; [steer_provider()] points
#' at a model; [steer_training()] wraps your expert-coded rows.
#'
#' **Verbs.** [steer_train()] calibrates the model batch by batch against the
#' expert standard, [steer_classify()] applies the calibrated learning log to
#' the rest of the corpus, [steer_validate()] scores the result against
#' held-out human coding, and [steer_reliability()] produces the agreement
#' tables.
#'
#' Nothing in the package assumes a particular source of text, a particular
#' number of codes, or a particular provider. Survey responses, interview
#' transcripts, case notes and free-text feedback are all the same shape of
#' problem here. What the package does assume is the research design: expert
#' coding first, calibration second, held-out validation third.
#'
#' @keywords internal
"_PACKAGE"

## usethis namespace: start
#' @importFrom stats setNames
#' @importFrom utils head modifyList
## usethis namespace: end
NULL
