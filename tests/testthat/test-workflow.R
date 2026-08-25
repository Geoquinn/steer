demo_codebook <- function() {
  steer_codebook(steer_codebook_template(), group = "group",
                 group_label = "group_label", name = "demo")
}

demo_training <- function(n = 20) {
  set.seed(1)
  texts <- rep(c("she is a good person",
                 "his tax policy and economic plan",
                 "her personality and temperament",
                 "policy on taxes plus a good person"), length.out = n)
  codes <- rep(c("1", "2", "3", "1,2"), length.out = n)
  d <- data.frame(id = sprintf("R%03d", seq_len(n)), text = texts,
                  codes = codes, stringsAsFactors = FALSE)
  steer_training(d, "id", "text", "codes", demo_codebook(),
                 steer_task("demo", "What do you like?"))
}

test_that("a codebook must be consecutive 1:k", {
  bad <- data.frame(code = c(1, 2, 4), label = c("a", "b", "c"))
  expect_error(steer_codebook(bad), "consecutive")
  ok <- steer_codebook(steer_codebook_template())
  expect_equal(steer_k(ok), 3L)
})

test_that("codebooks roll codes up to groups", {
  cb <- demo_codebook()
  expect_equal(steer_to_group(cb, c(1L, 2L)), c(1L, 3L))
  expect_equal(steer_to_group(cb, integer(0)), integer(0))
})

test_that("crosswalks match on label, not on number", {
  a <- steer_codebook(steer_codebook_template(), name = "a")
  b_df <- steer_codebook_template()
  b_df$label <- c("Policy", "General", "Personality")  # 1 and 2 swapped
  b <- steer_codebook(b_df, name = "b")
  x <- steer_crosswalk(a, b)
  expect_equal(x$code_from[x$code_to == 1L], 2L)
  expect_equal(x$status[x$code_to == 1L], "renumbered")
  expect_equal(x$status[x$code_to == 3L], "same code")
})

test_that("training data drops unusable rows and reports it", {
  d <- data.frame(
    id = c("a", "b", "c"),
    text = c("good person", "", "policy"),
    codes = c("1", "2", ""),
    stringsAsFactors = FALSE
  )
  expect_message(
    tr <- steer_training(d, "id", "text", "codes", demo_codebook(),
                         steer_task("t", "q?")),
    "Dropped 2"
  )
  expect_equal(nrow(tr), 1L)
})

test_that("training data warns about codes the codebook cannot express", {
  d <- data.frame(id = "a", text = "good person", codes = "99",
                  stringsAsFactors = FALSE)
  expect_warning(
    expect_error(
      steer_training(d, "id", "text", "codes", demo_codebook(),
                     steer_task("t", "q?")),
      "No usable training rows"
    ),
    "outside 1:3"
  )
})

test_that("a missing column names itself", {
  d <- data.frame(id = "a", text = "x", codes = "1", stringsAsFactors = FALSE)
  expect_error(
    steer_training(d, "id", "wrong_name", "codes", demo_codebook(),
                   steer_task("t", "q?")),
    "wrong_name"
  )
})

test_that("the system prompt carries the codebook and the task rules", {
  cb <- demo_codebook()
  tk <- steer_task("demo", "What do you like?", rules = "- Never use code 3.")
  p <- steer_prompt_system(cb, tk)
  expect_match(p, "What do you like\\?")
  expect_match(p, "Never use code 3")
  expect_match(p, "1\\) General")
  expect_match(p, "from 1 to 3")
})

test_that("training runs end to end against the mock provider", {
  tr <- demo_training(20)
  fit <- steer_train(tr, steer_provider_mock(), batch_size = 5,
                     batches = 4, quiet = TRUE)

  expect_s3_class(fit, "steer_fit")
  expect_equal(nrow(fit$metrics), 4L)
  expect_equal(nrow(fit$results), 20L)
  expect_equal(nrow(fit$transcript), 4L)
  expect_true(nzchar(fit$learning_log))
  # every response got a decision back
  expect_true(all(!is.na(fit$results$exact_match)))
})

test_that("the learning log is carried forward, not reset each batch", {
  tr <- demo_training(20)
  fit <- steer_train(tr, steer_provider_mock(), batch_size = 5,
                     batches = 4, quiet = TRUE)
  # batch b's prior log is batch b-1's updated log
  expect_equal(
    fit$transcript$prior_learning_log[-1],
    fit$transcript$updated_learning_log[-nrow(fit$transcript)]
  )
  # and the first batch starts from the task's seed log
  expect_equal(fit$transcript$prior_learning_log[[1]],
               attr(tr, "steer_task")$seed_log)
})

