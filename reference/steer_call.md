# Send one structured request and return the parsed result

Handles retries with exponential backoff, honouring `Retry-After` when
the provider sends one. A rate-limit response is waited out rather than
counted as a failure.

## Usage

``` r
steer_call(
  provider,
  system_prompt,
  user_prompt,
  schema,
  schema_name,
  quiet = TRUE
)
```

## Arguments

- provider:

  A `steer_provider`.

- system_prompt:

  Instructions that persist across the exchange.

- user_prompt:

  The turn-specific content.

- schema:

  A JSON schema as a nested R list.

- schema_name:

  Name for the schema, surfaced to some providers.

- quiet:

  Suppress the per-attempt message.

## Value

A list with `parsed` (the structured payload) and `raw` (the response
body as a JSON string, for the transcript).
