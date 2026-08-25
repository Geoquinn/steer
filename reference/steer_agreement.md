# Multi-label agreement between two sets of codes

Open-ended coding is a multi-label problem: one response can carry a
policy reason, a character judgment and a comparison to the other
candidate at once. Single-label statistics do not apply, so
`steer_agreement()` reports the family of measures that do, computed by
one implementation used at every stage of the workflow – human against
human, model against the reconciled standard, and the finished database
against held-out human coding.

## Usage

``` r
steer_agreement(pred, ref, k, label = NA_character_)
```

## Arguments

- pred, ref:

  Lists of integer vectors, the same length. `pred` is the assignment
  being evaluated (the model, or coder 1); `ref` is the standard it is
  compared against (the human benchmark, or coder 2). Character vectors
  are parsed with
  [`steer_parse_codes()`](https://Geoquinn.github.io/steer/reference/steer_parse_codes.md).

- k:

  Size of the label space.

- label:

  Optional description carried into the result.

## Value

A one-row tibble: `n`, `pct_agreement`, `kappa`, `exact_set`, `jaccard`,
`response_f1`, `micro_precision`, `micro_recall`, `micro_f1`,
`mean_pred_codes`, `mean_ref_codes`.

## Details

Two conventions are fixed here, because leaving them implicit is how a
project ends up with two incompatible versions of the same table:

- **Response-level F1.** Both sets empty scores 1. One or both non-empty
  with no overlap scores 0. Otherwise the usual harmonic mean.

- **Respondent-level kappa.** Each response becomes a binary vector of
  length `k`. Where both coders assigned nothing the expected-agreement
  term is 1, kappa is undefined, and that response is dropped from the
  mean rather than silently scored as perfect.

## Examples

``` r
steer_agreement(list(c(1L, 2L), 3L), list(c(1L, 2L), c(2L, 3L)), k = 3)
#> # A tibble: 1 × 12
#>   comparison     n pct_agreement kappa exact_set jaccard response_f1
#>   <chr>      <int>         <dbl> <dbl>     <dbl>   <dbl>       <dbl>
#> 1 NA             2         0.833   0.7       0.5    0.75       0.833
#> # ℹ 5 more variables: micro_precision <dbl>, micro_recall <dbl>,
#> #   micro_f1 <dbl>, mean_pred_codes <dbl>, mean_ref_codes <dbl>
```
