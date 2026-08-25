# A complete toy project

Returns every object the workflow needs – a three-code codebook, a task,
a handful of expert-coded training rows, an uncoded universe and a small
validation set – so the package can be exercised in two lines with no
data, no key and no network.

## Usage

``` r
steer_demo()
```

## Value

A list with `codebook`, `task`, `training`, `responses` and
`validation`.

## Details

Every example in this package is built on it, which means the examples
run rather than sit inside `\dontrun{}`. Pair it with
[`steer_provider_mock()`](https://Geoquinn.github.io/steer/reference/steer_provider_mock.md)
to rehearse a whole run.

## Examples

``` r
demo <- steer_demo()
demo$codebook
#> 
#> ── steer codebook "demo" 
#> 3 codes
#> nested in 3 groups
#> 1. General
#> 2. Policy
#> 3. Personality
demo$training
#> 
#> ── steer training data: "demo" 
#> 12 expert-coded responses against 3 codes
#> mean codes per response: 1.25

# the whole workflow, offline
fit <- steer_train(demo$training, steer_provider_mock(),
                   batch_size = 3, batches = 2, quiet = TRUE)
coded <- steer_classify(demo$responses, fit, id = "id", text = "text",
                        quiet = TRUE)
head(coded)
#> 
#> ── steer coded data: "demo" 
#> 6 responses, mean 1 codes each
```
