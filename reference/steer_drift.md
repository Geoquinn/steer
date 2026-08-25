# Measure drift between a fresh run and an archived one

These APIs are not bit-for-bit deterministic, so a re-run will not
reproduce an earlier one exactly. Rather than claim determinism, measure
it: this compares a fresh classification against archived codes for the
same responses and reports how far it moved.

## Usage

``` r
steer_drift(new, old, codebook = NULL)
```

## Arguments

- new, old:

  Data frames with `response_id` and `ai_codes`.

- codebook:

  A `steer_codebook`.

## Value

A one-row tibble from
[`steer_agreement()`](https://Geoquinn.github.io/steer/reference/steer_agreement.md).

## Examples

``` r
cb <- steer_codebook(steer_codebook_template())
run_a <- data.frame(response_id = c("1", "2"), ai_codes = c("1", "2"))
run_b <- data.frame(response_id = c("1", "2"), ai_codes = c("1", "3"))

# exact_set of 0.5: one of the two responses moved between runs
steer_drift(run_a, run_b, codebook = cb)
#> # A tibble: 1 × 12
#>   comparison                 n pct_agreement kappa exact_set jaccard response_f1
#>   <chr>                  <int>         <dbl> <dbl>     <dbl>   <dbl>       <dbl>
#> 1 fresh run vs archived…     2         0.667  0.25       0.5     0.5         0.5
#> # ℹ 5 more variables: micro_precision <dbl>, micro_recall <dbl>,
#> #   micro_f1 <dbl>, mean_pred_codes <dbl>, mean_ref_codes <dbl>
```
