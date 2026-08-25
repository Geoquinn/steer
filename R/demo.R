#' A complete toy project
#'
#' Returns every object the workflow needs -- a three-code codebook, a task, a
#' handful of expert-coded training rows, an uncoded universe and a small
#' validation set -- so the package can be exercised in two lines with no data,
#' no key and no network.
#'
#' Every example in this package is built on it, which means the examples run
#' rather than sit inside `\dontrun{}`. Pair it with [steer_provider_mock()] to
#' rehearse a whole run.
#'
#' @return A list with `codebook`, `task`, `training`, `responses` and
#'   `validation`.
#'
#' @examples
#' demo <- steer_demo()
#' demo$codebook
#' demo$training
#'
#' # the whole workflow, offline
#' fit <- steer_train(demo$training, steer_provider_mock(),
#'                    batch_size = 3, batches = 2, quiet = TRUE)
#' coded <- steer_classify(demo$responses, fit, id = "id", text = "text",
#'                         quiet = TRUE)
#' head(coded)
#' @export
steer_demo <- function() {
  codebook <- steer_codebook(
    steer_codebook_template(),
    group = "group", group_label = "group_label", name = "demo"
  )
  task <- steer_task(
    name = "demo",
    question = "What is it that you like about the candidate?",
    rules = "- Use code 1 only when no more specific reason is given."
  )

  training_df <- data.frame(
    id = sprintf("T%02d", 1:12),
    text = c(
      "she is a good person",
      "his tax policy and economic plan",
      "her personality and temperament",
      "policy on taxes plus a good person",
      "he seems decent",
      "the economic policy is sound",
      "strong personality, gets things done",
      "good person with sensible policy",
      "nothing in particular",
      "her policy on the economy",
      "a decent and honest personality",
      "sound policy and a good person"
    ),
    codes = c("1", "2", "3", "1,2", "1", "2", "3", "1,2",
              "1", "2", "3", "1,2"),
    stringsAsFactors = FALSE
  )

  responses <- data.frame(
    id = sprintf("R%02d", 1:8),
    text = c(
      "a good person overall",
      "policy on tax",
      "his personality",
      "good person, good policy",
      "she is decent",
      "the tax plan",
      "strong personality",
      "nothing specific"
    ),
    stringsAsFactors = FALSE
  )

  validation <- data.frame(
    id = sprintf("R%02d", 1:4),
    human_codes = c("1", "2", "3", "1,2"),
    stringsAsFactors = FALSE
  )

  list(
    codebook = codebook,
    task = task,
    training = steer_training(training_df, "id", "text", "codes", codebook, task),
    responses = responses,
    validation = validation
  )
}
