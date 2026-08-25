#' Configure a model provider
#'
#' `steer` talks to every provider through one interface. What differs between
#' them is only how a JSON schema is attached to the request and where the
#' structured result comes back, so adding a provider means adding one branch to
#' [steer_request()] and [steer_extract()] -- not touching the workflow.
#'
#' Supported out of the box:
#'
#' | `provider`  | Endpoint                | Structured output via | Key |
#' |-------------|-------------------------|-----------------------|-----|
#' | `openai`    | Responses API           | `json_schema`, strict | `OPENAI_API_KEY` |
#' | `anthropic` | Messages API            | forced tool use       | `ANTHROPIC_API_KEY` |
#' | `google`    | `generateContent`       | `responseSchema`      | `GOOGLE_API_KEY` |
#'
#' The key is read from the environment at request time and never stored in the
#' object, so a `steer_provider` is safe to save alongside results.
#'
#' @param provider One of `"openai"`, `"anthropic"`, `"google"`.
#' @param model Model identifier, e.g. `"gpt-5.5"`, `"claude-opus-4"`.
#' @param reasoning_effort Passed to providers that expose a reasoning control.
#' @param temperature Optional sampling temperature. Left `NULL` by default:
#'   these APIs are not deterministic even at zero, and pretending otherwise is
#'   worse than reporting drift (see [steer_drift()]).
#' @param max_tokens Output token ceiling for providers that require one.
#' @param api_key_env Name of the environment variable holding the key.
#' @param base_url Override the endpoint, e.g. for a proxy or a compatible
#'   gateway.
#' @param max_tries Attempts per request before giving up.
#' @param ... Extra fields merged into the request body, for provider-specific
#'   options `steer` does not model.
#'
#' @return An object of class `steer_provider`.
#' @examples
#' p <- steer_provider("openai", model = "gpt-5.5")
#' p
#' @export
steer_provider <- function(provider = c("openai", "anthropic", "google"),
                           model,
                           reasoning_effort = NULL,
                           temperature = NULL,
                           max_tokens = 16000L,
                           api_key_env = NULL,
                           base_url = NULL,
                           max_tries = 4L,
                           ...) {
  provider <- match.arg(provider)
  if (missing(model) || !is_string(model)) {
    abort_steer("`model` must be a single model identifier string.")
  }
  default_key <- c(openai = "OPENAI_API_KEY",
                   anthropic = "ANTHROPIC_API_KEY",
                   google = "GOOGLE_API_KEY")[[provider]]
  structure(
    list(
      provider = provider,
      model = model,
      reasoning_effort = reasoning_effort,
      temperature = temperature,
      max_tokens = as.integer(max_tokens),
      api_key_env = api_key_env %||% default_key,
      base_url = base_url,
      max_tries = as.integer(max_tries),
      extra = list(...)
    ),
    class = "steer_provider"
  )
}

#' @export
print.steer_provider <- function(x, ...) {
  cli::cli_h3("steer provider")
  cli::cli_text("{x$provider} / {.val {x$model}}")
  cli::cli_text("key from {.envvar {x$api_key_env}}: {if (nzchar(Sys.getenv(x$api_key_env))) 'set' else 'NOT SET'}")
  invisible(x)
}

#' Check that a provider is usable
#'
#' Verifies the key is present without sending a request. Call this before a
#' long run so a missing key fails in the first second rather than the tenth
#' minute.
#'
#' @param provider A `steer_provider`.
#' @param error Whether to raise an error (default) or return a logical.
#' @return `TRUE` invisibly, or `FALSE` when `error = FALSE`.
#' @examples
#' # a mock provider never needs a key
#' steer_check_provider(steer_provider_mock())
#'
#' # a real one reports rather than errors when asked not to
#' steer_check_provider(steer_provider("openai", model = "gpt-4o"), error = FALSE)
#' @export
steer_check_provider <- function(provider, error = TRUE) {
  stopifnot(inherits(provider, "steer_provider"))
  if (inherits(provider, "steer_provider_mock")) return(invisible(TRUE))
  key <- Sys.getenv(provider$api_key_env)
  if (!nzchar(key)) {
    if (!error) return(FALSE)
    abort_steer(paste0(
      "No API key found in the environment variable `", provider$api_key_env, "`.\n",
      "Add it to ~/.Renviron and restart R:\n  ",
      provider$api_key_env, "=sk-..."
    ), class = "steer_no_key")
  }
  invisible(TRUE)
}

