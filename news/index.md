# Changelog

## steer 0.2.0

The package is now presented as what it is: a general tool for
supervised classification of open-ended text, with the ANES study as one
application rather than the subject.

### Breaking changes

- `steer_read_unified()` is renamed
  [`steer_read_anes()`](https://Geoquinn.github.io/steer/reference/steer_read_anes.md)
  and `steer_archived_validation()` is renamed
  [`steer_anes_validation()`](https://Geoquinn.github.io/steer/reference/steer_anes_validation.md).
  Both are convenience readers for one project’s consolidated workbooks,
  and the names now say so. Nothing else in the package depends on them.
- The standing system prompt no longer describes the text as survey
  responses. It now reads “applying a fixed codebook to open-ended
  text”, and the question is introduced as “The text responds to:”
  rather than “Survey question:”. This changes what the model sees, so a
  run made after this release is not bit-comparable with one made before
  it – use
  [`steer_drift()`](https://Geoquinn.github.io/steer/reference/steer_drift.md)
  to measure the difference rather than assuming there is none.

### Other changes

- New vignette,
  [`vignette("your-own-text")`](https://Geoquinn.github.io/steer/articles/your-own-text.md),
  works a complete example from codebook to validation on text that has
  nothing to do with elections.
- [`steer_call()`](https://Geoquinn.github.io/steer/reference/steer_call.md)
  no longer retries a request the provider has rejected. A 400 fails
  immediately with the provider’s own message; 429 and 5xx are still
  waited out and retried.
- [`steer_parse_codes()`](https://Geoquinn.github.io/steer/reference/steer_parse_codes.md)
  treats a leading minus as part of the number, so a missing-data
  sentinel like `-9` is discarded rather than read as code 9.
- `harmonic()` returns 0, not `NA`, when precision and recall are both
  defined and both zero. Total disagreement is a score, not a missing
  value.
- The transcript records the prompt that was actually sent. Previously
  tidy evaluation inside `tibble()` could substitute the batch number
  for the batch.
- [`steer_training()`](https://Geoquinn.github.io/steer/reference/steer_training.md)
  warns about out-of-range expert codes before dropping the rows that
  contain them, so the commonest case now reports rather than aborting
  silently.

## steer 0.1.0

First release.

- [`steer_codebook()`](https://Geoquinn.github.io/steer/reference/steer_codebook.md),
  [`steer_task()`](https://Geoquinn.github.io/steer/reference/steer_task.md),
  [`steer_provider()`](https://Geoquinn.github.io/steer/reference/steer_provider.md)
  and
  [`steer_training()`](https://Geoquinn.github.io/steer/reference/steer_training.md)
  define a coding project; codes are constrained to the consecutive
  integers `1:k` and validated on every return.
- [`steer_train()`](https://Geoquinn.github.io/steer/reference/steer_train.md)
  calibrates a model batch by batch through a cumulative learning log,
  optionally pausing for review between batches. The full dialogue is
  kept in
  [`steer_transcript()`](https://Geoquinn.github.io/steer/reference/steer_transcript.md).
- [`steer_classify()`](https://Geoquinn.github.io/steer/reference/steer_classify.md)
  applies the calibrated log to the full response universe,
  checkpointing after every batch so a long run can be resumed.
- [`steer_validate()`](https://Geoquinn.github.io/steer/reference/steer_validate.md),
  [`steer_reliability()`](https://Geoquinn.github.io/steer/reference/steer_reliability.md),
  [`steer_agreement()`](https://Geoquinn.github.io/steer/reference/steer_agreement.md)
  and
  [`steer_code_diagnostics()`](https://Geoquinn.github.io/steer/reference/steer_code_diagnostics.md)
  share one implementation of the multi-label agreement statistics.
- [`steer_drift()`](https://Geoquinn.github.io/steer/reference/steer_drift.md)
  measures how far a re-run moves from an archived one, rather than
  assuming these APIs are deterministic.
- Back ends for ‘OpenAI’, ‘Anthropic’ and ‘Google’.
  [`steer_provider_mock()`](https://Geoquinn.github.io/steer/reference/steer_provider_mock.md)
  runs the entire workflow offline, so no example or test needs a key.
