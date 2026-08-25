#' JSON schema for a batch of classifications
#'
#' Constrains the model to return one object per response, with codes drawn from
#' an integer enumeration of `1:k`. The enumeration is the first line of
#' defence against invented codes; [steer_parse_codes()] is the second, applied
#' to every returned value regardless of what the provider promised.
#'
#' @param k Size of the label space.
#' @param reasoning Whether to require a short justification per response.
#'   Costs tokens, but it is what makes a coding decision auditable.
#' @return A nested list suitable for [steer_call()].
#' @examples
#' s <- steer_schema_classify(k = 3)
#' # the model may only return codes from this enumeration
#' s$properties$classifications$items$properties$codes$items$enum
#' @export
steer_schema_classify <- function(k, reasoning = TRUE) {
  k <- as.integer(k)
  props <- list(
    response_id = list(type = "string"),
    codes = list(
      type = "array",
      items = list(type = "integer", enum = as.list(seq_len(k)))
    )
  )
  required <- list("response_id", "codes")
  if (reasoning) {
    props$reasoning <- list(type = "string")
    props$uncertain <- list(type = "boolean")
    required <- c(required, list("reasoning", "uncertain"))
  }
  list(
    type = "object",
    properties = list(
      classifications = list(
        type = "array",
        items = list(
          type = "object",
          properties = props,
          required = required,
          additionalProperties = FALSE
        )
      )
    ),
    required = list("classifications"),
    additionalProperties = FALSE
  )
}

#' JSON schema for a learning-log revision
#'
#' Every field is a plain string. Nested arrays were tried first and caused
#' ragged results that broke row binding; flat text is easier for the model to
#' produce consistently and just as easy to read afterwards.
#'
#' @return A nested list suitable for [steer_call()].
#' @export
steer_schema_learn <- function() {
  list(
    type = "object",
    properties = list(
      updated_learning_log      = list(type = "string"),
      batch_summary             = list(type = "string"),
      batch_lessons             = list(type = "string"),
      code_specific_adjustments = list(type = "string"),
      examples_to_remember      = list(type = "string")
    ),
    required = list(
      "updated_learning_log", "batch_summary", "batch_lessons",
      "code_specific_adjustments", "examples_to_remember"
    ),
    additionalProperties = FALSE
  )
}
