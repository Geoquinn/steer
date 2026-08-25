# Build the classification request for one batch

Build the classification request for one batch

## Usage

``` r
steer_prompt_classify(batch, learning_log, task)
```

## Arguments

- batch:

  A data frame with `response_id` and `response_text`.

- learning_log:

  The cumulative log carried in from prior batches.

- task:

  A `steer_task`.

## Value

A length-one character string.
