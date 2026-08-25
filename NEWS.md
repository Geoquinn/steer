# steer 0.1.0

First release.

* `steer_codebook()`, `steer_task()`, `steer_provider()` and `steer_training()`
  define a coding project; codes are constrained to the consecutive integers
  `1:k` and validated on every return.
* `steer_train()` calibrates a model batch by batch through a cumulative
  learning log, optionally pausing for review between batches. The full
  dialogue is kept in `steer_transcript()`.
* `steer_classify()` applies the calibrated log to the full response universe,
  checkpointing after every batch so a long run can be resumed.
* `steer_validate()`, `steer_reliability()`, `steer_agreement()` and
  `steer_code_diagnostics()` share one implementation of the multi-label
  agreement statistics.
* `steer_drift()` measures how far a re-run moves from an archived one, rather
  than assuming these APIs are deterministic.
* Back ends for 'OpenAI', 'Anthropic' and 'Google'. `steer_provider_mock()`
  runs the entire workflow offline, so no example or test needs a key.
