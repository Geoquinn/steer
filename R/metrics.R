#' Multi-label agreement between two sets of codes
#'
#' Open-ended coding is a multi-label problem: one response can carry a policy
#' reason, a character judgment and a comparison to the other candidate at once.
#' Single-label statistics do not apply, so `steer_agreement()` reports the
#' family of measures that do, computed by one implementation used at every
#' stage of the workflow -- human against human, model against the reconciled
#' standard, and the finished database against held-out human coding.
#'
#' Two conventions are fixed here, because leaving them implicit is how a
#' project ends up with two incompatible versions of the same table:
#'
#' * **Response-level F1.** Both sets empty scores 1. One or both non-empty with
#'   no overlap scores 0. Otherwise the usual harmonic mean.
#' * **Respondent-level kappa.** Each response becomes a binary vector of length
#'   `k`. Where both coders assigned nothing the expected-agreement term is 1,
#'   kappa is undefined, and that response is dropped from the mean rather than
#'   silently scored as perfect.
#'
#' @param pred,ref Lists of integer vectors, the same length. `pred` is the
#'   assignment being evaluated (the model, or coder 1); `ref` is the standard
#'   it is compared against (the human benchmark, or coder 2). Character vectors
#'   are parsed with [steer_parse_codes()].
#' @param k Size of the label space.
#' @param label Optional description carried into the result.
#'
#' @return A one-row tibble: `n`, `pct_agreement`, `kappa`, `exact_set`,
#'   `jaccard`, `response_f1`, `micro_precision`, `micro_recall`, `micro_f1`,
#'   `mean_pred_codes`, `mean_ref_codes`.
#'
#' @examples
#' steer_agreement(list(c(1L, 2L), 3L), list(c(1L, 2L), c(2L, 3L)), k = 3)
#' @export
steer_agreement <- function(pred, ref, k, label = NA_character_) {
  pred <- as_code_list(pred, k)
  ref  <- as_code_list(ref, k)
  if (length(pred) != length(ref)) {
    abort_steer(paste0(
      "`pred` and `ref` must be the same length (got ",
      length(pred), " and ", length(ref), ")."
    ))
  }
  if (!length(pred)) {
    abort_steer("Nothing to compare: `pred` and `ref` are empty.")
  }
  k <- as.integer(k)

  tp <- sum(vapply(seq_along(pred), function(i) length(intersect(pred[[i]], ref[[i]])), integer(1)))
  fp <- sum(vapply(seq_along(pred), function(i) length(setdiff(pred[[i]], ref[[i]])), integer(1)))
  fn <- sum(vapply(seq_along(pred), function(i) length(setdiff(ref[[i]], pred[[i]])), integer(1)))

  micro_p <- if (tp + fp > 0) tp / (tp + fp) else NA_real_
  micro_r <- if (tp + fn > 0) tp / (tp + fn) else NA_real_
  micro_f <- harmonic(micro_p, micro_r)

  per <- vapply(seq_along(pred), function(i) {
    a <- pred[[i]]; h <- ref[[i]]
    disagree <- length(setdiff(a, h)) + length(setdiff(h, a))
    po <- (k - disagree) / k
    abar <- length(a) / k
    hbar <- length(h) / k
    pe <- abar * hbar + (1 - abar) * (1 - hbar)
    kap <- if (pe >= 1) NA_real_ else (po - pe) / (1 - pe)
    c(
      pct = po,
      kappa = kap,
      exact = as.numeric(setequal(a, h)),
      jaccard = jaccard_one(a, h),
      f1 = response_f1_one(a, h),
      n_pred = length(a),
      n_ref = length(h)
    )
  }, numeric(7))

  tibble::tibble(
    comparison      = label,
    n               = length(pred),
    pct_agreement   = mean(per["pct", ]),
    kappa           = mean(per["kappa", ], na.rm = TRUE),
    exact_set       = mean(per["exact", ]),
    jaccard         = mean(per["jaccard", ]),
    response_f1     = mean(per["f1", ]),
    micro_precision = micro_p,
    micro_recall    = micro_r,
    micro_f1        = micro_f,
    mean_pred_codes = mean(per["n_pred", ]),
    mean_ref_codes  = mean(per["n_ref", ])
  )
}

