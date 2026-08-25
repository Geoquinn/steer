# A provider that never leaves the machine

Returns canned structured responses instead of calling an API. This is
how the package is tested, and how a researcher can rehearse a whole run
– prompts, batching, scoring, learning-log carry-forward, checkpointing
– for free before spending a token.

## Usage

``` r
steer_provider_mock(responder = NULL, log = TRUE)
```

## Arguments

- responder:

  A function of `(system_prompt, user_prompt, schema, schema_name)`
  returning the parsed structured payload. Defaults to
  [`steer_mock_responder()`](https://Geoquinn.github.io/steer/reference/steer_mock_responder.md).

- log:

  Whether to record every exchange, retrievable with
  [`steer_mock_log()`](https://Geoquinn.github.io/steer/reference/steer_mock_log.md).

## Value

An object of class `steer_provider` with `provider = "mock"`.

## Details

The default `responder` is deliberately naive: it assigns codes by
keyword overlap between the response text and the codebook labels. It is
not a model and its agreement statistics mean nothing. Supply your own
`responder` to simulate a specific failure – a provider that omits a
response, returns an out-of-range code, or degrades over batches.

## Examples

``` r
p <- steer_provider_mock()
p
#> 
#> ── steer provider 
#> mock / "mock-0"
#> key from `STEER_MOCK_KEY`: NOT SET
```
