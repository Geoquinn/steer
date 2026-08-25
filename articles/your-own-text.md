# Coding your own text

``` r

library(steer)
```

`steer` was written for a study of open-ended survey responses, but
nothing in the interface knows or cares where your text came from. This
vignette codes something else entirely: free-text answers from exit
interviews, against a codebook an organisational researcher might
actually use.

Everything runs offline against the mock provider. No key, no cost, no
network.

## 1. Write the codebook down

The codebook is the categories you would hand a human coder, written so
a model can read them too. Codes must be the consecutive integers `1:k`;
the `criteria` column is what the model actually reads, so it is worth
the effort.

``` r

scheme <- data.frame(
  code = 1:5,
  label = c("Pay", "Management", "Progression", "Workload", "Relocation"),
  criteria = c(
    "Salary, bonus, benefits, or any comparison of compensation with elsewhere.",
    "The behaviour or competence of a manager, supervisor or leadership team.",
    "Absence of promotion, development, learning or a route to a bigger role.",
    "Hours, staffing levels, intensity, on-call burden, or burnout.",
    "A move for reasons outside work: a partner's job, family, health, distance."
  ),
  theme = c(1L, 2L, 3L, 3L, 4L),
  theme_label = c("Compensation", "People", "Role", "Role", "Circumstance"),
  stringsAsFactors = FALSE
)

codebook <- steer_codebook(
  scheme,
  group = "theme", group_label = "theme_label",
  name = "exit interviews v3"
)
codebook
#> 
#> ── steer codebook "exit interviews v3"
#> 5 codes
#> nested in 4 groups
#> 1. Pay
#> 2. Management
#> 3. Progression
#> 4. Workload
#> 5. Relocation
```

Groups are optional. When you supply them, every agreement statistic can
be reported at both levels – useful when reviewers argue about a fine
distinction that disappears once the codes are rolled up.

## 2. Say what the text is answering

``` r

task <- steer_task(
  name     = "Reasons for leaving",
  question = "Why did you decide to leave your last job?",
  rules = paste(
    "- 'No room to grow' is Progression (3), not Management (2).",
    "- A move following a partner's job is Relocation (5), even if pay is mentioned.",
    "- Code every distinct reason given; most answers give more than one.",
    sep = "\n"
  )
)
task
#> 
#> ── steer task "Reasons for leaving"
#> Why did you decide to leave your last job?
#> 3 condition-specific rules
```

The `rules` field is where boundary cases live. It travels verbatim into
every request, so this is the lever you pull when the model keeps making
the same mistake. Writing these down is the same work you would do for a
human coder – here it is just version-controlled.

## 3. Bring your expert-coded rows

Column names are yours. Nothing is renamed behind your back.

``` r

exit_coded <- data.frame(
  case = sprintf("E%03d", 1:12),
  answer = c(
    "The pay had not moved in three years and I got a better offer.",
    "My manager took credit for the team's work and nobody above him cared.",
    "There was no route to a senior role without waiting for someone to retire.",
    "On call every other weekend and we were two people short all year.",
    "My partner took a job two hundred miles away.",
    "Better money elsewhere, and my manager was impossible.",
    "I was doing a band 7 job on band 5 money with no plan to fix it.",
    "Constant overtime. I was exhausted by March.",
    "Family reasons, mainly. My mother became ill.",
    "No development, no training budget, and leadership had checked out.",
    "The workload was fine, honestly. It was the salary.",
    "Nowhere left to go in the role and the hours were brutal."
  ),
  agreed_codes = c(
    "1", "2", "3", "4", "5", "1,2",
    "1,3", "4", "5", "2,3", "1", "3,4"
  ),
  stringsAsFactors = FALSE
)

training <- steer_training(
  exit_coded,
  id = "case", text = "answer", codes = "agreed_codes",
  codebook = codebook, task = task
)
training
#> 
#> ── steer training data: "Reasons for leaving"
#> 12 expert-coded responses against 5 codes
#> mean codes per response: 1.33
```

Rows with no text, or no agreed codes, are dropped with a message. A
response the humans could not code cannot calibrate the model.

## 4. Calibrate

The model codes a batch blind, its codes are scored against the human
standard, the disagreements are shown to it, and it rewrites a
cumulative learning log carried into the next batch.

