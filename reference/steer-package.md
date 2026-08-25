# steer: human-supervised LLM classification of open-ended text

Four objects and four verbs.

## Details

**Objects.**
[`steer_codebook()`](https://Geoquinn.github.io/steer/reference/steer_codebook.md)
holds the fixed scheme;
[`steer_task()`](https://Geoquinn.github.io/steer/reference/steer_task.md)
holds what varies between questions sharing that scheme;
[`steer_provider()`](https://Geoquinn.github.io/steer/reference/steer_provider.md)
points at a model;
[`steer_training()`](https://Geoquinn.github.io/steer/reference/steer_training.md)
wraps your expert-coded rows.

**Verbs.**
[`steer_train()`](https://Geoquinn.github.io/steer/reference/steer_train.md)
calibrates the model batch by batch against the expert standard,
[`steer_classify()`](https://Geoquinn.github.io/steer/reference/steer_classify.md)
applies the calibrated learning log to the rest of the corpus,
[`steer_validate()`](https://Geoquinn.github.io/steer/reference/steer_validate.md)
scores the result against held-out human coding, and
[`steer_reliability()`](https://Geoquinn.github.io/steer/reference/steer_reliability.md)
produces the agreement tables.

Nothing in the package assumes a particular source of text, a particular
number of codes, or a particular provider. Survey responses, interview
transcripts, case notes and free-text feedback are all the same shape of
problem here. What the package does assume is the research design:
expert coding first, calibration second, held-out validation third.

## See also

Useful links:

- <https://github.com/Geoquinn/steer>

- <https://Geoquinn.github.io/steer/>

- Report bugs at <https://github.com/Geoquinn/steer/issues>

## Author

**Maintainer**: George Quinn <george.quinn.home@gmail.com>

Authors:

- George Quinn <george.quinn.home@gmail.com>
