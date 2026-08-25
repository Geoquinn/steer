# Apply a calibrated learning log to the full response universe

Takes the trained artifact from
[`steer_train()`](https://Geoquinn.github.io/steer/reference/steer_train.md)
and codes every remaining response with it. This is the long, expensive
stage – thousands of responses, hundreds of requests – so it checkpoints
after every batch and can be resumed. A crash in hour three costs one
batch, not the run.

## Usage

``` r
steer_classify(
  data,
  fit,
  id,
  text,
  codebook = NULL,
  task = NULL,
  provider = NULL,
  batch_size = 25L,
  checkpoint = NULL,
  resume = TRUE,
  sleep = 0,
  quiet = FALSE
)
```

## Arguments

- data:

  A data frame of uncoded responses.

- fit:

  A `steer_fit` from
  [`steer_train()`](https://Geoquinn.github.io/steer/reference/steer_train.md),
  or a character learning log together with `codebook` and `task`.

- id, text:

  Column names holding the identifier and the response text.

- codebook, task:

  Required only when `fit` is a bare learning log.

- provider:

  A `steer_provider`. Defaults to the one used for training; supplying a
  different one triggers a warning, because a log calibrated against one
  model is not automatically valid for another.

- batch_size:

  Responses per request.

- checkpoint:

  Path to an `.rds` file for resumable progress. `NULL` disables
  checkpointing.

- resume:

  Re-use an existing checkpoint and code only what is missing.

- sleep:

  Seconds between requests.

- quiet:

  Suppress progress output.

## Value

An object of class `steer_coded`: a tibble of coded responses with the
run manifest attached.

## See also

[`steer_train()`](https://Geoquinn.github.io/steer/reference/steer_train.md),
[`steer_validate()`](https://Geoquinn.github.io/steer/reference/steer_validate.md),
[`steer_drift()`](https://Geoquinn.github.io/steer/reference/steer_drift.md)

## Examples

``` r
demo <- steer_demo()
fit <- steer_train(demo$training, steer_provider_mock(),
                   batch_size = 3, batches = 2, quiet = TRUE)

coded <- steer_classify(demo$responses, fit, id = "id", text = "text",
                        batch_size = 4, quiet = TRUE)
coded
#> 
#> ── steer coded data: "demo" 
#> 8 responses, mean 1 codes each

# Long runs checkpoint after every batch and resume where they stopped.
cp <- file.path(tempdir(), "steer_demo.rds")
coded <- steer_classify(demo$responses, fit, id = "id", text = "text",
                        checkpoint = cp, quiet = TRUE)
file.remove(cp)
#> [1] TRUE
```
