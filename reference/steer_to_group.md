# Roll topic codes up to their groups

Roll topic codes up to their groups

## Usage

``` r
steer_to_group(x, codes)
```

## Arguments

- x:

  A `steer_codebook` built with a `group` column.

- codes:

  An integer vector of topic codes.

## Value

An integer vector of group codes.

## Examples

``` r
cb <- steer_codebook(steer_codebook_template(),
                     group = "group", group_label = "group_label")
steer_to_group(cb, c(1L, 2L))
#> [1] 1 3
```
