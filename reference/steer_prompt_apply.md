# Build the request used to code uncoded responses

The trained learning log travels with every classification request. That
is the whole mechanism: there are no fine-tuned weights, only this text.

## Usage

``` r
steer_prompt_apply(batch, learning_log, task)
```

## Arguments

- batch:

  A data frame with `response_id` and `response_text`.

- learning_log:

  The final log from
  [`steer_train()`](https://Geoquinn.github.io/steer/reference/steer_train.md).

- task:

  A `steer_task`.

## Value

A length-one character string.
