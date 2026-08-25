# Pull a named field out of either prompt shape

Deliberately avoids lookbehind. PCRE requires a lookbehind assertion to
be fixed length, so a pattern like `(?<="id"\\s?:\\s?")` is not merely
slow – it is rejected outright and
[`gregexpr()`](https://rdrr.io/r/base/grep.html) throws. Matching the
whole `"field": "value"` pair and then keeping the capture group does
the same job with the default engine.

## Usage

``` r
mock_extract_field(txt, field)
```

## Arguments

- txt:

  The prompt.

- field:

  Field name to extract.

## Value

A character vector, one element per occurrence.
