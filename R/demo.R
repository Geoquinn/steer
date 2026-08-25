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
    question = "What do you value most about working here?",
    rules = "- Use code 1 only when no more specific reason is given."
  )

  training_df <- data.frame(
    id = sprintf("T%02d", 1:12),
    text = c(
      "it is a good place to work",
      "the flexible leave policy",
      "my manager has a calm personality",
      "the leave policy, and it is a good place",
      "it suits me well enough",
      "the remote working policy is sensible",
      "a steady personality in a crisis",
      "a good place with a sensible policy",
      "nothing in particular",
      "their policy on training and study",
      "an honest and open personality",
      "sound policy and a good place to be"
    ),
    codes = c("1", "2", "3", "1,2", "1", "2", "3", "1,2",
              "1", "2", "3", "1,2"),
    stringsAsFactors = FALSE
  )

  responses <- data.frame(
    id = sprintf("R%02d", 1:8),
    text = c(
      "a good place overall",
      "the policy on leave",
      "my manager's personality",
      "good place, good policy",
      "it suits me",
      "the training policy",
      "a steady personality",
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
