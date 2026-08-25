# Define a coding task

A task is everything that varies between the prompts sharing one
codebook: the question the text answers, and the boundary rules specific
to it. Several near-identical scripts collapse into several short task
objects.

## Usage

``` r
steer_task(name, question, rules = "", seed_log = NULL, focus = "")
```

## Arguments

- name:

  Short identifier, e.g. `"Reasons for leaving"`.

- question:

  The prompt the text is responding to, in plain words – a survey item,
  an interview question, a review form's field label. Appears in the
  request so the model knows what it is reading.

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
  name = "Reasons for leaving",
  question = "Why did you decide to leave your last job?",
  rules = "- 'No room to grow' is progression, not management."
)
#> 
#> ── steer task "Reasons for leaving" 
#> Why did you decide to leave your last job?
#> 1 condition-specific rule
```
