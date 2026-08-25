# Bundle training responses for a task

The researcher-facing entry point. Point it at a data frame with an id
column, the response text and the expert codes, and it returns the
object the rest of the workflow consumes. Column names are yours to
specify; nothing assumes an ANES layout.

## Usage

``` r
steer_training(data, id, text, codes, codebook, task)
```

## Arguments

- data:

  A data frame of expert-coded responses.

- id, text, codes:

  Column names holding the identifier, the response text and the
  reconciled human codes.

- codebook:

  A `steer_codebook`, used to validate the codes.

- task:

  A `steer_task`.

## Value

An object of class `steer_training`.

## Details

Rows with no text, or no expert codes, are dropped with a message: a
response the humans could not code cannot calibrate the model.

## Examples

``` r
cb <- steer_codebook(steer_codebook_template())
tk <- steer_task("demo", "What do you like?")
d <- data.frame(id = 1:2, text = c("good person", "tax policy"), codes = c("1", "2"))
steer_training(d, "id", "text", "codes", cb, tk)
#> 
#> ── steer training data: "demo" 
#> 2 expert-coded responses against 3 codes
#> mean codes per response: 1
```
