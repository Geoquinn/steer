test_that("the classification schema constrains codes to 1:k", {
  s <- steer_schema_classify(35)
  enum <- s$properties$classifications$items$properties$codes$items$enum
  expect_equal(length(enum), 35L)
  expect_equal(enum[[1]], 1L)
  expect_equal(enum[[35]], 35L)
  expect_true(s$additionalProperties == FALSE)

  s43 <- steer_schema_classify(43)
  expect_equal(length(s43$properties$classifications$items$properties$codes$items$enum), 43L)
})

test_that("reasoning can be switched off to save tokens", {
  s <- steer_schema_classify(10, reasoning = FALSE)
  props <- s$properties$classifications$items$properties
  expect_false("reasoning" %in% names(props))
  expect_true("codes" %in% names(props))
})

test_that("the learning schema is flat strings only", {
  s <- steer_schema_learn()
  types <- vapply(s$properties, function(p) p$type, character(1))
  expect_true(all(types == "string"))
})

test_that("each provider builds a request without sending it", {
  withr::local_envvar(c(
    OPENAI_API_KEY = "test-key",
    ANTHROPIC_API_KEY = "test-key",
    GOOGLE_API_KEY = "test-key"
  ))
  schema <- steer_schema_classify(5)

  for (nm in c("openai", "anthropic", "google")) {
    p <- steer_provider(nm, model = "test-model")
    req <- steer_request(p, "system text", "user text", schema, "test_schema")
    expect_s3_class(req, "httr2_request")
    expect_true(nzchar(req$url))
  }
})

test_that("a missing key is caught before any request is made", {
  withr::local_envvar(c(OPENAI_API_KEY = ""))
  p <- steer_provider("openai", model = "test-model")
  expect_error(steer_check_provider(p), class = "steer_no_key")
  expect_false(steer_check_provider(p, error = FALSE))
})

test_that("provider payloads differ in the documented way", {
  withr::local_envvar(c(OPENAI_API_KEY = "k", ANTHROPIC_API_KEY = "k",
                        GOOGLE_API_KEY = "k"))
  schema <- steer_schema_classify(5)

  oa <- steer_request(steer_provider("openai", model = "m"),
                      "sys", "usr", schema, "s")$body$data
  expect_equal(oa$text$format$type, "json_schema")
  expect_true(oa$text$format$strict)

  an <- steer_request(steer_provider("anthropic", model = "m"),
                      "sys", "usr", schema, "s")$body$data
  expect_equal(an$tool_choice$name, "s")
  expect_equal(an$system, "sys")

  go <- steer_request(steer_provider("google", model = "m"),
                      "sys", "usr", schema, "s")$body$data
  expect_equal(go$generationConfig$responseMimeType, "application/json")
})

test_that("the google schema adapter drops fields that endpoint rejects", {
  s <- steer_schema_classify(5)
  g <- strip_schema_for_google(s)
  expect_null(g$additionalProperties)
  expect_null(g$properties$classifications$items$additionalProperties)
  expect_null(g$properties$classifications$items$properties$codes$items$enum)
  # the shape survives
  expect_equal(g$properties$classifications$type, "array")
})

test_that("extracting a payload works per provider", {
  p_oa <- steer_provider("openai", model = "m")
  body <- list(output_text = '{"classifications":[]}')
  expect_equal(steer_extract(p_oa, body), list(classifications = list()))

  p_an <- steer_provider("anthropic", model = "m")
  body <- list(content = list(list(type = "tool_use",
                                   input = list(classifications = list()))))
  expect_equal(steer_extract(p_an, body), list(classifications = list()))
})

test_that("an unparseable response fails with a classed error", {
  p <- steer_provider("anthropic", model = "m")
  expect_error(steer_extract(p, list(content = list())),
               class = "steer_parse_error")
})

test_that("model output is re-validated even when the schema promised otherwise", {
  parsed <- list(classifications = list(
    list(response_id = "a", codes = list(1L, 99L, 0L), reasoning = "x", uncertain = FALSE)
  ))
  out <- steer_parse_classifications(parsed, k = 35)
  expect_equal(out$ai_codes, "1")     # 99 and 0 discarded
})

test_that("the mock provider completes an exchange with no network", {
  p <- steer_provider_mock()
  cb <- steer_codebook(steer_codebook_template())
  tk <- steer_task("demo", "What do you like?")
  batch <- data.frame(response_id = c("a", "b"),
                      response_text = c("good person", "tax policy"),
                      stringsAsFactors = FALSE)
  res <- steer_call(p, steer_prompt_system(cb, tk),
                    steer_prompt_classify(batch, "seed", tk),
                    steer_schema_classify(3), "steer_classification")
  parsed <- steer_parse_classifications(res$parsed, k = 3)
  expect_equal(nrow(parsed), 2L)
  expect_setequal(parsed$response_id, c("a", "b"))
  expect_length(steer_mock_log(p), 1L)
})
