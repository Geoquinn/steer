#' Create a codebook
#'
#' A codebook is the fixed, theory-driven scheme the model is asked to apply:
#' the categories you would hand a human coder, written out so a model can read
#' them. It is the object most likely to differ between two studies, or between
#' two waves of the same one, so everything downstream reads the label space
#' from here rather than hard-coding it.
#'
#' Codes must be the consecutive integers `1:k`. That is a deliberate
#' restriction: the structured-output schema sent to the provider constrains the
#' model to an integer enumeration, and gaps in the sequence make the
#' constraint, the validation and the agreement statistics disagree with one
#' another. Recode a sparse scheme before building the codebook, and keep the
#' original numbering in a crosswalk (see [steer_crosswalk()]).
#'
#' @param x A data frame with one row per code. Must contain a code column and
#'   a label column; a criteria column is strongly recommended because it is
#'   what the model actually reads.
#' @param code,label,criteria Column names in `x`. Defaults follow the names
#'   used by [steer_codebook_template()].
#' @param group,group_label Optional column names giving a coarser grouping --
#'   the handful of themes a few dozen fine-grained codes roll up into. When
#'   supplied, agreement can be reported at both levels.
#' @param name A short identifier for this codebook, used in manifests and
#'   printed output.
#'
#' @return An object of class `steer_codebook`.
#' @seealso [steer_codebook_text()] for the rendering the model sees.
#' @examples
#' cb <- steer_codebook(steer_codebook_template(), name = "demo")
#' cb
#' @export
steer_codebook <- function(x,
                           code = "code",
                           label = "label",
                           criteria = "criteria",
                           group = NULL,
                           group_label = NULL,
                           name = "codebook") {
  if (!is.data.frame(x)) {
    abort_steer("`x` must be a data frame with one row per code.")
  }
  required <- c(code, label)
  missing_cols <- setdiff(required, names(x))
  if (length(missing_cols)) {
    abort_steer(paste0(
      "Codebook is missing required column(s): ",
      paste(missing_cols, collapse = ", "), ".\n",
      "Available columns: ", paste(names(x), collapse = ", "), "."
    ))
  }

  codes <- suppressWarnings(as.integer(x[[code]]))
  if (anyNA(codes)) {
    abort_steer(paste0("Column `", code, "` contains values that are not whole numbers."))
  }

  out <- tibble::tibble(
    code     = codes,
    label    = as.character(x[[label]]),
    criteria = if (criteria %in% names(x)) as.character(x[[criteria]]) else NA_character_
  )
  if (!is.null(group) && group %in% names(x)) {
    out$group <- suppressWarnings(as.integer(x[[group]]))
    out$group_label <- if (!is.null(group_label) && group_label %in% names(x)) {
      as.character(x[[group_label]])
    } else {
      paste0("Group ", out$group)
    }
  }
  out <- out[order(out$code), , drop = FALSE]

  k <- nrow(out)
  if (!identical(out$code, seq_len(k))) {
    abort_steer(paste0(
      "Codes must be the consecutive integers 1:", k, ".\n",
      "Found: ", paste(utils::head(out$code, 20), collapse = ", "),
      if (k > 20) ", ..." else "", "\n",
      "Recode the scheme first and keep the original numbering in a crosswalk."
    ))
  }
  if (anyDuplicated(out$label)) {
    dup <- unique(out$label[duplicated(out$label)])
    cli::cli_warn(c(
      "Duplicate code labels: {.val {dup}}.",
      i = "Labels are used to match codes across years; duplicates make a crosswalk ambiguous."
    ))
  }

  structure(
    out,
    class = c("steer_codebook", class(out)),
    steer_name = name,
    steer_k = k,
    steer_has_groups = "group" %in% names(out)
  )
}

#' Number of codes in a codebook
#' @param x A `steer_codebook`.
#' @return An integer.
#' @examples
#' steer_k(steer_codebook(steer_codebook_template()))
#' @export
steer_k <- function(x) {
  if (!inherits(x, "steer_codebook")) abort_steer("`x` must be a `steer_codebook`.")
  attr(x, "steer_k")
}

