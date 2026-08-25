# Turn a provider's structured reply into a tidy data frame

Every returned code passes through
[`steer_parse_codes()`](https://Geoquinn.github.io/steer/reference/steer_parse_codes.md),
so a model that ignores the schema cannot inject an out-of-range code
into the results.

## Usage

``` r
steer_parse_classifications(parsed, k)
```

## Arguments

- parsed:

  The `parsed` element from
  [`steer_call()`](https://Geoquinn.github.io/steer/reference/steer_call.md).

- k:

  Size of the label space.

## Value

A tibble with `response_id`, `ai_codes`, `ai_reasoning`, `uncertain`.
