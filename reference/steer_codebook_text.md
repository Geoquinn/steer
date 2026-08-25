# Render a codebook as the text the model reads

Every request embeds this rendering. It is deliberately plain: one line
per code, number first, so the model can quote a number back without
ambiguity.

## Usage

``` r
steer_codebook_text(x)
```

## Arguments

- x:

  A `steer_codebook`.

## Value

A length-one character string.

## Examples

``` r
cat(steer_codebook_text(steer_codebook(steer_codebook_template())))
#> 1) General: A generic evaluative statement giving no more specific reason.
#> 2) Policy: Any reference to a policy, rule, programme or institutional decision.
#> 3) Personality: Any reference to an individual's character, ability or temperament.
```
