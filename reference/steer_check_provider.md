# Check that a provider is usable

Verifies the key is present without sending a request. Call this before
a long run so a missing key fails in the first second rather than the
tenth minute.

## Usage

``` r
steer_check_provider(provider, error = TRUE)
```

## Arguments

- provider:

  A `steer_provider`.

- error:

  Whether to raise an error (default) or return a logical.

## Value

`TRUE` invisibly, or `FALSE` when `error = FALSE`.

## Examples

``` r
# a mock provider never needs a key
steer_check_provider(steer_provider_mock())

# a real one reports rather than errors when asked not to
steer_check_provider(steer_provider("openai", model = "gpt-4o"), error = FALSE)
#> [1] FALSE
```
