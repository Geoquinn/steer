# Define a coding task

A task is everything that varies between the questions sharing one
codebook. In the ANES design that is four tasks – likes and dislikes for
each of two candidates – differing only in their wording and their
boundary rules. Four near-identical scripts collapse into four short
task objects.

## Usage

``` r
steer_task(name, question, rules = "", seed_log = NULL, focus = "")
```

## Arguments

- name:

  Short identifier, e.g. `"Harris Likes"`.

- question:

  The survey question in plain words. Appears in the prompt so the model
  knows what the text is answering.

- rules:

  Condition-specific coding rules, one per line, each beginning with
  `- `. This is where the boundary cases live: which code wins when a
  response mentions the running mate, when a comparison to the opponent
  is the reason rather than an aside. Carried verbatim into the prompt.

- seed_log:

  The learning log the first batch starts from. Keep it short; the point
  is for the model to write this itself.

- focus:

  Extra guidance for the reflection step, naming the code distinctions
  this task keeps getting wrong.

## Value

An object of class `steer_task`.

## Examples

``` r
steer_task(
  name = "Harris Likes",
  question = "What is it that you like about Kamala Harris?",
  rules = "- Treat 'not Trump' as a comparative reason, not a general one."
)
#> 
#> ── steer task "Harris Likes" 
#> What is it that you like about Kamala Harris?
#> 1 condition-specific rule
```
