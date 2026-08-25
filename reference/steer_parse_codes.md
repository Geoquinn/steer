# Parse a free-form code cell into a clean integer vector

Accepts anything a coder or a model might produce – `"5,13,33"`,
`"5; 13"`, `"c(5, 13)"`, a bare number, `NA` – and returns a sorted,
deduplicated integer vector containing only codes inside `1:k`. Values
outside the range are dropped, which is the last line of defence against
a model inventing a code that the provider's schema failed to reject.

## Usage

``` r
steer_parse_codes(x, k = 35L)
```

## Arguments

- x:

  A length-one character or numeric value, or `NA`.

- k:

  Size of the label space. Codes outside `1:k` are discarded.

## Value

An integer vector, possibly of length zero.

## Examples

``` r
steer_parse_codes("5, 13, 33")
#> [1]  5 13 33
steer_parse_codes("c(11,11,2)")
#> [1]  2 11
steer_parse_codes(NA)
#> integer(0)
```