test_that("the transcript records the prompt that was actually sent", {
  # Regression guard: the prompt used to be built inside the transcript
  # `tibble()` call, where the data mask resolved `batch` to the batch-number
  # column rather than to the batch itself.
  fit <- steer_train(demo_training(10), steer_provider_mock(),
                     batch_size = 5, batches = 2, quiet = TRUE)
  expect_match(fit$transcript$classification_prompt[[1]], "R001", fixed = TRUE)
  expect_match(fit$transcript$classification_prompt[[2]], "R006", fixed = TRUE)
  expect_false(grepl("R006", fit$transcript$classification_prompt[[1]], fixed = TRUE))
})

test_that("the manifest records what produced the run", {
  fit <- steer_train(demo_training(10), steer_provider_mock(),
                     batch_size = 5, batches = 2, quiet = TRUE)
  m <- stats::setNames(fit$manifest$value, fit$manifest$item)
  expect_equal(unname(m[["provider"]]), "mock")
  expect_equal(unname(m[["n_batches"]]), "2")
  expect_true(nzchar(m[["codebook_hash"]]))
  expect_true(nzchar(m[["log_hash"]]))
})

test_that("classification applies the fit and returns tidy output", {
  fit <- steer_train(demo_training(10), steer_provider_mock(),
                     batch_size = 5, batches = 2, quiet = TRUE)
  newdata <- data.frame(
    id = sprintf("N%02d", 1:7),
    text = rep(c("good person", "tax policy"), length.out = 7),
    stringsAsFactors = FALSE
  )
  out <- steer_classify(newdata, fit, id = "id", text = "text",
                        batch_size = 3, quiet = TRUE)
  expect_s3_class(out, "steer_coded")
  expect_equal(nrow(out), 7L)
  expect_true(all(out$n_codes >= 1L))
  expect_true("ai_groups" %in% names(out))
})

test_that("classification resumes from a checkpoint instead of redoing work", {
  skip_if_not_installed("withr")
  fit <- steer_train(demo_training(10), steer_provider_mock(),
                     batch_size = 5, batches = 2, quiet = TRUE)
  newdata <- data.frame(id = sprintf("N%02d", 1:6),
                        text = rep("good person", 6), stringsAsFactors = FALSE)
  cp <- withr::local_tempfile(fileext = ".rds")

  first <- steer_classify(newdata[1:3, ], fit, id = "id", text = "text",
                          batch_size = 3, checkpoint = cp, quiet = TRUE)
  expect_equal(nrow(first), 3L)

  second <- steer_classify(newdata, fit, id = "id", text = "text",
                           batch_size = 3, checkpoint = cp, resume = TRUE,
                           quiet = TRUE)
  expect_equal(nrow(second), 6L)
  expect_equal(sum(duplicated(second$response_id)), 0L)
})

test_that("classifying with a different model than was trained warns", {
  fit <- steer_train(demo_training(10), steer_provider_mock(),
                     batch_size = 5, batches = 2, quiet = TRUE)
  other <- steer_provider_mock()
  other$model <- "some-other-model"
  newdata <- data.frame(id = "N1", text = "good person", stringsAsFactors = FALSE)
  expect_warning(
    steer_classify(newdata, fit, id = "id", text = "text", quiet = TRUE,
                   provider = other),
    "portability test"
  )
})

test_that("validation scores the coded data against held-out human coding", {
  fit <- steer_train(demo_training(10), steer_provider_mock(),
                     batch_size = 5, batches = 2, quiet = TRUE)
  newdata <- data.frame(id = c("V1", "V2"),
                        text = c("good person", "tax policy"),
                        stringsAsFactors = FALSE)
  coded <- steer_classify(newdata, fit, id = "id", text = "text", quiet = TRUE)
  val <- data.frame(id = c("V1", "V2"), codes = c("1", "2"),
                    stringsAsFactors = FALSE)
  res <- steer_validate(coded, val, id = "id", codes = "codes")
  expect_true(all(c("code", "group") %in% res$level))
  expect_equal(res$n[[1]], 2L)
})

test_that("validation reports rows it could not match", {
  fit <- steer_train(demo_training(10), steer_provider_mock(),
                     batch_size = 5, batches = 2, quiet = TRUE)
  coded <- steer_classify(data.frame(id = "V1", text = "good person"),
                          fit, id = "id", text = "text", quiet = TRUE)
  val <- data.frame(id = c("V1", "V_missing"), codes = c("1", "2"),
                    stringsAsFactors = FALSE)
  expect_message(
    steer_validate(coded, val, id = "id", codes = "codes"),
    "no match"
  )
})

test_that("drift compares a fresh run against an archived one", {
  a <- data.frame(response_id = c("1", "2"), ai_codes = c("1", "2"),
                  stringsAsFactors = FALSE)
  b <- data.frame(response_id = c("1", "2"), ai_codes = c("1", "3"),
                  stringsAsFactors = FALSE)
  d <- steer_drift(a, b, codebook = demo_codebook())
  expect_equal(d$exact_set, 0.5)
})
