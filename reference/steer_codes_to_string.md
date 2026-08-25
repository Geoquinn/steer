# Render an integer code vector as a canonical string

The inverse of
[`steer_parse_codes()`](https://Geoquinn.github.io/steer/reference/steer_parse_codes.md).
Always ascending, deduplicated and comma separated, so two coders who
listed the same codes in a different order produce identical strings.

## Usage

``` r
steer_codes_to_string(x)
```

## Arguments

- x:

  An integer vector of codes.

## Value

A length-one character string; `""` for an empty vector.

## Examples

``` r
steer_codes_to_string(c(13L, 5L, 5L))
#> [1] "5,13"
```
