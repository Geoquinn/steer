# steer

Human-supervised LLM classification of open-ended text.

`steer` applies a fixed, theory-driven codebook to open-ended text at
scale without giving up the link to expert human coding. Expert-coded
training data calibrates the model batch by batch through a cumulative
learning log; the calibrated log then codes the full corpus; held-out
human coding validates the result. Every request, response and revision
of the learning log is recorded, so a run can be audited, cited or
replayed.

If you have a codebook, a few hundred coded examples and a lot of
uncoded text, this is for you. Survey items, interview transcripts,
open-ended feedback, case notes, incident reports — the package makes no
assumption about where the text came from.

It is provider-agnostic. OpenAI, Anthropic and Google backends ship with
the package behind one interface, and a mock provider lets you rehearse
an entire run offline before spending a token.

## Install

``` r

# install.packages("pak")
pak::pak("Geoquinn/steer")
```

Set the key for whichever provider you use, in `~/.Renviron`:

    OPENAI_API_KEY=sk-...
    ANTHROPIC_API_KEY=sk-ant-...
    GOOGLE_API_KEY=...

## The whole workflow

``` r

library(steer)

# 1. The scheme. Codes must be 1:k; groups are optional.
codebook <- steer_codebook(
  my_codes,                       # data frame: code, label, criteria, ...
  group = "theme", group_label = "theme_label",
  name = "exit interviews v3"
)

# 2. What varies between questions sharing that scheme.
task <- steer_task(
  name     = "Reasons for leaving",
  question = "Why did you decide to leave your last job?",
  rules    = "- Treat 'no room to grow' as progression (code 4), not management."
)

# 3. Your expert-coded rows. Column names are yours.
training <- steer_training(
  coded_sample, id = "respondent_id", text = "answer", codes = "agreed_codes",
  codebook = codebook, task = task
)

# 4. Calibrate: the model codes blind, sees the human codes, rewrites its own
#    instructions, and carries them into the next batch.
fit <- steer_train(
  training,
  provider   = steer_provider("openai", model = "gpt-4o"),
  batch_size = 10,
  batches    = 20
)

fit
#> steer fit: "Reasons for leaving"
#> openai/gpt-4o, 20 batches, 200 responses
#> training kappa 0.733 | micro-F1 0.731 | exact 0.46
#> learning log: 7,214 characters

# 5. Code everything else with the trained log.
coded <- steer_classify(
  all_answers, fit, id = "respondent_id", text = "answer",
  batch_size = 25, checkpoint = "exit_interviews.rds"
)

# 6. Score it against held-out human coding.
steer_validate(coded, holdout, id = "respondent_id", codes = "human_codes")
```

## Rehearse it for free

The mock provider runs the entire pipeline — batching, scoring,
learning-log carry-forward, checkpointing, validation — with no network
and no key. Use it to check your columns and your codebook before
committing to a real run.

``` r

demo <- steer_demo()
fit <- steer_train(demo$training, steer_provider_mock(), batch_size = 3, batches = 2)
```

Its agreement statistics are meaningless by construction; what it
verifies is that your data flows through the pipeline correctly.

## Watch the model learn

`review = TRUE` pauses after each batch, prints the current learning
log, and lets you edit it before the next batch runs. Off by default.

``` r

fit <- steer_train(training, provider, review = TRUE)
```

Afterwards, the whole dialogue is in `steer_transcript(fit)`: prior log,
prompt sent, raw response, lessons drawn, revised log, one row per
batch.

## Design notes

