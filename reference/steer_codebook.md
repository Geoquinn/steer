# Create a codebook

A codebook is the fixed, theory-driven scheme the model is asked to
apply: the categories you would hand a human coder, written out so a
model can read them. It is the object most likely to differ between two
studies, or between two waves of the same one, so everything downstream
reads the label space from here rather than hard-coding it.

## Usage

``` r
steer_codebook(
  x,
  code = "code",
  label = "label",
  criteria = "criteria",
  group = NULL,
  group_label = NULL,
  name = "codebook"
)
```

## Arguments

- x:

  A data frame with one row per code. Must contain a code column and a
  label column; a criteria column is strongly recommended because it is
  what the model actually reads.

- code, label, criteria:

  Column names in `x`. Defaults follow the names used by
  [`steer_codebook_template()`](https://Geoquinn.github.io/steer/reference/steer_codebook_template.md).

- group, group_label:

  Optional column names giving a coarser grouping – the handful of
  themes a few dozen fine-grained codes roll up into. When supplied,
  agreement can be reported at both levels.

- name:

  A short identifier for this codebook, used in manifests and printed
  output.

## Value

An object of class `steer_codebook`.

## Details

Codes must be the consecutive integers `1:k`. That is a deliberate
restriction: the structured-output schema sent to the provider
constrains the model to an integer enumeration, and gaps in the sequence
make the constraint, the validation and the agreement statistics
disagree with one another. Recode a sparse scheme before building the
codebook, and keep the original numbering in a crosswalk (see
[`steer_crosswalk()`](https://Geoquinn.github.io/steer/reference/steer_crosswalk.md)).

## See also

[`steer_codebook_text()`](https://Geoquinn.github.io/steer/reference/steer_codebook_text.md)
for the rendering the model sees.

## Examples

``` r
cb <- steer_codebook(steer_codebook_template(), name = "demo")
cb
#> 
#> ── steer codebook "demo" 
#> 3 codes
#> 1. General
#> 2. Policy
#> 3. Personality
```
