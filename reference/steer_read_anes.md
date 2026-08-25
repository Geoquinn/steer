# Read a consolidated ANES open-ended workbook

A convenience wrapper, not the way into the package. It assembles the
same objects you would build yourself with
[`steer_codebook()`](https://Geoquinn.github.io/steer/reference/steer_codebook.md),
[`steer_task()`](https://Geoquinn.github.io/steer/reference/steer_task.md)
and
[`steer_training()`](https://Geoquinn.github.io/steer/reference/steer_training.md),
but reads them from the consolidated workbooks produced for one specific
project (`2020_Open_Ended_Class.xlsx`, `2024_Open_Ended_Class.xlsx`),
whose sheet names, identifier column and condition labels it knows
about.

## Usage

``` r
steer_read_anes(
  path,
  year = c(2020, 2024),
  rules = NULL,
  seed_logs = NULL,
  focus = NULL
)
```

## Arguments

- path:

  Path to the workbook.

- year:

  `2020` or `2024`. Determines the code-column suffix and the identifier
  column, both of which follow the workbook's own conventions.

- rules, seed_logs, focus:

  Optional named lists, one entry per condition, supplying the
  condition-specific prompt blocks. Without them the tasks fall back to
  generic wording, which will not reproduce the published runs.

## Value

A list with `codebook`, `tasks`, `training`, `validation`, `full` and
`data`.

## Details

If you are coding your own text, ignore this function entirely and build
the four objects directly – see
[`vignette("steer")`](https://Geoquinn.github.io/steer/articles/steer.md).
Nothing else in the package assumes an ANES layout, or a survey.

The two supported years differ only in the size of the code space and
the names of the conditions, which is exactly the difference the general
interface is built to absorb.

## Examples

``` r
if (FALSE) { # requireNamespace("readxl", quietly = TRUE) && file.exists("2020_Open_Ended_Class.xlsx")
anes <- steer_read_anes("2020_Open_Ended_Class.xlsx", year = 2020)
anes$codebook
}
```
