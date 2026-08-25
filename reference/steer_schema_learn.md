# JSON schema for a learning-log revision

Every field is a plain string. Nested arrays were tried first and caused
ragged results that broke row binding; flat text is easier for the model
to produce consistently and just as easy to read afterwards.

## Usage

``` r
steer_schema_learn()
```

## Value

A nested list suitable for
[`steer_call()`](https://Geoquinn.github.io/steer/reference/steer_call.md).
