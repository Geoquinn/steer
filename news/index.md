# Changelog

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
