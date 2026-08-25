# ---------------------------------------------------------------------------
# ANES 2024: full workflow with steer.
#
# Identical to scripts/run_2020.R apart from the workbook and the year. That is
# the point of the package: the year-to-year difference is data, not code.
#
# Nothing here calls an API unless you set DRY_RUN <- FALSE.
# ---------------------------------------------------------------------------

library(steer)

DRY_RUN   <- TRUE                        # TRUE uses the mock provider
WORKBOOK  <- "2024_Open_Ended_Class.xlsx"
OUT_DIR   <- "steer_output_2024"
dir.create(OUT_DIR, showWarnings = FALSE)

provider <- if (DRY_RUN) {
  steer_provider_mock()
} else {
  steer_provider("openai", model = "gpt-5.5", reasoning_effort = "high")
}

# --- condition-specific prompt blocks --------------------------------------
# These are what actually differ between the four questions. Paste the blocks
# from the original per-condition Rmd files here; anything omitted falls back to
# generic wording, which will not reproduce the published run.
# NOTE: the 2024 scheme has 43 codes, not 35, and several 2020 codes were
# renumbered. Judiciary is 33 here (31 in 2020), Racial Issues 36 (was 33),
# Candidate Health 42 (was 34), Public Health / Covid 43 (was 35).
rules <- list(
  "Harris Likes" = paste(
    "- 'Not Trump' or lesser-of-two-evils logic is code 5.",
    "- Immigration is its own code (41); do not fold it into policy - other.",
    "- Harris's service as vice president is political experience (code 6).",
    sep = "\n"
  ),
  "Harris Dislikes" = "",
  "Trump Likes" = paste(
    "- Business, outsider or private-sector experience is code 7; his record as",
    "  president is code 6.",
    "- Immigration and border security are code 41.",
    sep = "\n"
  ),
  "Trump Dislikes" = ""
)

# --- load -------------------------------------------------------------------
anes <- steer_read_unified(WORKBOOK, year = 2024, rules = rules)
conditions <- names(anes$training)

cat("Codebook:", steer_k(anes$codebook), "codes\n")
print(vapply(anes$training, nrow, integer(1)))

# --- regression check: no API needed ----------------------------------------
# Reproduces the published validation table from the archived codes. If this
# stops matching, something upstream changed.
archived <- steer_archived_validation(anes)
print(archived[c("condition", "level", "n", "kappa", "micro_f1")])
write.csv(archived, file.path(OUT_DIR, "archived_validation.csv"), row.names = FALSE)

# --- stage A: calibrate ------------------------------------------------------
fits <- lapply(conditions, function(cd) {
  steer_train(
    anes$training[[cd]],
    provider   = provider,
    batch_size = 10,
    batches    = if (DRY_RUN) 2 else 20
  )
})
names(fits) <- conditions

training_agreement <- do.call(rbind, lapply(conditions, function(cd) {
  a <- steer_fit_agreement(fits[[cd]])
  a$condition <- cd
  a
}))
print(training_agreement[c("condition", "n", "kappa", "micro_f1")])

# --- stage B: classify the full universe ------------------------------------
coded <- lapply(conditions, function(cd) {
  steer_classify(
    anes$full[[cd]],
    fit        = fits[[cd]],
    id         = "response_id",
    text       = "response_text",
    batch_size = 25,
    checkpoint = file.path(OUT_DIR, paste0(gsub(" ", "_", cd), "_checkpoint.rds"))
  )
})
names(coded) <- conditions

# --- stage C: validate -------------------------------------------------------
validation <- do.call(rbind, lapply(conditions, function(cd) {
  v <- steer_validate(
    coded[[cd]], anes$validation[[cd]],
    id = "response_id", codes = "human_codes", codebook = anes$codebook
  )
  v$condition <- cd
  v
}))
print(validation[c("condition", "level", "n", "kappa", "micro_f1")])

# --- drift against the archived run -----------------------------------------
drift <- do.call(rbind, lapply(conditions, function(cd) {
  old <- data.frame(response_id = anes$full[[cd]]$response_id,
                    ai_codes = anes$full[[cd]]$archived_ai_codes,
                    stringsAsFactors = FALSE)
  d <- steer_drift(coded[[cd]], old, codebook = anes$codebook)
  d$condition <- cd
  d
}))
print(drift[c("condition", "n", "exact_set", "kappa", "micro_f1")])

# --- save --------------------------------------------------------------------
saveRDS(list(fits = fits, coded = coded, validation = validation, drift = drift),
        file.path(OUT_DIR, "steer_2024_run.rds"))

for (cd in conditions) {
  stem <- gsub(" ", "_", cd)
  write.csv(coded[[cd]], file.path(OUT_DIR, paste0(stem, "_coded.csv")), row.names = FALSE)
  write.csv(steer_transcript(fits[[cd]]),
            file.path(OUT_DIR, paste0(stem, "_dialogue.csv")), row.names = FALSE)
}
write.csv(validation, file.path(OUT_DIR, "validation.csv"), row.names = FALSE)

cat("\nDone. Outputs in", OUT_DIR, "\n")
