# Per-code diagnostics

Where the aggregate number hides the story. Reports precision, recall
and F1 for every code separately, with the number of times the reference
actually used it – the count matters, because an F1 of 0.44 on four
reference cases says something very different from the same figure on
four hundred.

## Usage

``` r
steer_code_diagnostics(pred, ref, k, codes = NULL, labels = NULL)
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

- codes:

  Integer vector of codes to report. Defaults to `1:k`.

- labels:

  Optional character vector of code labels, same length as `codes`.

## Value

A tibble with one row per code.

## Examples

``` r
cb <- steer_codebook(steer_codebook_template())
steer_code_diagnostics(
  pred = list(1L, c(1L, 2L)),
  ref  = list(1L, 3L),
  k = steer_k(cb), labels = cb$label
)
#> # A tibble: 3 × 9
#>    code label          tp    fp    fn precision recall    f1 n_reference
#>   <int> <chr>       <int> <int> <int>     <dbl>  <dbl> <dbl>       <int>
#> 1     1 General         1     1     0       0.5      1 0.667           1
#> 2     2 Policy          0     1     0       0       NA 0               0
#> 3     3 Personality     0     0     1      NA        0 0               1
```
