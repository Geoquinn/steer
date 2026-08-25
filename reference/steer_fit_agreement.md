# Overall agreement on the training data

Overall agreement on the training data

## Usage

``` r
steer_fit_agreement(fit, level = c("code", "group"))
```

## Arguments

- fit:

  A `steer_fit`.

- level:

  `"code"` or `"group"`.

## Value

A one-row tibble from
[`steer_agreement()`](https://Geoquinn.github.io/steer/reference/steer_agreement.md).

## Examples

``` r
fit <- steer_train(steer_demo()$training, steer_provider_mock(),
                   batch_size = 3, batches = 2, quiet = TRUE)
steer_fit_agreement(fit)
#> # A tibble: 1 × 12
#>   comparison                 n pct_agreement kappa exact_set jaccard response_f1
#>   <chr>                  <int>         <dbl> <dbl>     <dbl>   <dbl>       <dbl>
#> 1 model vs expert stand…     6         0.944   0.9     0.833   0.917       0.944
#> # ℹ 5 more variables: micro_precision <dbl>, micro_recall <dbl>,
#> #   micro_f1 <dbl>, mean_pred_codes <dbl>, mean_ref_codes <dbl>
```
