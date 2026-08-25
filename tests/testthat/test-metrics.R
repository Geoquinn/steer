test_that("code parsing is order- and format-insensitive", {
  expect_equal(steer_parse_codes("5,13,33"), c(5L, 13L, 33L))
  expect_equal(steer_parse_codes("33, 5 ,13"), c(5L, 13L, 33L))
  expect_equal(steer_parse_codes("c(13, 5, 5)"), c(5L, 13L))
  expect_equal(steer_parse_codes(NA), integer(0))
  expect_equal(steer_parse_codes(""), integer(0))
  expect_equal(steer_parse_codes("  "), integer(0))
})

test_that("codes outside the label space are discarded", {
  # the last line of defence when a provider ignores its own schema
  expect_equal(steer_parse_codes("5,99,0,-2", k = 35), 5L)
  expect_equal(steer_parse_codes("40", k = 35), integer(0))
  expect_equal(steer_parse_codes("40", k = 43), 40L)
})

test_that("code strings round-trip to a canonical form", {
  expect_equal(steer_codes_to_string(c(13L, 5L, 5L)), "5,13")
  expect_equal(steer_codes_to_string(integer(0)), "")
  expect_equal(
    steer_codes_to_string(steer_parse_codes("13,5")),
    steer_codes_to_string(steer_parse_codes("5,13"))
  )
})

test_that("perfect and total disagreement hit the expected bounds", {
  perfect <- steer_agreement(list(c(1L, 2L), 3L), list(c(1L, 2L), 3L), k = 5)
  expect_equal(perfect$exact_set, 1)
  expect_equal(perfect$jaccard, 1)
  expect_equal(perfect$micro_f1, 1)
  expect_equal(perfect$kappa, 1)

  none <- steer_agreement(list(1L, 2L), list(3L, 4L), k = 5)
  expect_equal(none$exact_set, 0)
  expect_equal(none$jaccard, 0)
  expect_equal(none$micro_f1, 0)
})

test_that("the response-level F1 convention is the documented one", {
  # both empty scores 1
  both_empty <- steer_agreement(list(integer(0)), list(integer(0)), k = 5)
  expect_equal(both_empty$response_f1, 1)
  # no overlap scores 0, it is not dropped
  no_overlap <- steer_agreement(list(1L), list(2L), k = 5)
  expect_equal(no_overlap$response_f1, 0)
  # partial overlap is the harmonic mean
  partial <- steer_agreement(list(c(1L, 2L)), list(c(2L, 3L)), k = 5)
  expect_equal(partial$response_f1, 0.5)
})

test_that("kappa is dropped, not scored as perfect, when it is undefined", {
  # both coders assigned nothing: percent agreement is 1 but kappa is undefined
  x <- steer_agreement(list(integer(0), c(1L, 2L)), list(integer(0), c(1L, 2L)), k = 5)
  expect_equal(x$pct_agreement, 1)
  expect_equal(x$kappa, 1)          # mean over the one defined response
  expect_false(is.na(x$kappa))
})

test_that("micro-averaging pools decisions rather than averaging responses", {
  pred <- list(c(1L, 2L, 3L), 1L)
  ref  <- list(1L, c(1L, 2L, 3L))
  a <- steer_agreement(pred, ref, k = 5)
  # tp = 1 + 1 = 2, fp = 2 + 0 = 2, fn = 0 + 2 = 2
  expect_equal(a$micro_precision, 0.5)
  expect_equal(a$micro_recall, 0.5)
  expect_equal(a$micro_f1, 0.5)
})

test_that("mismatched inputs fail loudly", {
  expect_error(steer_agreement(list(1L), list(1L, 2L), k = 5), "same length")
  expect_error(steer_agreement(list(), list(), k = 5), "Nothing to compare")
})

test_that("per-code diagnostics separate 'never used' from 'never agreed'", {
  d <- steer_code_diagnostics(list(1L, 2L), list(1L, 3L), k = 4)
  expect_equal(d$f1[d$code == 1L], 1)      # used and agreed
  expect_equal(d$f1[d$code == 2L], 0)      # used, never agreed
  expect_equal(d$f1[d$code == 3L], 0)      # used by reference only
  expect_true(is.na(d$f1[d$code == 4L]))   # never used by anyone
  expect_equal(d$n_reference[d$code == 1L], 1L)
})

test_that("character columns are accepted wherever code lists are", {
  a <- steer_agreement(c("1,2", "3"), c("1,2", "3"), k = 5)
  expect_equal(a$exact_set, 1)
})
