# Score one batch against the expert standard

Score one batch against the expert standard

## Usage

``` r
steer_score_batch(batch, coded, k, batch_number = NA_integer_)
```

## Arguments

- batch:

  The batch sent, with `response_id`, `response_text`, `hand_codes`.

- coded:

  The parsed model output.

- k:

  Size of the label space.

- batch_number:

  Batch number, recorded in the result.

## Value

A tibble, one row per response.
