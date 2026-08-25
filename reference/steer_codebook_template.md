# A minimal codebook to copy

Returns the column layout
[`steer_codebook()`](https://Geoquinn.github.io/steer/reference/steer_codebook.md)
expects, with three example rows. Useful as a starting point, and as the
fixture the tests run against.

## Usage

``` r
steer_codebook_template()
```

## Value

A data frame.

## Examples

``` r
steer_codebook_template()
#> # A tibble: 3 × 5
#>    code label       criteria                                   group group_label
#>   <int> <chr>       <chr>                                      <int> <chr>      
#> 1     1 General     A generic evaluative statement giving no …     3 Miscellane…
#> 2     2 Policy      Any reference to a policy, rule, programm…     1 Policy     
#> 3     3 Personality Any reference to an individual's characte…     2 Traits     
```