#' Render a codebook as the text the model reads
#'
#' Every request embeds this rendering. It is deliberately plain: one line per
#' code, number first, so the model can quote a number back without ambiguity.
#'
#' @param x A `steer_codebook`.
#' @return A length-one character string.
#' @examples
#' cat(steer_codebook_text(steer_codebook(steer_codebook_template())))
#' @export
steer_codebook_text <- function(x) {
  if (!inherits(x, "steer_codebook")) abort_steer("`x` must be a `steer_codebook`.")
  crit <- ifelse(is.na(x$criteria), "", paste0(": ", x$criteria))
  paste0(x$code, ") ", x$label, crit, collapse = "\n")
}

#' Roll topic codes up to their groups
#'
#' @param x A `steer_codebook` built with a `group` column.
#' @param codes An integer vector of topic codes.
#' @return An integer vector of group codes.
#' @examples
#' cb <- steer_codebook(steer_codebook_template(),
#'                      group = "group", group_label = "group_label")
#' steer_to_group(cb, c(1L, 2L))
#' @export
steer_to_group <- function(x, codes) {
  if (!isTRUE(attr(x, "steer_has_groups"))) {
    abort_steer("This codebook has no group column, so codes cannot be rolled up.")
  }
  if (!length(codes)) return(integer(0))
  sort(unique(x$group[match(codes, x$code)]))
}

#' A minimal codebook to copy
#'
#' Returns the column layout [steer_codebook()] expects, with three example
#' rows. Useful as a starting point, and as the fixture the tests run against.
#'
#' @return A data frame.
#' @examples
#' steer_codebook_template()
#' @export
steer_codebook_template <- function() {
  tibble::tibble(
    code = 1:3,
    label = c("General", "Policy", "Personality"),
    criteria = c(
      "A generic evaluative statement giving no more specific reason.",
      "Any reference to a policy, rule, programme or institutional decision.",
      "Any reference to an individual's character, ability or temperament."
    ),
    group = c(3L, 1L, 2L),
    group_label = c("Miscellaneous", "Policy", "Traits")
  )
}

#' Match two codebooks by label
#'
#' Builds the crosswalk you need before pooling coded data across years. Codes
#' are matched on a normalised label (case, spacing and punctuation ignored),
#' never on the number, because schemes renumber between waves -- code 33 is
#' Racial Issues in the 2020 ANES scheme and Judiciary in the 2024 one.
#'
#' @param from,to `steer_codebook` objects.
#' @return A tibble with one row per code in `to`, giving the matching code in
#'   `from` (or `NA`) and a status of `"same code"`, `"renumbered"` or `"new"`.
#' @examples
#' a <- steer_codebook(steer_codebook_template(), name = "a")
#' steer_crosswalk(a, a)
#' @export
steer_crosswalk <- function(from, to) {
  if (!inherits(from, "steer_codebook") || !inherits(to, "steer_codebook")) {
    abort_steer("`from` and `to` must both be `steer_codebook` objects.")
  }
  norm <- function(s) gsub("[^a-z0-9]", "", tolower(s))
  lookup <- stats::setNames(from$code, norm(from$label))
  matched <- unname(lookup[norm(to$label)])
  tibble::tibble(
    code_to = to$code,
    label = to$label,
    code_from = matched,
    status = ifelse(
      is.na(matched), "new",
      ifelse(matched == to$code, "same code", "renumbered")
    )
  )
}

#' @export
print.steer_codebook <- function(x, ...) {
  cli::cli_h3("steer codebook {.val {attr(x, 'steer_name')}}")
  n_groups <- if (isTRUE(attr(x, "steer_has_groups"))) length(unique(x$group)) else 0L
  cli::cli_text("{steer_k(x)} codes")
  if (n_groups > 0L) cli::cli_text("nested in {n_groups} groups")
  n_show <- min(5L, nrow(x))
  for (i in seq_len(n_show)) {
    cli::cli_text("  {x$code[i]}. {x$label[i]}")
  }
  if (nrow(x) > n_show) cli::cli_text("  ... and {nrow(x) - n_show} more")
  invisible(x)
}
