# Ergebnisse aller Portfolios mit einer Bibliothek speichern.
# Rscript benchmarks/differential/run.R --lib=<lib> --out=<datei.rds>
#   [--only=a,b] [--n=10] [--seeds=1,2] [--inputs=<ref.rds>]
args <- commandArgs(trailingOnly = TRUE)
arg <- function(name) {
   hit <- grep(paste0("^--", name, "="), args, value = TRUE)
   if (length(hit)) sub("^--[^=]+=", "", hit[1]) else ""
}
script_path <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
here <- dirname(normalizePath(script_path, mustWork = TRUE))

lib <- arg("lib")
out_file <- arg("out")
if (!nzchar(lib) || !nzchar(out_file)) {
   stop("Usage: run.R --lib=<lib> --out=<file.rds> [--only=a,b] [--n=10] [--seeds=1,2] [--inputs=<ref.rds>]")
}
.libPaths(c(normalizePath(lib, mustWork = TRUE), .libPaths()))
suppressPackageStartupMessages(library(sicr))
source(file.path(here, "portfolios.R"))

n_arg <- arg("n")
n <- if (nzchar(n_arg)) as.integer(n_arg) else 10L
seeds_arg <- arg("seeds")
seeds <- if (nzchar(seeds_arg)) {
   as.integer(strsplit(seeds_arg, ",", fixed = TRUE)[[1]])
} else {
   c(1L, 2L)
}
if (anyNA(seeds)) stop("--seeds must be comma-separated integers")

names_arg <- arg("only")
selected <- names(portfolio_specs)
if (nzchar(names_arg)) {
   selected <- strsplit(names_arg, ",", fixed = TRUE)[[1]]
   missing_names <- setdiff(selected, names(portfolio_specs))
   if (length(missing_names)) {
      stop("Unknown portfolio(s): ", paste(missing_names, collapse = ", "))
   }
}

inputs_file <- arg("inputs")
# Grosse ref.rds nicht komplett neben den neuen Ergebnissen halten: Eintraege
# einzeln in tempdir() auslagern, damit die Speichergrenze nicht greift.
split_rds_entries <- function(path) {
   obj <- readRDS(path)
   if (is.null(obj$results)) stop("--inputs file has no results list")
   dir <- tempfile("differential-ref-entries-")
   dir.create(dir)
   files <- list()
   counter <- 0L
   for (nm in names(obj$results)) {
      files[[nm]] <- list()
      for (key in names(obj$results[[nm]])) {
         counter <- counter + 1L
         filename <- file.path(dir, sprintf("%06d.rds", counter))
         saveRDS(obj$results[[nm]][[key]], filename, compress = TRUE)
         files[[nm]][[key]] <- filename
      }
   }
   list(dir = dir, files = files)
}
ref_split <- if (nzchar(inputs_file)) split_rds_entries(inputs_file) else NULL
if (!is.null(ref_split)) invisible(gc())

# Die *_ok-Funktionen melden ihren Grund auf stdout; fuer die Ergebnisdatei
# wird er eingesammelt, statt nur "Dataframe ... is not valid." zu speichern.
validate_inputs <- function(inputs) {
   messages <- character()
   check <- function(fun, ...) {
      result <- NULL
      printed <- capture.output(result <- fun(...))
      if (!isTRUE(result)) {
         reason <- paste(printed[nzchar(trimws(printed))], collapse = " ")
         if (!nzchar(reason)) reason <- "check returned FALSE"
         messages <<- c(messages, reason)
      }
   }
   check(claims_data_ok, inputs$claims_data, inputs$last_orig_year)
   check(pool_of_annuities_ok, inputs$pool_of_annuities)
   check(active_annuities_ok, inputs$active_annuities, inputs$last_orig_year)
   check(exposure_ok, inputs$exposure, inputs$first_orig_year,
         inputs$last_orig_year)
   check(indices_ok, inputs$indices, inputs$first_orig_year,
         inputs$last_orig_year)
   check(reinsurance_ok, inputs$reinsurance, inputs$indices,
         inputs$first_orig_year, inputs$last_orig_year)
   check(mortality_ok, inputs$mortality)
   check(age_shift_ok, inputs$age_shift)
   if (length(messages)) paste(messages, collapse = " | ") else NULL
}

build_pipeline <- function(inputs) {
   prepared <- prepare_data(
      claims_data = inputs$claims_data,
      indices = inputs$indices,
      threshold = inputs$threshold,
      first_orig_year = inputs$first_orig_year,
      last_orig_year = inputs$last_orig_year,
      expected_year_of_growing_large = inputs$expected_year_of_growing_large,
      reserve_classes = inputs$reserve_classes,
      pool_of_annuities = inputs$pool_of_annuities)
   pools <- generate_pools(
      extended_claims_data = prepared,
      reserve_classes = inputs$reserve_classes,
      years_for_pools = inputs$years_for_pools,
      start_of_tail = inputs$start_of_tail,
      end_of_tail = inputs$end_of_tail,
      lower_outlier_limit = -Inf,
      upper_outlier_limit = Inf,
      pool_of_annuities = inputs$pool_of_annuities)
   large_claims_list <- generate_claims_list(
      extended_claims_data = prepared,
      first_orig_year = inputs$first_orig_year,
      last_orig_year = inputs$last_orig_year)
   history <- generate_history_per_claim(
      data = prepared, column = "Cl_payment_cal",
      first_orig_year = inputs$first_orig_year,
      last_orig_year = inputs$last_orig_year)
   list(prepared = prepared, pools = pools,
        large_claims_list = large_claims_list, history = history)
}