#' Build a provider request
#'
#' Exported so a new backend can be tested, and so a request can be inspected
#' without sending it.
#'
#' @param provider A `steer_provider`.
#' @param system_prompt Instructions that persist across the exchange.
#' @param user_prompt The turn-specific content.
#' @param schema A JSON schema as a nested R list.
#' @param schema_name Name for the schema, surfaced to some providers.
#' @return An `httr2` request.
#' @export
steer_request <- function(provider, system_prompt, user_prompt, schema, schema_name) {
  stopifnot(inherits(provider, "steer_provider"))
  key <- Sys.getenv(provider$api_key_env)

  switch(
    provider$provider,

    openai = {
      body <- list(
        model = provider$model,
        input = list(
          list(role = "developer", content = system_prompt),
          list(role = "user", content = user_prompt)
        ),
        text = list(format = list(
          type = "json_schema", name = schema_name,
          strict = TRUE, schema = schema
        ))
      )
      if (!is.null(provider$reasoning_effort)) {
        body$reasoning <- list(effort = provider$reasoning_effort)
      }
      if (!is.null(provider$temperature)) body$temperature <- provider$temperature
      body <- utils::modifyList(body, provider$extra)
      httr2::request(provider$base_url %||% "https://api.openai.com/v1/responses") |>
        httr2::req_headers(Authorization = paste("Bearer", key)) |>
        httr2::req_body_json(body, auto_unbox = TRUE)
    },

    anthropic = {
      body <- list(
        model = provider$model,
        max_tokens = provider$max_tokens,
        system = system_prompt,
        messages = list(list(role = "user", content = user_prompt)),
        tools = list(list(
          name = schema_name,
          description = "Return the structured classification result.",
          input_schema = schema
        )),
        tool_choice = list(type = "tool", name = schema_name)
      )
      if (!is.null(provider$temperature)) body$temperature <- provider$temperature
      body <- utils::modifyList(body, provider$extra)
      httr2::request(provider$base_url %||% "https://api.anthropic.com/v1/messages") |>
        httr2::req_headers(
          `x-api-key` = key,
          `anthropic-version` = "2023-06-01"
        ) |>
        httr2::req_body_json(body, auto_unbox = TRUE)
    },

    google = {
      gen <- list(responseMimeType = "application/json",
                  responseSchema = strip_schema_for_google(schema))
      if (!is.null(provider$temperature)) gen$temperature <- provider$temperature
      body <- list(
        systemInstruction = list(parts = list(list(text = system_prompt))),
        contents = list(list(role = "user", parts = list(list(text = user_prompt)))),
        generationConfig = gen
      )
      body <- utils::modifyList(body, provider$extra)
      url <- provider$base_url %||% paste0(
        "https://generativelanguage.googleapis.com/v1beta/models/",
        provider$model, ":generateContent"
      )
      httr2::request(url) |>
        httr2::req_url_query(key = key) |>
        httr2::req_body_json(body, auto_unbox = TRUE)
    },

    abort_steer(paste0("Unsupported provider: ", provider$provider))
  )
}

#' Pull the structured payload out of a provider response
#'
#' @param provider A `steer_provider`.
#' @param body The parsed response body.
#' @return A nested R list matching the requested schema.
#' @export
steer_extract <- function(provider, body) {
  switch(
    provider$provider,

    openai = {
      txt <- body$output_text %||% ""
      if (!nzchar(txt)) {
        parts <- character(0)
        for (item in body$output %||% list()) {
          for (ci in item$content %||% list()) {
            if (!is.null(ci$text)) parts <- c(parts, ci$text)
          }
        }
        parts <- parts[nzchar(parts)]
        if (!length(parts)) {
          abort_steer("No text found in the OpenAI response.", class = "steer_parse_error")
        }
        txt <- paste(parts, collapse = "\n")
      }
      jsonlite::fromJSON(txt, simplifyVector = FALSE)
    },

    anthropic = {
      blocks <- Filter(function(b) identical(b$type, "tool_use"), body$content %||% list())
      if (!length(blocks)) {
        abort_steer("No tool_use block in the Anthropic response.", class = "steer_parse_error")
      }
      blocks[[1L]]$input
    },

    google = {
      txt <- body$candidates[[1L]]$content$parts[[1L]]$text %||% ""
      if (!nzchar(txt)) {
        abort_steer("No text found in the Google response.", class = "steer_parse_error")
      }
      jsonlite::fromJSON(txt, simplifyVector = FALSE)
    }
  )
}

