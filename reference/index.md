# Package index

## Define a project

The four objects a coding run needs.

- [`steer_codebook()`](https://Geoquinn.github.io/steer/reference/steer_codebook.md)
  : Create a codebook
- [`steer_task()`](https://Geoquinn.github.io/steer/reference/steer_task.md)
  : Define a coding task
- [`steer_training()`](https://Geoquinn.github.io/steer/reference/steer_training.md)
  : Bundle training responses for a task
- [`steer_provider()`](https://Geoquinn.github.io/steer/reference/steer_provider.md)
  : Configure a model provider
- [`steer_demo()`](https://Geoquinn.github.io/steer/reference/steer_demo.md)
  : A complete toy project

## Run it

Calibrate, classify, validate.

- [`steer_train()`](https://Geoquinn.github.io/steer/reference/steer_train.md)
  : Calibrate a model against expert-coded training data
- [`steer_classify()`](https://Geoquinn.github.io/steer/reference/steer_classify.md)
  : Apply a calibrated learning log to the full response universe
- [`steer_validate()`](https://Geoquinn.github.io/steer/reference/steer_validate.md)
  : Validate a coded database against held-out human coding
- [`steer_transcript()`](https://Geoquinn.github.io/steer/reference/steer_transcript.md)
  : The dialogue transcript

## Agreement statistics

One implementation, used at every stage.

- [`steer_agreement()`](https://Geoquinn.github.io/steer/reference/steer_agreement.md)
  : Multi-label agreement between two sets of codes
- [`steer_reliability()`](https://Geoquinn.github.io/steer/reference/steer_reliability.md)
  : Reliability across an entire coded data set
- [`steer_code_diagnostics()`](https://Geoquinn.github.io/steer/reference/steer_code_diagnostics.md)
  : Per-code diagnostics
- [`steer_fit_agreement()`](https://Geoquinn.github.io/steer/reference/steer_fit_agreement.md)
  : Overall agreement on the training data
- [`steer_drift()`](https://Geoquinn.github.io/steer/reference/steer_drift.md)
  : Measure drift between a fresh run and an archived one

## Working with codebooks

Inspect a scheme, roll codes up, match two schemes to each other.

- [`steer_k()`](https://Geoquinn.github.io/steer/reference/steer_k.md) :
  Number of codes in a codebook
- [`steer_codebook_text()`](https://Geoquinn.github.io/steer/reference/steer_codebook_text.md)
  : Render a codebook as the text the model reads
- [`steer_to_group()`](https://Geoquinn.github.io/steer/reference/steer_to_group.md)
  : Roll topic codes up to their groups
- [`steer_crosswalk()`](https://Geoquinn.github.io/steer/reference/steer_crosswalk.md)
  : Match two codebooks by label
- [`steer_codebook_template()`](https://Geoquinn.github.io/steer/reference/steer_codebook_template.md)
  : A minimal codebook to copy

## Providers

Add a back end, or run without one.

- [`steer_provider_mock()`](https://Geoquinn.github.io/steer/reference/steer_provider_mock.md)
  : A provider that never leaves the machine
- [`steer_mock_responder()`](https://Geoquinn.github.io/steer/reference/steer_mock_responder.md)
  : Default keyword responder for the mock provider
- [`steer_mock_log()`](https://Geoquinn.github.io/steer/reference/steer_mock_log.md)
  : Exchanges recorded by a mock provider
- [`steer_call()`](https://Geoquinn.github.io/steer/reference/steer_call.md)
  : Send one structured request and return the parsed result
- [`steer_request()`](https://Geoquinn.github.io/steer/reference/steer_request.md)
  : Build a provider request
- [`steer_extract()`](https://Geoquinn.github.io/steer/reference/steer_extract.md)
  : Pull the structured payload out of a provider response
- [`steer_check_provider()`](https://Geoquinn.github.io/steer/reference/steer_check_provider.md)
  : Check that a provider is usable
- [`steer_schema_classify()`](https://Geoquinn.github.io/steer/reference/steer_schema_classify.md)
  : JSON schema for a batch of classifications
- [`steer_schema_learn()`](https://Geoquinn.github.io/steer/reference/steer_schema_learn.md)
  : JSON schema for a learning-log revision

## Prompts

- [`steer_prompt_system()`](https://Geoquinn.github.io/steer/reference/steer_prompt_system.md)
  : Build the standing instructions sent with every request
- [`steer_prompt_classify()`](https://Geoquinn.github.io/steer/reference/steer_prompt_classify.md)
  : Build the classification request for one batch
- [`steer_prompt_learn()`](https://Geoquinn.github.io/steer/reference/steer_prompt_learn.md)
  : Build the reflection request shown after the human codes are
  revealed
- [`steer_prompt_apply()`](https://Geoquinn.github.io/steer/reference/steer_prompt_apply.md)
  : Build the request used to code uncoded responses

## Utilities

- [`steer_parse_codes()`](https://Geoquinn.github.io/steer/reference/steer_parse_codes.md)
  : Parse a free-form code cell into a clean integer vector
- [`steer_codes_to_string()`](https://Geoquinn.github.io/steer/reference/steer_codes_to_string.md)
  : Render an integer code vector as a canonical string
- [`steer_score_batch()`](https://Geoquinn.github.io/steer/reference/steer_score_batch.md)
  : Score one batch against the expert standard
- [`steer_parse_classifications()`](https://Geoquinn.github.io/steer/reference/steer_parse_classifications.md)
  : Turn a provider's structured reply into a tidy data frame

## ANES project scaffolding

Convenience readers for one study’s consolidated workbooks. Not part of
the general interface; everything above works without them.

- [`steer_read_anes()`](https://Geoquinn.github.io/steer/reference/steer_read_anes.md)
  : Read a consolidated ANES open-ended workbook
- [`steer_anes_validation()`](https://Geoquinn.github.io/steer/reference/steer_anes_validation.md)
  : Reproduce the archived ANES validation statistics for a year