``` r

fit <- steer_train(training, steer_provider_mock(),
                   batch_size = 4, batches = 3, quiet = TRUE)
fit
#> 
#> ── steer fit: "Reasons for leaving"
#> mock/mock-0, 3 batches, 12 responses
#> training kappa -0.032 | micro-F1 0.214 | exact 0.08
#> learning log: 79 characters
```

The mock assigns codes by crude keyword overlap, so those agreement
figures mean nothing at all. What they demonstrate is that your columns,
your codebook and your batch size flow through the machinery without
error – which is exactly what you want to know before spending money.

``` r

tr <- steer_transcript(fit)
names(tr)
#>  [1] "batch"                 "prior_learning_log"    "classification_prompt"
#>  [4] "classification_json"   "learning_json"         "batch_summary"        
#>  [7] "batch_lessons"         "code_adjustments"      "examples"             
#> [10] "updated_learning_log"
```

## 5. Code the rest

``` r

uncoded <- data.frame(
  case = sprintf("E%03d", 101:106),
  answer = c(
    "Salary, plain and simple.",
    "I could not work for that management team any longer.",
    "Twelve-hour days and no end in sight.",
    "We moved for my wife's work.",
    "No progression and the pay was below market.",
    "Nothing dramatic. It was time."
  ),
  stringsAsFactors = FALSE
)

coded <- steer_classify(uncoded, fit, id = "case", text = "answer", quiet = TRUE)
coded
#> 
#> ── steer coded data: "Reasons for leaving"
#> 6 responses, mean 1 codes each
```

Because the codebook carries groups, a rolled-up `ai_groups` column
comes back alongside the codes. Real runs are long, so `checkpoint =`
writes progress after every batch and `resume = TRUE` picks up where a
failure left off.

## 6. Validate against coding the model never saw

This is the number that belongs in a paper. Training-set agreement shows
the model can be calibrated; validation shows whether the calibration
generalises.

``` r

holdout <- data.frame(
  case = c("E101", "E102", "E103", "E104", "E105"),
  human_codes = c("1", "2", "4", "5", "1,3"),
  stringsAsFactors = FALSE
)

results <- steer_validate(coded, holdout, id = "case", codes = "human_codes")
results[c("level", "n", "kappa", "exact_set", "micro_f1")]
#> # A tibble: 2 × 5
#>   level     n kappa exact_set micro_f1
#>   <chr> <int> <dbl>     <dbl>    <dbl>
#> 1 code      5 0.409       0.4    0.545
#> 2 group     5 0.367       0.4    0.545
```

Two conventions are fixed in code rather than left to each analysis
script: response-level F1 scores a no-overlap disagreement as 0 rather
than dropping it, and response-level kappa is dropped where it is
undefined rather than counted as perfect agreement. Both matter more
than they sound: the first choice can move a reported F1 by several
points, and the second can invent agreement that is not there.

## 7. Look underneath the average

``` r

detail <- attr(results, "detail")
steer_code_diagnostics(
  pred = detail$ai_codes, ref = detail$human_codes,
  k = steer_k(codebook), labels = codebook$label
)
#> # A tibble: 5 × 9
#>    code label          tp    fp    fn precision recall    f1 n_reference
#>   <int> <chr>       <int> <int> <int>     <dbl>  <dbl> <dbl>       <int>
#> 1     1 Pay             1     2     1     0.333    0.5   0.4           2
#> 2     2 Management      1     0     0     1        1     1             1
#> 3     3 Progression     1     0     0     1        1     1             1
#> 4     4 Workload        0     0     1    NA        0     0             1
#> 5     5 Relocation      0     0     1    NA        0     0             1
```

An aggregate kappa hides which category is failing. This is where you
find that the model is fine on Pay and hopeless on the distinction
between Progression and Management – which is a codebook problem, not a
model problem, and the fix is a line in `task$rules`.

## 8. The same code against a real model

Nothing above changes except the provider.

``` r

provider <- steer_provider("openai", model = "gpt-4o")
steer_check_provider(provider)   # fails now rather than ten minutes in

fit   <- steer_train(training, provider, batch_size = 10, batches = 20)
coded <- steer_classify(all_answers, fit, id = "case", text = "answer",
                        checkpoint = "exit_interviews.rds")
```

Rehearse with
[`steer_provider_mock()`](https://Geoquinn.github.io/steer/reference/steer_provider_mock.md)
first, every time. It exercises prompts, batching, scoring, log
carry-forward, checkpointing and validation, so you find your column
mistakes before you find them at scale.
