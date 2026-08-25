# Build a provider request

Exported so a new backend can be tested, and so a request can be
inspected without sending it.

## Usage

``` r
steer_request(provider, system_prompt, user_prompt, schema, schema_name)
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

## Value

An `httr2` request.
