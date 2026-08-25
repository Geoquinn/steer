# Build the standing instructions sent with every request

Build the standing instructions sent with every request

## Usage

``` r
steer_prompt_system(codebook, task)
```

## Arguments

- codebook:

  A `steer_codebook`.

- task:

  A `steer_task`.

## Value

A length-one character string.

## Examples

``` r
demo <- steer_demo()
cat(steer_prompt_system(demo$codebook, demo$task))
#> You are an expert research assistant applying a fixed codebook to open-ended text.
#> 
#> The text responds to: What do you value most about working here?
#> 
#> Task: multi-label topic classification using exactly the 3-code codebook below.
#> 
#> Coding rules:
#> - Assign every applicable code; do not force a single label.
#> - Use only whole-number codes from 1 to 3.
#> - Do not invent codes and do not infer reasons the respondent did not give.
#> - A brief response with one clear idea should receive few codes.
#> - Use code 1 only when no more specific reason is given.
#> - Give short reasoning explaining why each response received its codes.
#> 
#> Codebook:
#> 1) General: A generic evaluative statement giving no more specific reason.
#> 2) Policy: Any reference to a policy, rule, programme or institutional decision.
#> 3) Personality: Any reference to an individual's character, ability or temperament.
```
