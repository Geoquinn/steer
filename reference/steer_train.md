# Calibrate a model against expert-coded training data

The heart of the workflow. Training data is split into batches. For each
batch the model codes blind, its codes are scored against the reconciled
expert standard, the disagreements are shown to it, and it rewrites a
cumulative learning log that is carried into the next batch. After the
last batch the log is the trained artifact, and
[`steer_classify()`](https://Geoquinn.github.io/steer/reference/steer_classify.md)
applies it to the full response universe.

## Usage

``` r
steer_train(
  training,
  provider,
  batch_size = 10L,
  batches = 20L,
  review = FALSE,
  sleep = 0,
  quiet = FALSE,
  on_batch = NULL
)
```

## Arguments

- training:

  A `steer_training` object.

- provider:

  A `steer_provider`.

- batch_size:

  Responses per batch. Ten keeps each reflection specific enough to be
  useful.

- batches:

  Maximum number of batches. `Inf` uses all the data.

- review:

  Pause after each batch for the researcher to read and optionally edit
  the learning log before continuing. Requires an interactive session.

- sleep:

  Seconds to wait between batches.

- quiet:

  Suppress progress output.

- on_batch:

  Optional function called after each batch with the running
  `steer_fit`; useful for custom logging or checkpointing.

## Value

An object of class `steer_fit` containing the final learning log, the
per-response results, per-batch metrics, the full dialogue transcript
and a run manifest.

## Details

This is prompt calibration, not fine-tuning. No weights change.
Everything the model learned lives in a piece of text you can read,
edit, version and publish – which is the point, and also the limit: a
log calibrated against one model is not automatically valid for another.
[`steer_classify()`](https://Geoquinn.github.io/steer/reference/steer_classify.md)
warns when you cross that line.

## See also

[`steer_classify()`](https://Geoquinn.github.io/steer/reference/steer_classify.md),
[`steer_transcript()`](https://Geoquinn.github.io/steer/reference/steer_transcript.md)

## Examples

``` r
demo <- steer_demo()

# The mock provider runs the whole loop offline. Its agreement numbers are
# meaningless; what it shows is the mechanism.
fit <- steer_train(demo$training, steer_provider_mock(),
                   batch_size = 3, batches = 2, quiet = TRUE)
fit
#> 
#> ── steer fit: "demo" 
#> mock/mock-0, 2 batches, 6 responses
#> training kappa 0.900 | micro-F1 0.923 | exact 0.83
#> learning log: 79 characters

# the model's own instructions, rewritten after each batch
steer_transcript(fit)[c("batch", "batch_lessons")]
#> # A tibble: 2 × 2
#>   batch batch_lessons 
#>   <int> <chr>         
#> 1     1 - Mock lesson.
#> 2     2 - Mock lesson.
```
