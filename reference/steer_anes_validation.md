# Reproduce the archived ANES validation statistics for a year

Scores the archived AI codes in a consolidated workbook against its
held-out human coding, without calling any API. Use it as a regression
test: if this stops matching the published numbers, something upstream
changed.

## Usage

``` r
steer_anes_validation(anes, conditions = NULL)
```

## Arguments

- anes:

  The list returned by
  [`steer_read_anes()`](https://Geoquinn.github.io/steer/reference/steer_read_anes.md).

- conditions:

  Which conditions to score. Defaults to all.

## Value

A tibble of agreement statistics, one row per condition and level.

## Details

Like
[`steer_read_anes()`](https://Geoquinn.github.io/steer/reference/steer_read_anes.md),
this is project-specific scaffolding. The general equivalent is
[`steer_validate()`](https://Geoquinn.github.io/steer/reference/steer_validate.md),
which takes any coded data and any human-coded reference.
