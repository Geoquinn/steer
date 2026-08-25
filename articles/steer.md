# Getting started with steer

``` r

library(steer)
```

Applying a codebook to thousands of open-ended responses – survey items,
interview transcripts, case notes, free-text feedback – used to mean
choosing between two bad options: pay for months of manual coding, or
use an unsupervised method whose categories do not match your codebook.
`steer` takes a third route. Expert coders do a few hundred responses;
the model is calibrated against them batch by batch; the calibrated
model does the rest; and held-out human coding says whether that worked.

Everything below runs offline against a mock provider, so this vignette
costs nothing and needs no key.

## The four objects

**A codebook** is the fixed scheme. Codes must be the consecutive
integers `1:k`, because that is what the structured-output schema
constrains the model to. Groups are optional, and let you report
agreement at two levels.

``` r

codebook <- steer_codebook(
  steer_codebook_template(),
  group = "group", group_label = "group_label",
  name = "demo"
)
codebook
#> 
#> ── steer codebook "demo"
#> 3 codes
#> nested in 3 groups
#> 1. General
#> 2. Policy
#> 3. Personality
```

**A task** is what varies between questions that share one codebook. A
study with four open-ended items is four tasks and one codebook – not
four scripts.

``` r

task <- steer_task(
  name     = "demo",
  question = "What do you value most about working here?",
  rules    = "- Use code 1 only when no more specific reason is given."
)
```

The `rules` field is where the boundary cases live. It is carried into
every request verbatim, so this is the lever you use when the model
keeps making the same mistake.

**A provider** points at a model. The key is read from the environment
when a request is made and never stored on the object.

``` r

provider <- steer_provider_mock()   # or steer_provider("openai", model = "gpt-4o")
```

**Training data** is your expert-coded rows, under whatever column names
you already use.

``` r

demo <- steer_demo()
demo$training
#> 
#> ── steer training data: "demo"
#> 12 expert-coded responses against 3 codes
#> mean codes per response: 1.25
```

## Calibration is a dialogue

