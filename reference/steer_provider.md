# Configure a model provider

`steer` talks to every provider through one interface. What differs
between them is only how a JSON schema is attached to the request and
where the structured result comes back, so adding a provider means
adding one branch to
[`steer_request()`](https://Geoquinn.github.io/steer/reference/steer_request.md)
and
[`steer_extract()`](https://Geoquinn.github.io/steer/reference/steer_extract.md)
– not touching the workflow.

## Usage

``` r
steer_provider(
  provider = c("openai", "anthropic", "google"),
  model,
  reasoning_effort = NULL,
  temperature = NULL,
  max_tokens = 16000L,
  api_key_env = NULL,
  base_url = NULL,
  max_tries = 4L,
  ...
)
```

## Arguments

- provider:

  One of `"openai"`, `"anthropic"`, `"google"`.

- model:

  Model identifier, e.g. `"gpt-5.5"`, `"claude-opus-4"`.

- reasoning_effort:

  Passed to providers that expose a reasoning control.

- temperature:

  Optional sampling temperature. Left `NULL` by default: these APIs are
  not deterministic even at zero, and pretending otherwise is worse than
  reporting drift (see
  [`steer_drift()`](https://Geoquinn.github.io/steer/reference/steer_drift.md)).

- max_tokens:

  Output token ceiling for providers that require one.

- api_key_env:

  Name of the environment variable holding the key.

- base_url:

  Override the endpoint, e.g. for a proxy or a compatible gateway.

- max_tries:

  Attempts per request before giving up.

- ...:

  Extra fields merged into the request body, for provider-specific
  options `steer` does not model.

## Value

An object of class `steer_provider`.

## Details

Supported out of the box:

|             |                   |                       |                     |
|-------------|-------------------|-----------------------|---------------------|
| `provider`  | Endpoint          | Structured output via | Key                 |
| `openai`    | Responses API     | `json_schema`, strict | `OPENAI_API_KEY`    |
| `anthropic` | Messages API      | forced tool use       | `ANTHROPIC_API_KEY` |
| `google`    | `generateContent` | `responseSchema`      | `GOOGLE_API_KEY`    |

The key is read from the environment at request time and never stored in
the object, so a `steer_provider` is safe to save alongside results.

## Examples

``` r
p <- steer_provider("openai", model = "gpt-5.5")
p
#> 
#> ── steer provider 
#> openai / "gpt-5.5"
#> key from `OPENAI_API_KEY`: NOT SET
```
