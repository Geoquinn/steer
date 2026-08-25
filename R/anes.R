#' Read a consolidated ANES open-ended workbook
#'
#' A convenience wrapper, not the way into the package. It assembles the same
#' objects you would build yourself with [steer_codebook()], [steer_task()] and
#' [steer_training()], but reads them from the consolidated workbooks produced
#' for one specific project (`2020_Open_Ended_Class.xlsx`,
#' `2024_Open_Ended_Class.xlsx`), whose sheet names, identifier column and
#' condition labels it knows about.
#'
#' If you are coding your own text, ignore this function entirely and build the
#' four objects directly -- see `vignette("steer")`. Nothing else in the package
#' assumes an ANES layout, or a survey.
#'
#' The two supported years differ only in the size of the code space and the
#' names of the conditions, which is exactly the difference the general
#' interface is built to absorb.
#'
#' @param path Path to the workbook.
#' @param year `2020` or `2024`. Determines the code-column suffix and the
#'   identifier column, both of which follow the workbook's own conventions.
#' @param rules,seed_logs,focus Optional named lists, one entry per condition,
#'   supplying the condition-specific prompt blocks. Without them the tasks fall
#'   back to generic wording, which will not reproduce the published runs.
#'
#' @return A list with `codebook`, `tasks`, `training`, `validation`, `full`
#'   and `data`.
#'
#' @examplesIf requireNamespace("readxl", quietly = TRUE) && file.exists("2020_Open_Ended_Class.xlsx")
#' anes <- steer_read_anes("2020_Open_Ended_Class.xlsx", year = 2020)
#' anes$codebook
#' @export
steer_read_anes <- function(path, year = c(2020, 2024),
                               rules = NULL, seed_logs = NULL, focus = NULL) {
  if (!requireNamespace("readxl", quietly = TRUE)) {
    abort_steer("Reading a workbook needs the readxl package: install.packages('readxl')")
  }
  if (!file.exists(path)) abort_steer(paste0("File not found: ", path))
  year <- as.integer(year[[1L]])
  if (!year %in% c(2020L, 2024L)) abort_steer("`year` must be 2020 or 2024.")

  cfg <- if (year == 2020L) {
    list(sheet = "2020_Open_Ended_Class", cb_sheet = "codebook_35",
         id = "V200001", suffix = "35",
         questions = c(
           "Biden Likes" = "What is it that you like about Joe Biden?",
           "Biden Dislikes" = "What is it that you dislike about Joe Biden?",
           "Trump Likes" = "What is it that you like about Donald Trump?",
           "Trump Dislikes" = "What is it that you dislike about Donald Trump?"
         ))
  } else {
    list(sheet = "2024_Open_Ended_Class", cb_sheet = "codebook_43",
         id = "V240001", suffix = "43",
         questions = c(
           "Harris Likes" = "What is it that you like about Kamala Harris?",
           "Harris Dislikes" = "What is it that you dislike about Kamala Harris?",
           "Trump Likes" = "What is it that you like about Donald Trump?",
           "Trump Dislikes" = "What is it that you dislike about Donald Trump?"
         ))
  }

  raw <- readxl::read_excel(path, sheet = cfg$sheet, col_types = "text",
                            .name_repair = "minimal")
  cb_raw <- readxl::read_excel(path, sheet = cfg$cb_sheet)
  names(cb_raw)[names(cb_raw) == "topic_code"] <- "code"
  names(cb_raw)[names(cb_raw) == "topic_label"] <- "label"
  names(cb_raw)[names(cb_raw) == "coding_criteria"] <- "criteria"

  codebook <- steer_codebook(
    cb_raw, code = "code", label = "label", criteria = "criteria",
    group = "major_code", group_label = "major_label",
    name = paste0("ANES ", year)
  )

  col <- function(stem) paste0(stem, "_", cfg$suffix)
  need <- c("condition", cfg$id, "response_text", "in_full_ai", "in_training",
            "in_validation", col("ai_codes"), col("train_agreed_codes"),
            col("val_human_codes"))
  missing_cols <- setdiff(need, names(raw))
  if (length(missing_cols)) {
    abort_steer(paste0(
      "Workbook is missing expected column(s): ",
      paste(missing_cols, collapse = ", "), "."
    ))
  }

  flag <- function(x) !is.na(x) & x == "1"
  conds <- names(cfg$questions)

  tasks <- lapply(conds, function(cd) {
    steer_task(
      name = cd,
      question = unname(cfg$questions[[cd]]),
      rules = if (!is.null(rules)) rules[[cd]] %||% "" else "",
      seed_log = if (!is.null(seed_logs)) seed_logs[[cd]] else NULL,
      focus = if (!is.null(focus)) focus[[cd]] %||% "" else ""
    )
  })
  names(tasks) <- conds

  training <- lapply(conds, function(cd) {
    d <- raw[raw$condition == cd & flag(raw$in_training), , drop = FALSE]
    d <- d[!is.na(d[[col("train_agreed_codes")]]) &
             nzchar(d[[col("train_agreed_codes")]]), , drop = FALSE]
    if (!nrow(d)) return(NULL)
    steer_training(d, id = cfg$id, text = "response_text",
                   codes = col("train_agreed_codes"),
                   codebook = codebook, task = tasks[[cd]])
  })
  names(training) <- conds

  validation <- lapply(conds, function(cd) {
    d <- raw[raw$condition == cd & flag(raw$in_validation), , drop = FALSE]
    tibble::tibble(
      response_id = as.character(d[[cfg$id]]),
      response_text = d$response_text,
      human_codes = d[[col("val_human_codes")]]
    )
  })
  names(validation) <- conds

  full <- lapply(conds, function(cd) {
    d <- raw[raw$condition == cd & flag(raw$in_full_ai), , drop = FALSE]
    tibble::tibble(
      response_id = as.character(d[[cfg$id]]),
      response_text = d$response_text,
      archived_ai_codes = d[[col("ai_codes")]]
    )
  })
  names(full) <- conds

  list(year = year, codebook = codebook, tasks = tasks,
       training = training, validation = validation, full = full, data = raw)
}

#' Reproduce the archived ANES validation statistics for a year
#'
#' Scores the archived AI codes in a consolidated workbook against its held-out
#' human coding, without calling any API. Use it as a regression test: if this
#' stops matching the published numbers, something upstream changed.
#'
#' Like [steer_read_anes()], this is project-specific scaffolding. The general
#' equivalent is [steer_validate()], which takes any coded data and any
#' human-coded reference.
#'
#' @param anes The list returned by [steer_read_anes()].
#' @param conditions Which conditions to score. Defaults to all.
#' @return A tibble of agreement statistics, one row per condition and level.
#' @export
steer_anes_validation <- function(anes, conditions = NULL) {
  conds <- conditions %||% names(anes$full)
  rows <- lapply(conds, function(cd) {
    full <- anes$full[[cd]]
    val <- anes$validation[[cd]]
    coded <- tibble::tibble(response_id = full$response_id,
                            ai_codes = full$archived_ai_codes)
    out <- steer_validate(coded, val, id = "response_id", codes = "human_codes",
                          codebook = anes$codebook)
    out$condition <- cd
    out
  })
  do.call(rbind, rows)
}
