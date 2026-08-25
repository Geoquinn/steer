#' Build the standing instructions sent with every request
#'
#' @param codebook A `steer_codebook`.
#' @param task A `steer_task`.
#' @return A length-one character string.
#' @examples
#' demo <- steer_demo()
#' cat(steer_prompt_system(demo$codebook, demo$task))
#' @export
steer_prompt_system <- function(codebook, task) {
  k <- steer_k(codebook)
  rules <- if (nzchar(task$rules)) paste0(task$rules, "\n") else ""
  paste0(
    "You are an expert research assistant applying a fixed codebook to ",
    "open-ended text.\n\n",
    "The text responds to: ", task$question, "\n\n",
    "Task: multi-label topic classification using exactly the ", k,
    "-code codebook below.\n\n",
    "Coding rules:\n",
    "- Assign every applicable code; do not force a single label.\n",
    "- Use only whole-number codes from 1 to ", k, ".\n",
    "- Do not invent codes and do not infer reasons the respondent did not give.\n",
    "- A brief response with one clear idea should receive few codes.\n",
    rules,
    "- Give short reasoning explaining why each response received its codes.\n\n",
    "Codebook:\n", steer_codebook_text(codebook)
  )
}

#' Build the classification request for one batch
#'
#' @param batch A data frame with `response_id` and `response_text`.
#' @param learning_log The cumulative log carried in from prior batches.
#' @param task A `steer_task`.
#' @return A length-one character string.
#' @export
steer_prompt_classify <- function(batch, learning_log, task) {
  payload <- jsonlite::toJSON(
    data.frame(
      response_id = batch$response_id,
      response_text = batch$response_text,
      stringsAsFactors = FALSE
    ),
    dataframe = "rows", auto_unbox = TRUE, pretty = TRUE, na = "null"
  )
  paste0(
    "Classify the following ", task$name, " responses.\n\n",
    "Do not ask for the correct answers. Make your best coding judgment using ",
    "the codebook and the current learning log.\n\n",
    "Current learning log from prior batches:\n", learning_log, "\n\n",
    "Responses to classify:\n", payload, "\n\n",
    "Return exactly one classification object for each response_id."
  )
}

#' Build the reflection request shown after the human codes are revealed
#'
#' This is the step that makes the workflow a dialogue rather than a
#' zero-shot call: the model sees where it disagreed with the expert standard
#' and rewrites its own instructions before the next batch.
#'
#' @param scored A scored batch from [steer_score_batch()].
#' @param prior_log The learning log going into this batch.
#' @param task A `steer_task`.
#' @return A length-one character string.
#' @export
steer_prompt_learn <- function(scored, prior_log, task) {
  cols <- c("batch", "response_id", "response_text", "ai_codes", "hand_codes",
            "exact_match", "missed_codes", "extra_codes", "ai_reasoning")
  cols <- intersect(cols, names(scored))
  feedback <- jsonlite::toJSON(
    as.data.frame(scored[cols], stringsAsFactors = FALSE),
    dataframe = "rows", auto_unbox = TRUE, pretty = TRUE, na = "null"
  )
  focus <- if (nzchar(task$focus)) paste0(task$focus, "\n") else ""
  paste0(
    "You are updating the coding learning log after a batch of ", task$name,
    " responses.\n\n",
    "Prior learning log:\n", prior_log, "\n\n",
    "For this batch you first guessed codes. The expert hand codes have now ",
    "been revealed. Compare them and update the learning log so future batches ",
    "match the human standard more closely.\n\n",
    "Instructions:\n",
    "- Do not memorise response IDs; derive generalisable rules.\n",
    "- Emphasise recurring corrections and boundary cases.\n",
    "- Keep the log under 2,000 words.\n",
    "- Preserve earlier lessons unless this batch contradicts them.\n",
    focus,
    "\nBatch feedback:\n", feedback, "\n\n",
    "Return the updated learning log, the batch lessons, and code-specific adjustments."
  )
}

#' Build the request used to code uncoded responses
#'
#' The trained learning log travels with every classification request. That is
#' the whole mechanism: there are no fine-tuned weights, only this text.
#'
#' @param batch A data frame with `response_id` and `response_text`.
#' @param learning_log The final log from [steer_train()].
#' @param task A `steer_task`.
#' @return A length-one character string.
#' @export
steer_prompt_apply <- function(batch, learning_log, task) {
  lines <- paste0(
    "response_id: ", batch$response_id,
    "\nresponse_text: ", batch$response_text,
    collapse = "\n\n---\n\n"
  )
  paste0(
    "Classify the following uncoded ", task$name, " responses.\n\n",
    "Apply the final learning log from the calibration run below. Treat it as ",
    "binding guidance unless it conflicts with the codebook itself.\n\n",
    "FINAL LEARNING LOG:\n", learning_log, "\n\n",
    "Reminders:\n",
    "- This is multi-label: assign every code clearly present.\n",
    "- Do not force a code the response does not justify.\n\n",
    "Responses to classify:\n", lines, "\n\n",
    "Return exactly one classification object for each response_id."
  )
}
