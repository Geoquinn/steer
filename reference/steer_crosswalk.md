# Match two codebooks by label

Builds the crosswalk you need before pooling coded data across years.
Codes are matched on a normalised label (case, spacing and punctuation
ignored), never on the number, because schemes renumber between waves –
code 33 is Racial Issues in the 2020 ANES scheme and Judiciary in the
2024 one.

## Usage

``` r
steer_crosswalk(from, to)
```

## Arguments

- from, to:

  `steer_codebook` objects.

## Value

A tibble with one row per code in `to`, giving the matching code in
`from` (or `NA`) and a status of `"same code"`, `"renumbered"` or
`"new"`.

## Examples

``` r
a <- steer_codebook(steer_codebook_template(), name = "a")
steer_crosswalk(a, a)
#> # A tibble: 3 × 4
#>   code_to label       code_from status   
#>     <int> <chr>           <int> <chr>    
#> 1       1 General             1 same code
#> 2       2 Policy              2 same code
#> 3       3 Personality         3 same code
```
