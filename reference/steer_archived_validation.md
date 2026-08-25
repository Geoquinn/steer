# Reproduce the archived validation statistics for a year

Scores the archived AI codes in a unified workbook against its held-out
human coding, without calling any API. Use it as a regression test: if
this stops matching the published numbers, something upstream changed.

## Usage

``` r
steer_archived_validation(anes, conditions = NULL)
```

## Arguments

- anes:

  The list returned by
  [`steer_read_unified()`](https://Geoquinn.github.io/steer/reference/steer_read_unified.md).

- conditions:

  Which conditions to score. Defaults to all.

## Value

A tibble of agreement statistics, one row per condition and level.