#' Send one structured request and return the parsed result
#'
#' Handles retries with exponential backoff, honouring `Retry-After` when the
#' provider sends one. A rate-limit response is waited out rather than counted
#' as a failure.
#'
#' @inheritParams steer_request
#' @param quiet Suppress the per-attempt message.
#' @return A list with `parsed` (the structured payload) and `raw` (the response
#'   body as a JSON string, for the transcript).
#' @export
steer_call <- function(provider, system_prompt, user_prompt, schema, schema_name,
                       quiet = TRUE) {
  if (inherits(provider, "steer_provider_mock")) {
    parsed <- provider$responder(system_prompt, user_prompt, schema, schema_name)
    raw <- as.character(jsonlite::toJSON(parsed, auto_unbox = TRUE, null = "null"))
    if (!is.null(provider$log_env)) {
      key <- sprintf("call_%04d", length(ls(provider$log_env)) + 1L)
      assign(key, list(system_prompt = system_prompt, user_prompt = user_prompt,
                       schema_name = schema_name, parsed = parsed),
             envir = provider$log_env)
    }
    return(list(parsed = parsed, raw = raw))
  }

  steer_check_provider(provider)
  last_error <- NULL

  for (attempt in seq_len(provider$max_tries)) {
    # Only transport failures are caught here -- DNS, timeout, TLS. Status
    # codes are decided below, in plain control flow, so that a permanent
    # failure cannot be mistaken for a transient one by condition dispatch.
    resp <- tryCatch({
      req <- steer_request(provider, system_prompt, user_prompt, schema, schema_name)
      httr2::req_perform(httr2::req_error(req, is_error = function(r) FALSE))
    }, error = function(e) {
      last_error <<- e
      NULL
    })

    if (is.null(resp)) {
      if (attempt < provider$max_tries) Sys.sleep(min(30, 2^attempt))
      next
    }

    status <- httr2::resp_status(resp)
    body_txt <- tryCatch(httr2::resp_body_string(resp), error = function(e) "")

    # Rate limits and server faults are transient. Wait them out.
    if (status == 429L || status >= 500L) {
      wait <- suppressWarnings(as.numeric(httr2::resp_header(resp, "retry-after")))
      if (is.na(wait)) wait <- min(60, 2^attempt)
      if (attempt < provider$max_tries) {
        if (!quiet) cli::cli_alert_info("HTTP {status}; waiting {round(wait)}s")
        Sys.sleep(wait)
        next
      }
      abort_steer(paste0(
        "Provider returned HTTP ", status, " on all ", provider$max_tries,
        " attempts.\n", substr(body_txt, 1, 500)
      ), class = "steer_api_error")
    }

    # Any other 4xx is the request's own fault -- the model name, the key, the
    # schema. A retry sends a byte-identical request and gets a byte-identical
    # refusal, so stop now and show what the provider objected to.
    if (status >= 400L) {
      abort_steer(paste0(
        "Provider returned HTTP ", status, ". Retrying will not help; the ",
        "request itself was rejected.\n", substr(body_txt, 1, 500)
      ), class = "steer_api_error")
    }

    parsed <- tryCatch(
      steer_extract(provider, httr2::resp_body_json(resp, simplifyVector = FALSE)),
      error = function(e) {
        last_error <<- e
        NULL
      }
    )
    if (!is.null(parsed)) return(list(parsed = parsed, raw = body_txt))
    if (attempt < provider$max_tries) Sys.sleep(min(30, 2^attempt))
  }

  abort_steer(paste0(
    "Request failed after ", provider$max_tries, " attempts. Last error: ",
    conditionMessage(last_error %||% simpleError("unknown"))
  ), class = "steer_api_error")
}

#' @keywords internal
strip_schema_for_google <- function(schema) {
  # Google's responseSchema is a subset of JSON Schema: it rejects
  # additionalProperties and does not honour integer enums the way the other
  # providers do. Codes are re-validated on return regardless of provider, so
  # dropping the constraint here loses no safety.
  if (!is.list(schema)) return(schema)
  schema$additionalProperties <- NULL
  schema$strict <- NULL
  if (!is.null(schema$enum) && identical(schema$type, "integer")) schema$enum <- NULL
  if (!is.null(schema$properties)) {
    schema$properties <- lapply(schema$properties, strip_schema_for_google)
  }
  if (!is.null(schema$items)) schema$items <- strip_schema_for_google(schema$items)
  schema
}