**The learning log is the artifact.** No weights change. Everything the
model learned is text you can read, diff and publish. That is the
strength and the limit — a log calibrated on one model is not
automatically valid for another, and
[`steer_classify()`](https://Geoquinn.github.io/steer/reference/steer_classify.md)
warns when you cross that line. Treat it as a portability test, and
re-run
[`steer_train()`](https://Geoquinn.github.io/steer/reference/steer_train.md)
for a like-for-like comparison.

**Codes are validated twice.** The JSON schema constrains the model to
an integer enumeration of `1:k`; every returned value then passes
through
[`steer_parse_codes()`](https://Geoquinn.github.io/steer/reference/steer_parse_codes.md)
regardless of what the provider promised. A model that ignores its
schema cannot get an out-of-range code into your data.

**One implementation of the statistics.** Human-to-human,
model-to-expert and corpus-to-validation all call
[`steer_agreement()`](https://Geoquinn.github.io/steer/reference/steer_agreement.md).
Two conventions are fixed in code rather than left to each script:
response-level F1 scores a no-overlap disagreement as 0 (not as
missing), and response-level kappa is dropped where it is undefined
rather than counted as perfect agreement.

**Determinism is measured, not claimed.** These APIs are not
reproducible even at temperature zero.
[`steer_drift()`](https://Geoquinn.github.io/steer/reference/steer_drift.md)
scores a fresh run against an archived one and reports how far it moved.

**Schemes renumber.** The same label can carry a different number in a
later wave of the same study.
[`steer_crosswalk()`](https://Geoquinn.github.io/steer/reference/steer_crosswalk.md)
matches two codebooks on normalised labels, never on numbers. Build it
before pooling.

## Function reference

|  |  |
|----|----|
| [`steer_codebook()`](https://Geoquinn.github.io/steer/reference/steer_codebook.md) | the fixed scheme; [`steer_k()`](https://Geoquinn.github.io/steer/reference/steer_k.md), [`steer_codebook_text()`](https://Geoquinn.github.io/steer/reference/steer_codebook_text.md), [`steer_to_group()`](https://Geoquinn.github.io/steer/reference/steer_to_group.md), [`steer_crosswalk()`](https://Geoquinn.github.io/steer/reference/steer_crosswalk.md) |
| [`steer_task()`](https://Geoquinn.github.io/steer/reference/steer_task.md) | question wording, boundary rules, seed log |
| [`steer_provider()`](https://Geoquinn.github.io/steer/reference/steer_provider.md) | OpenAI / Anthropic / Google; [`steer_provider_mock()`](https://Geoquinn.github.io/steer/reference/steer_provider_mock.md) for offline runs |
| [`steer_training()`](https://Geoquinn.github.io/steer/reference/steer_training.md) | wrap expert-coded rows |
| [`steer_train()`](https://Geoquinn.github.io/steer/reference/steer_train.md) | batch-by-batch calibration → `steer_fit` |
| [`steer_classify()`](https://Geoquinn.github.io/steer/reference/steer_classify.md) | apply the trained log → `steer_coded` |
| [`steer_validate()`](https://Geoquinn.github.io/steer/reference/steer_validate.md) | score against held-out human coding |
| [`steer_reliability()`](https://Geoquinn.github.io/steer/reference/steer_reliability.md) | agreement tables by group and level |
| [`steer_agreement()`](https://Geoquinn.github.io/steer/reference/steer_agreement.md) | the single metrics engine |
| [`steer_code_diagnostics()`](https://Geoquinn.github.io/steer/reference/steer_code_diagnostics.md) | per-code precision, recall, F1 |
| [`steer_drift()`](https://Geoquinn.github.io/steer/reference/steer_drift.md) | fresh run vs archived run |
| [`steer_transcript()`](https://Geoquinn.github.io/steer/reference/steer_transcript.md) | the full dialogue |

## Appendix: the ANES workbooks

The package was written for a study of ANES open-ended candidate
evaluations, and it ships two convenience functions for that project’s
consolidated workbooks. They are scaffolding for one dataset, not part
of the general interface — everything above works without them.

``` r

anes <- steer_read_anes("2020_Open_Ended_Class.xlsx", year = 2020)
names(anes$training)
#> [1] "Biden Likes" "Biden Dislikes" "Trump Likes" "Trump Dislikes"

# regression check: reproduce the published validation table, no API needed
steer_anes_validation(anes)
```

`scripts/run_2020.R` and `scripts/run_2024.R` run a full year end to
end. They are identical apart from the file name and the year, which is
the point: 2020 uses 35 codes and 2024 uses 43, and nothing else
changes.

## Status

Version 0.2.0. The API is settling; expect changes before 1.0.0.

## License

MIT
