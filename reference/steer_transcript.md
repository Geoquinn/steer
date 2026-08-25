# The dialogue transcript

Every prompt, every raw response and every revision of the learning log,
in order. This is what makes a run auditable after the fact, and what
you cite when a reviewer asks how the model was calibrated.

## Usage

``` r
steer_transcript(fit)
```

## Arguments

- fit:

  A `steer_fit`.

## Value

A tibble, one row per batch.

## Examples

``` r
fit <- steer_train(steer_demo()$training, steer_provider_mock(),
                   batch_size = 3, batches = 1, quiet = TRUE)
names(steer_transcript(fit))
#>  [1] "batch"                 "prior_learning_log"    "classification_prompt"
#>  [4] "classification_json"   "learning_json"         "batch_summary"        
#>  [7] "batch_lessons"         "code_adjustments"      "examples"             
#> [10] "updated_learning_log" 
```
