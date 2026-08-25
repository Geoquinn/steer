# Read a unified open-ended workbook

Convenience reader for the consolidated workbooks produced for this
project (`2020_Open_Ended_Class.xlsx`, `2024_Open_Ended_Class.xlsx`). It
returns the codebook, the four tasks, and the training, validation and
full-universe slices already wired together, so a year can be re-run in
a handful of lines.

## Usage

``` r
steer_read_unified(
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

The two years differ only in the size of the code space and the names of
the conditions, which is exactly the difference the package is built to
absorb.

## Examples

``` r
if (FALSE) { # requireNamespace("readxl", quietly = TRUE) && file.exists("2020_Open_Ended_Class.xlsx")
anes <- steer_read_unified("2020_Open_Ended_Class.xlsx", year = 2020)
anes$codebook
}
```