#' Per-code diagnostics
#'
#' Where the aggregate number hides the story. Reports precision, recall and F1
#' for every code separately, with the number of times the reference actually
#' used it -- the count matters, because an F1 of 0.44 on four reference cases
#' says something very different from the same figure on four hundred.
#'
#' @inheritParams steer_agreement
#' @param codes Integer vector of codes to report. Defaults to `1:k`.
#' @param labels Optional character vector of code labels, same length as `codes`.
#' @return A tibble with one row per code.
#' @examples
#' cb <- steer_codebook(steer_codebook_template())
#' steer_code_diagnostics(
#'   pred = list(1L, c(1L, 2L)),
#'   ref  = list(1L, 3L),
#'   k = steer_k(cb), labels = cb$label
#' )
#' @export
steer_code_diagnostics <- function(pred, ref, k, codes = NULL, labels = NULL) {
  pred <- as_code_list(pred, k)
  ref  <- as_code_list(ref, k)
  k <- as.integer(k)
  codes <- codes %||% seq_len(k)
  if (!is.null(labels) && length(labels) != length(codes)) {
    abort_steer("`labels` must be the same length as `codes`.")
  }

  rows <- lapply(seq_along(codes), function(j) {
    code <- codes[[j]]
    in_pred <- vapply(pred, function(v) code %in% v, logical(1))
    in_ref  <- vapply(ref,  function(v) code %in% v, logical(1))
    tp <- sum(in_pred & in_ref)
    fp <- sum(in_pred & !in_ref)
    fn <- sum(!in_pred & in_ref)
    p <- if (tp + fp > 0) tp / (tp + fp) else NA_real_
    r <- if (tp + fn > 0) tp / (tp + fn) else NA_real_
    # A code neither coder ever used is undefined, not zero; a code that was
    # used but never agreed on is a real zero.
    f <- if (tp + fp + fn == 0L) {
      NA_real_
    } else {
      h <- harmonic(p, r)
      if (is.na(h)) 0 else h
    }
    tibble::tibble(
      code = as.integer(code),
      label = if (is.null(labels)) NA_character_ else labels[[j]],
      tp = tp, fp = fp, fn = fn,
      precision = p, recall = r, f1 = f,
      n_reference = tp + fn
    )
  })
  do.call(rbind, rows)
}

#' Reliability across an entire coded data set
#'
#' Convenience wrapper that runs [steer_agreement()] once per group and, when
#' the codebook carries groups, again at the rolled-up level. This is the
#' function that produces the reliability tables in a paper.
#'
#' @param data A data frame.
#' @param pred,ref Column names holding the two code assignments.
#' @param codebook A `steer_codebook`.
#' @param by Optional column name to split on (a condition or question).
#' @param levels Which label spaces to report: `"code"`, `"group"` or both.
#' @return A tibble with one row per group and level.
#' @examples
#' # Two coders, or a model and a coder, held in two columns of one data frame.
#' d <- data.frame(
#'   condition = c("A", "A", "B", "B"),
#'   coder_1   = c("1", "1,2", "2", "3"),
#'   coder_2   = c("1", "2",   "2", "1")
#' )
#' steer_reliability(d, pred = "coder_1", ref = "coder_2",
#'                   codebook = steer_codebook(steer_codebook_template()),
#'                   by = "condition")
#' @export
steer_reliability <- function(data, pred, ref, codebook,
                              by = NULL, levels = c("code", "group")) {
  if (!inherits(codebook, "steer_codebook")) {
    abort_steer("`codebook` must be a `steer_codebook`.")
  }
  levels <- match.arg(levels, c("code", "group"), several.ok = TRUE)
  has_groups <- isTRUE(attr(codebook, "steer_has_groups"))
  if ("group" %in% levels && !has_groups) {
    levels <- setdiff(levels, "group")
  }
  for (col in c(pred, ref, by)) {
    if (!is.null(col) && !col %in% names(data)) {
      abort_steer(paste0("Column `", col, "` not found in `data`."))
    }
  }

  k <- steer_k(codebook)
  n_groups <- if (has_groups) length(unique(codebook$group)) else NA_integer_
  split_key <- if (is.null(by)) rep("all", nrow(data)) else as.character(data[[by]])
  keys <- unique(split_key)

  out <- list()
  for (key in keys) {
    idx <- which(split_key == key)
    p_codes <- lapply(data[[pred]][idx], steer_parse_codes, k = k)
    r_codes <- lapply(data[[ref]][idx],  steer_parse_codes, k = k)
    if ("code" %in% levels) {
      row <- steer_agreement(p_codes, r_codes, k = k, label = paste(pred, "vs", ref))
      row$level <- "code"
      row[[if (is.null(by)) "group_key" else by]] <- key
      out[[length(out) + 1L]] <- row
    }
    if ("group" %in% levels) {
      pg <- lapply(p_codes, function(v) steer_to_group(codebook, v))
      rg <- lapply(r_codes, function(v) steer_to_group(codebook, v))
      row <- steer_agreement(pg, rg, k = n_groups, label = paste(pred, "vs", ref))
      row$level <- "group"
      row[[if (is.null(by)) "group_key" else by]] <- key
      out[[length(out) + 1L]] <- row
    }
  }
  do.call(rbind, out)
}

# ---------------------------------------------------------------- internals

#' @keywords internal
as_code_list <- function(x, k) {
  if (is.list(x) && !is.data.frame(x)) {
    return(lapply(x, function(v) {
      if (is.character(v)) steer_parse_codes(v, k) else sort(unique(as.integer(v)))
    }))
  }
  lapply(x, steer_parse_codes, k = k)
}

#' @keywords internal
harmonic <- function(p, r) {
  # NA is reserved for genuinely undefined: a precision or recall with no
  # denominator. Two defined zeros are a real zero -- the model and the human
  # agreed on nothing, which is a score, not a missing value.
  if (is.na(p) || is.na(r)) return(NA_real_)
  if ((p + r) == 0) return(0)
  2 * p * r / (p + r)
}

#' @keywords internal
jaccard_one <- function(a, h) {
  u <- union(a, h)
  if (!length(u)) return(1)
  length(intersect(a, h)) / length(u)
}

#' @keywords internal
response_f1_one <- function(a, h) {
  if (!length(a) && !length(h)) return(1)
  tp <- length(intersect(a, h))
  if (tp == 0) return(0)
  p <- tp / length(a)
  r <- tp / length(h)
  2 * p * r / (p + r)
}
