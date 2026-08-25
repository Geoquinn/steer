## R CMD check results

0 errors | 0 warnings | 1 note

* This is a new release.

## Notes for the reviewer

This package is a client for third-party large language model APIs
('OpenAI', 'Anthropic', 'Google'). Two points that usually matter for such
packages:

* **No test, example or vignette contacts a network service or requires
  credentials.** The package ships a mock back end, `steer_provider_mock()`,
  which returns canned structured responses locally. The full test suite and
  every example run against it offline.

* **Nothing is written outside `tempdir()`.** `steer_classify()` can write a
  checkpoint file, but the only example that exercises this writes to
  `tempdir()` and removes the file afterwards.

British spellings are intentional; `Language: en-GB` is declared.
