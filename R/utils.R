#' @keywords internal
`%||%` <- function(x, y) if (is.null(x) || length(x) == 0L) y else x

#' Parse a free-form code cell into a clean integer vector
#'
#' Accepts anything a coder or a model might produce -- `"5,13,33"`, `"5; 13"`,
#' `"c(5, 13)"`, a bare number, `NA` -- and returns a sorted, deduplicated
#' integer vector containing only codes inside `1:k`. Values outside the range
#' are dropped, which is the last line of defence against a model inventing a
#' code that the provider's schema failed to reject.
#'
#' @param x A length-one character or numeric value, or `NA`.
#' @param k Size of the label space. Codes outside `1:k` are discarded.
#' @return An integer vector, possibly of length zero.
#' @examples
#' steer_parse_codes("5, 13, 33")
#' steer_parse_codes("c(11,11,2)")
#' steer_parse_codes(NA)
#' @export
steer_parse_codes <- function(x, k = 35L) {
  if (length(x) == 0L) return(integer(0))
  x <- as.character(x)[[1L]]
  if (is.na(x) || !nzchar(trimws(x))) return(integer(0))
  # The minus sign is part of the number. Without it "-2" reads as 2, which is
  # inside 1:k and would be silently accepted.
  found <- regmatches(x, gregexpr("-?[0-9]+", x))[[1L]]
  if (!length(found)) return(integer(0))
  out <- suppressWarnings(as.integer(found))
  out <- out[!is.na(out) & out >= 1L & out <= as.integer(k)]
  sort(unique(out))
}

#' Render an integer code vector as a canonical string
#'
#' The inverse of [steer_parse_codes()]. Always ascending, deduplicated and
#' comma separated, so two coders who listed the same codes in a different
#' order produce identical strings.
#'
#' @param x An integer vector of codes.
#' @return A length-one character string; `""` for an empty vector.
#' @examples
#' steer_codes_to_string(c(13L, 5L, 5L))
#' @export
steer_codes_to_string <- function(x) {
  x <- suppressWarnings(as.integer(x))
  x <- sort(unique(x[!is.na(x)]))
  if (!length(x)) "" else paste(x, collapse = ",")
}

#' @keywords internal
safe_chr <- function(x) {
  if (is.null(x) || length(x) == 0L) return(NA_character_)
  if (is.list(x)) {
    return(as.character(jsonlite::toJSON(x, auto_unbox = TRUE, null = "null")))
  }
  as.character(x)[[1L]]
}

#' @keywords internal
abort_steer <- function(message, class = NULL, ...) {
  rlang::abort(message, class = c(class, "steer_error"), ...)
}

#' @keywords internal
is_string <- function(x) is.character(x) && length(x) == 1L && !is.na(x)

#' @keywords internal
chunk_indices <- function(n, size) {
  if (n <= 0L) return(list())
  starts <- seq.int(1L, n, by = size)
  lapply(starts, function(s) seq.int(s, min(s + size - 1L, n)))
}

#' @keywords internal
hash_string <- function(x) {
  # Dependency-free polynomial digest, computed in doubles so it cannot
  # overflow. Enough to detect that a codebook or learning log changed between
  # runs and to stamp a manifest; not a cryptographic hash.
  s <- paste(as.character(x), collapse = "\n")
  if (!nzchar(s)) return("0000000000")
  bytes <- as.integer(charToRaw(s))
  h <- 0
  for (v in bytes) h <- (h * 31 + v) %% 1000000007
  formatC(h, width = 10, format = "d", flag = "0")
}
