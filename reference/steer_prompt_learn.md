# Build the reflection request shown after the human codes are revealed

This is the step that makes the workflow a dialogue rather than a
zero-shot call: the model sees where it disagreed with the expert
standard and rewrites its own instructions before the next batch.

## Usage

``` r
steer_prompt_learn(scored, prior_log, task)
```

## Arguments

- scored:

  A scored batch from
  [`steer_score_batch()`](https://Geoquinn.github.io/steer/reference/steer_score_batch.md).

- prior_log:

  The learning log going into this batch.

- task:

  A `steer_task`.

## Value

A length-one character string.