call_sicr <- function(inputs, pipeline, n, seed) {
   do.call(sicr, list(
      n = n,
      large_claims_list = pipeline$large_claims_list,
      first_orig_year = inputs$first_orig_year,
      last_orig_year = inputs$last_orig_year,
      pools = pipeline$pools,
      indices = inputs$indices,
      history = pipeline$history,
      exposure = inputs$exposure,
      years_for_ibnr_pools = inputs$years_for_ibnr_pools,
      active_annuities = inputs$active_annuities,
      age_shift = inputs$age_shift,
      mortality = inputs$mortality,
      reinsurance = inputs$reinsurance,
      seed = seed,
      progress = FALSE,
      summary = FALSE,
      detailed_export = isTRUE(inputs$detailed_export)))
}

make_entry <- function(inputs, n, pipeline = NULL, result = NULL,
                       status = "ok", error = NULL, seed_value = NULL) {
   list(
      status = status,
      error = error,
      pipeline = pipeline,
      result = result,
      seed = seed_value,
      n = n,
      detailed_export = isTRUE(inputs$detailed_export)
   )
}

run_one <- function(inputs, pipeline, n, seed) {
   # space the seeds by n, so the per-realisation seed ranges of two seeds do not overlap
   result <- tryCatch(call_sicr(inputs, pipeline, n, seed * n),
                      error = function(e) e)
   if (inherits(result, "error")) {
      return(make_entry(inputs, n, pipeline = NULL, result = NULL,
                        status = "error", error = conditionMessage(result),
                        seed_value = get0(".Random.seed", globalenv(),
                                          ifnotfound = NULL)))
   }
   seed_after <- get(".Random.seed", envir = globalenv())
   make_entry(inputs, n, pipeline = pipeline, result = result,
              seed_value = seed_after)
}

run_own <- function(nm, seed) {
   set.seed(seed)
   spec <- portfolio_specs[[nm]]
   inputs <- if (is.function(spec)) spec(seed) else spec
   inputs$n <- n
   inputs$seed <- seed
   invalid <- validate_inputs(inputs)
   if (!is.null(invalid)) {
      return(make_entry(inputs, n, status = "invalid", error = invalid))
   }
   pipeline <- tryCatch(build_pipeline(inputs), error = function(e) e)
   if (inherits(pipeline, "error")) {
      return(make_entry(inputs, n, status = "error",
                        error = conditionMessage(pipeline)))
   }
   run_one(inputs, pipeline, n, seed)
}

run_on_reference <- function(nm, seed, ref_entry) {
   set.seed(seed)
   spec <- portfolio_specs[[nm]]
   inputs <- if (is.function(spec)) spec(seed) else spec
   inputs$n <- n
   inputs$seed <- seed
   if (is.null(ref_entry)) {
      return(make_entry(inputs, n, status = "error",
                        error = "Portfolio/seed missing in reference inputs"))
   }
   if (!identical(ref_entry$status, "ok")) {
      return(make_entry(inputs, n, status = ref_entry$status,
                        error = ref_entry$error, seed_value = ref_entry$seed))
   }
   pipeline <- ref_entry$pipeline
   if (is.null(pipeline)) {
      return(make_entry(inputs, n, status = "error",
                        error = "Reference entry has no pipeline"))
   }
   run_one(inputs, pipeline, n, seed)
}

started <- Sys.time()
results <- list()
for (nm in selected) {
   results[[nm]] <- list()
   for (seed in seeds) {
      key <- paste0("seed_", seed)
      if (is.null(ref_split)) {
         entry <- run_own(nm, seed)
      } else {
         ref_file <- ref_split$files[[nm]][[key]]
         ref_entry <- if (!is.null(ref_file)) readRDS(ref_file) else NULL
         entry <- run_on_reference(nm, seed, ref_entry)
      }
      results[[nm]][[key]] <- entry
      cat(sprintf("%-34s %-7s %s%s\n", nm, key, entry$status,
                  if (identical(entry$status, "ok")) "" else
                     paste0(": ", entry$error)))
   }
}
runtime <- as.numeric(difftime(Sys.time(), started, units = "secs"))
meta <- list(
   lib = normalizePath(lib, mustWork = TRUE),
   package_version = as.character(utils::packageVersion("sicr")),
   n = n,
   seeds = seeds,
   inputs = if (nzchar(inputs_file)) normalizePath(inputs_file, mustWork = TRUE) else NULL,
   runtime_sec = runtime
)
saveRDS(list(meta = meta, results = results), out_file)
if (!is.null(ref_split)) unlink(ref_split$dir, recursive = TRUE)
cat(sprintf("gespeichert: %s (%.1f s, %s)\n", out_file, runtime,
            meta$package_version))
