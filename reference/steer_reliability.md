# Reliability across an entire coded data set

Convenience wrapper that runs
[`steer_agreement()`](https://Geoquinn.github.io/steer/reference/steer_agreement.md)
once per group and, when the codebook carries groups, again at the
rolled-up level. This is the function that produces the reliability
tables in a paper.

## Usage

``` r
steer_reliability(
  data,
  pred,
  ref,
  codebook,
  by = NULL,
  levels = c("code", "group")
)
```

## Arguments

- data:

  A data frame.

- pred, ref:

  Column names holding the two code assignments.

- codebook:

  A `steer_codebook`.

- by:

  Optional column name to split on (a condition or question).

- levels:

  Which label spaces to report: `"code"`, `"group"` or both.

## Value

A tibble with one row per group and level.

## Examples

``` r
# Two coders, or a model and a coder, held in two columns of one data frame.
d <- data.frame(
  condition = c("A", "A", "B", "B"),
  coder_1   = c("1", "1,2", "2", "3"),
  coder_2   = c("1", "2",   "2", "1")
)
steer_reliability(d, pred = "coder_1", ref = "coder_2",
                  codebook = steer_codebook(steer_codebook_template()),
                  by = "condition")
#> # A tibble: 2 × 14
#>   comparison             n pct_agreement kappa exact_set jaccard response_f1
#>   <chr>              <int>         <dbl> <dbl>     <dbl>   <dbl>       <dbl>
#> 1 coder_1 vs coder_2     2         0.833  0.7        0.5    0.75       0.833
#> 2 coder_1 vs coder_2     2         0.667  0.25       0.5    0.5        0.5  
#> # ℹ 7 more variables: micro_precision <dbl>, micro_recall <dbl>,
#> #   micro_f1 <dbl>, mean_pred_codes <dbl>, mean_ref_codes <dbl>, level <chr>,
#> #   condition <chr>
```