[`steer_train()`](https://Geoquinn.github.io/steer/reference/steer_train.md)
splits the training data into batches. For each batch the model codes
blind, its codes are scored against the reconciled human standard, the
disagreements are shown to it, and it rewrites a cumulative learning log
that is carried into the next batch.

``` r

fit <- steer_train(demo$training, provider,
                   batch_size = 3, batches = 4, quiet = TRUE)
fit
#> 
#> ── steer fit: "demo"
#> mock/mock-0, 4 batches, 12 responses
#> training kappa 0.850 | micro-F1 0.889 | exact 0.75
#> learning log: 79 characters
```

No weights change. Everything the model learned is a piece of text you
can read:

``` r

substr(fit$learning_log, 1, 200)
#> [1] "Mock learning log revised at 02:59:20. Prefer specific codes over general ones."
```

That is the strength and the limit. A log calibrated against one model
is not automatically valid for another, and
[`steer_classify()`](https://Geoquinn.github.io/steer/reference/steer_classify.md)
warns when you cross that line.

The whole exchange is kept:

``` r

names(steer_transcript(fit))
#>  [1] "batch"                 "prior_learning_log"    "classification_prompt"
#>  [4] "classification_json"   "learning_json"         "batch_summary"        
#>  [7] "batch_lessons"         "code_adjustments"      "examples"             
#> [10] "updated_learning_log"
```

Because batch *b* starts from what batch *b-1* wrote, you can watch the
instructions develop – and, with `review = TRUE`, stop and edit them
yourself between batches.

## Classification

The trained log travels with every request.

``` r

coded <- steer_classify(demo$responses, fit,
                        id = "id", text = "text", quiet = TRUE)
coded
#> 
#> ── steer coded data: "demo"
#> 8 responses, mean 1 codes each
```

Real runs are long. `checkpoint =` writes progress after every batch and
`resume = TRUE` picks up where a failure left off, so a crash costs one
batch rather than the run.

## Validation

Training-set agreement shows the model can be calibrated. Whether that
generalises is a separate question, answered with responses the model
never saw during training.

``` r

steer_validate(coded, demo$validation, id = "id", codes = "human_codes")
#> # A tibble: 2 × 13
#>   comparison                 n pct_agreement kappa exact_set jaccard response_f1
#>   <chr>                  <int>         <dbl> <dbl>     <dbl>   <dbl>       <dbl>
#> 1 coded database vs val…     4         0.917  0.85      0.75   0.875       0.917
#> 2 coded database vs val…     4         0.917  0.85      0.75   0.875       0.917
#> # ℹ 6 more variables: micro_precision <dbl>, micro_recall <dbl>,
#> #   micro_f1 <dbl>, mean_pred_codes <dbl>, mean_ref_codes <dbl>, level <chr>
```

Two conventions are fixed in code rather than left to each analysis
script: response-level F1 scores a no-overlap disagreement as 0 rather
than dropping it, and respondent-level kappa is dropped where it is
undefined rather than counted as perfect agreement. The same engine
computes human-to-human agreement:

``` r

d <- data.frame(
  coder_1 = c("1", "1,2", "2", "3"),
  coder_2 = c("1", "2",   "2", "1")
)
steer_reliability(d, pred = "coder_1", ref = "coder_2", codebook = codebook)
#> # A tibble: 2 × 14
#>   comparison             n pct_agreement kappa exact_set jaccard response_f1
#>   <chr>              <int>         <dbl> <dbl>     <dbl>   <dbl>       <dbl>
#> 1 coder_1 vs coder_2     4          0.75 0.475       0.5   0.625       0.667
#> 2 coder_1 vs coder_2     4          0.75 0.475       0.5   0.625       0.667
#> # ℹ 7 more variables: micro_precision <dbl>, micro_recall <dbl>,
#> #   micro_f1 <dbl>, mean_pred_codes <dbl>, mean_ref_codes <dbl>, level <chr>,
#> #   group_key <chr>
```

## Where the aggregate hides the story

``` r

detail <- attr(steer_validate(coded, demo$validation,
                              id = "id", codes = "human_codes"), "detail")
steer_code_diagnostics(
  pred = detail$ai_codes, ref = detail$human_codes,
  k = steer_k(codebook), labels = codebook$label
)
#> # A tibble: 3 × 9
#>    code label          tp    fp    fn precision recall    f1 n_reference
#>   <int> <chr>       <int> <int> <int>     <dbl>  <dbl> <dbl>       <int>
#> 1     1 General         1     0     1         1    0.5 0.667           2
#> 2     2 Policy          2     0     0         1    1   1               2
#> 3     3 Personality     1     0     0         1    1   1               1
```

An F1 of 0.44 on four reference cases means something very different
from the same figure on four hundred, which is why `n_reference` is
reported beside it.

## Determinism, and the lack of it

These APIs are not reproducible even at temperature zero. Rather than
claim otherwise, measure it:

``` r

run_a <- data.frame(response_id = c("1", "2"), ai_codes = c("1", "2"))
run_b <- data.frame(response_id = c("1", "2"), ai_codes = c("1", "3"))
steer_drift(run_a, run_b, codebook = codebook)
#> # A tibble: 1 × 12
#>   comparison                 n pct_agreement kappa exact_set jaccard response_f1
#>   <chr>                  <int>         <dbl> <dbl>     <dbl>   <dbl>       <dbl>
#> 1 fresh run vs archived…     2         0.667  0.25       0.5     0.5         0.5
#> # ℹ 5 more variables: micro_precision <dbl>, micro_recall <dbl>,
#> #   micro_f1 <dbl>, mean_pred_codes <dbl>, mean_ref_codes <dbl>
```

## Moving between waves

Schemes get renumbered between waves, between projects, and between the
version your coders trained on and the version they used. Match
codebooks on labels, never on numbers:

``` r

old <- steer_codebook(steer_codebook_template(), name = "2020")
new_df <- steer_codebook_template()
new_df$label <- c("Policy", "General", "Personality")  # 1 and 2 swapped
new <- steer_codebook(new_df, name = "2024")

steer_crosswalk(old, new)
#> # A tibble: 3 × 4
#>   code_to label       code_from status    
#>     <int> <chr>           <int> <chr>     
#> 1       1 Policy              2 renumbered
#> 2       2 General             1 renumbered
#> 3       3 Personality         3 same code
```

Build that crosswalk before pooling coded data across years.

## Going live

Swap the mock for a real provider and the rest is unchanged:

``` r

provider <- steer_provider("openai", model = "gpt-4o", reasoning_effort = "medium")
steer_check_provider(provider)   # fails now rather than ten minutes in

fit <- steer_train(training, provider, batch_size = 10, batches = 20)
coded <- steer_classify(all_responses, fit, id = "id", text = "text",
                        checkpoint = "run.rds")
```

Rehearse with
[`steer_provider_mock()`](https://Geoquinn.github.io/steer/reference/steer_provider_mock.md)
first. It exercises every stage – prompts, batching, scoring, log
carry-forward, checkpointing – so you find your column mistakes before
you find them at scale.
