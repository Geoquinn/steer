# JSON schema for a batch of classifications

Constrains the model to return one object per response, with codes drawn
from an integer enumeration of `1:k`. The enumeration is the first line
of defence against invented codes;
[`steer_parse_codes()`](https://Geoquinn.github.io/steer/reference/steer_parse_codes.md)
is the second, applied to every returned value regardless of what the
provider promised.

## Usage

``` r
steer_schema_classify(k, reasoning = TRUE)
```

## Arguments

- k:

  Size of the label space.

- reasoning:

  Whether to require a short justification per response. Costs tokens,
  but it is what makes a coding decision auditable.

## Value

A nested list suitable for
[`steer_call()`](https://Geoquinn.github.io/steer/reference/steer_call.md).

## Examples

``` r
s <- steer_schema_classify(k = 3)
# the model may only return codes from this enumeration
s$properties$classifications$items$properties$codes$items$enum
#> [[1]]
#> [1] 1
#> 
#> [[2]]
#> [1] 2
#> 
#> [[3]]
#> [1] 3
#> 
```
