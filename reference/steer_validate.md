# Validate a coded database against held-out human coding

The test that matters. Training-set agreement shows the model can be
calibrated; this shows whether the calibration generalises to responses
it never saw during training.

## Usage

``` r
steer_validate(
  coded,
  validation,
  id,
  codes,
  codebook = NULL,
  levels = c("code", "group")
)
```

## Arguments

- coded:

  A `steer_coded` object, or a data frame with `response_id` and
  `ai_codes`.

- validation:

  A data frame of independently human-coded responses.

- id, codes:

  Column names in `validation`.

- codebook:

  A `steer_codebook`. Taken from `coded` when available.

- levels:

  Which label spaces to report.

## Value

A tibble of agreement statistics, with the matched per-response
comparison attached as the `"detail"` attribute.

## Examples

``` r
demo <- steer_demo()
fit <- steer_train(demo$training, steer_provider_mock(),
                   batch_size = 3, batches = 2, quiet = TRUE)
coded <- steer_classify(demo$responses, fit, id = "id", text = "text",
                        quiet = TRUE)

steer_validate(coded, demo$validation, id = "id", codes = "human_codes")
#> # A tibble: 2 × 13
#>   comparison                 n pct_agreement kappa exact_set jaccard response_f1
#>   <chr>                  <int>         <dbl> <dbl>     <dbl>   <dbl>       <dbl>
#> 1 coded database vs val…     4         0.917  0.85      0.75   0.875       0.917
#> 2 coded database vs val…     4         0.917  0.85      0.75   0.875       0.917
#> # ℹ 6 more variables: micro_precision <dbl>, micro_recall <dbl>,
#> #   micro_f1 <dbl>, mean_pred_codes <dbl>, mean_ref_codes <dbl>, level <chr>
```
