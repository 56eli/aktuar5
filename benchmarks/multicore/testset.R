# Correctness test set for the core count in sicr() and sicr_series(), see README.md in this directory.
#   Rscript benchmarks/multicore/testset.R --lib=<lib> [--parts=portfolios,statistics,faults]
#      [--only=claims_full,...] [--jobs=<cores>] [--replications=200]
# One line per check on stdout, exit status 1 if any check fails.
args <- commandArgs(trailingOnly = TRUE)
arg <- function(name, default = "") {
   h <- grep(paste0("^--", name, "="), args, value = TRUE)
   if (length(h)) sub("^--[^=]+=", "", h[1]) else default
}
here <- dirname(normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))))
.libPaths(c(normalizePath(arg("lib"), mustWork = TRUE), .libPaths()))
suppressPackageStartupMessages(library(sicr))
data.table::setDTthreads(1)
# without this the small n here would run without workers
options(sicr.safeguards = FALSE)
jobs <- as.integer(arg("jobs", as.character(parallel::detectCores())))
parts <- strsplit(arg("parts", "portfolios,statistics,faults"), ",")[[1]]
if (length(setdiff(parts, c("portfolios", "statistics", "faults")))) stop("unknown --parts")

# portfolios and the pipeline are those of the comparison with sicr 1.1.1; run.R is a script, so take
# only its function build_pipeline()
source(file.path(here, "..", "differential", "portfolios.R"))
for (e in parse(file.path(here, "..", "differential", "run.R"))) {
   if (is.call(e) && identical(e[[1]], as.name("<-")) && identical(e[[2]], as.name("build_pipeline"))) eval(e)
}
stopifnot(exists("build_pipeline"))

simulation_args <- function(name) {
   inputs <- portfolio_specs[[name]](1L)
   pipeline <- build_pipeline(inputs)
   c(list(large_claims_list = pipeline$large_claims_list, pools = pipeline$pools, history = pipeline$history),
     inputs[intersect(names(inputs), c("first_orig_year", "last_orig_year", "indices", "exposure",
                                       "years_for_ibnr_pools", "active_annuities", "age_shift", "mortality",
                                       "reinsurance"))])
}

# everything a call leaves behind: value or error, warnings in order, generator state and kind
observe <- function(f, sim, ..., type = "FORK") {
   old <- options(sicr.parallel_type = type)
   on.exit(options(old))
   set.seed(99)
   warnings <- character()
   value <- tryCatch(
      withCallingHandlers(do.call(f, c(list(..., progress = FALSE), sim)),
                          warning = function(w) {
                             warnings <<- c(warnings, conditionMessage(w))
                             invokeRestart("muffleWarning")
                          }),
      error = function(e) structure(conditionMessage(e), class = "observed_error"))
   list(value = value, warnings = warnings, seed = get(".Random.seed", globalenv()), kind = RNGkind())
}
check <- function(what, ok, detail = "") {
   data.frame(check = what, ok = isTRUE(ok), detail = detail)
}
differs <- function(a, b) {
   parts <- names(a)[!mapply(identical, a, b)]
   if (length(parts)) paste(c("differs in", parts, unique(b$warnings)), collapse = " ") else ""
}


##### every portfolio: the result does not depend on the core count or on FORK / PSOCK #####
detail_columns <- c("Claim_payments", "Reserve_class", "Dev_year", "Future_annuities_index1",
                    "Random_sampling_index")
check_portfolio <- function(name) {
   sim <- simulation_args(name)
   out <- list()
   same <- function(what, reference, other) {
      ok <- !inherits(reference$value, "observed_error") && identical(reference, other)
      detail <- if (inherits(reference$value, "observed_error")) unclass(reference$value) else
         differs(reference, other)
      out[[length(out) + 1L]] <<- check(paste(name, what), ok, detail)
   }

   # series: identical to one core. 8 cores are more than n
   for (columns in list(c("Gross_sum", "Reinsurance_xl"), detail_columns)) {
      series <- function(cores, ...) {
         observe(sicr_series, sim, n = 7, seed = 3, columns = columns,
                 drop_ibnr_claims = length(columns) > 2L, cores = cores, ...)
      }
      one <- series(1)
      label <- if (length(columns) > 2L) "series detailed" else "series"
      for (cores in c(2, 4, 8)) same(sprintf("%s cores %d = 1", label, cores), one, series(cores))
   }
   same("series detailed PSOCK 3 = 1", one, series(3, type = "PSOCK"))

   # several detailed results of the full data in parallel processes used up 16 GB, so only the small
   # portfolios and claims_full use detailed_export
   detailed <- name == "claims_full" || portfolio_specs[[name]](1L)$detailed_export
   # sicr(): identical for every core count, including one core
   single <- function(n, cores, ...) {
      observe(sicr, sim, n = n, seed = 3, summary = FALSE, detailed_export = detailed, cores = cores, ...)
   }
   for (n in c(1, 5, 50)) {
      one <- single(n, 1)
      for (cores in c(2, 3, 4, 8)) same(sprintf("sicr n %d cores %d = 1", n, cores), one, single(n, cores))
   }
   one <- single(50, 1)
   multi <- single(50, 3)
   same("sicr n 50 PSOCK 3 = 1", one, single(50, 3, type = "PSOCK"))

   # layers, claims and years are labelled as with one core
   out[[length(out) + 1L]] <- check(paste(name, "sicr attributes as with 1 core"),
                                    identical(attributes(one$value), attributes(multi$value)) &&
                                       identical(one$warnings, multi$warnings))
   do.call(rbind, out)
}


##### the per-realisation seeds: right mean, right variance #####
# The same portfolio with many seeds. With independent per-realisation seeds the mean of n realisations
# has the same expectation and the same variance as on one core. Shared random numbers inflate the
# variance, a wrong weighting shifts the mean.
check_statistics <- function(replications) {
   sim <- simulation_args("claims_handful")
   n <- 320
   layers <- c("Gross_sum", "Reinsurance_xl")
   totals <- function(cores, offset) {
      runs <- parallel::mclapply(seq_len(replications), function(i) {
         # seed ranges of the realisations must not overlap between replications
         res <- do.call(sicr, c(list(n = n, seed = offset + i * n, cores = cores, progress = FALSE,
                                     summary = FALSE), sim))
         vapply(layers, function(l) sum(res[, , l]), numeric(1))
      }, mc.cores = jobs, mc.preschedule = FALSE)
      do.call(rbind, runs)
   }
   # different seeds, so both samples are independent
   one <- totals(1, 0)
   two <- totals(2, 1e6)
   out <- list()
   for (l in layers) {
      z <- (mean(two[, l]) - mean(one[, l])) / sqrt((var(two[, l]) + var(one[, l])) / replications)
      f <- var(two[, l]) / var(one[, l])
      p <- 2 * min(pf(f, replications - 1, replications - 1), 1 - pf(f, replications - 1, replications - 1))
      out <- c(out, list(
         check(paste("mean", l), abs(z) < 3.5, sprintf("z = %.2f, relative %.2g", z,
                                                       mean(two[, l]) / mean(one[, l]) - 1)),
         check(paste("variance", l), p > 5e-4, sprintf("ratio %.2f, p = %.2g", f, p))))
   }

   # the blocks cover every realisation once and the per-realisation seeds differ
   sizes <- lapply(c(1, 5, 31, 32, 33, 50, 1000), function(n) {
      sicr:::.block_sizes(n, sicr:::.parallel_block_count(n))
   })
   out <- c(out, list(check("block sizes add up to n", identical(vapply(sizes, sum, 1L),
                                                                c(1L, 5L, 31L, 32L, 33L, 50L, 1000L)) &&
                                                       all(unlist(sizes) > 0))))
   first <- vapply(1:32, function(r) {set.seed(r); runif(1000)}, numeric(1000))
   out <- c(out, list(check("no random number shared between realisations", !anyDuplicated(c(first)))))
   RNGkind("Mersenne-Twister")
   do.call(rbind, out)
}


##### failing workers, other generators, caller state #####
check_faults <- function() {
   out <- list()
   add <- function(...) out[[length(out) + 1L]] <<- check(...)
   message_of <- function(expr) tryCatch({expr; "no error"}, error = conditionMessage)
   lapply_cores <- sicr:::.parallel_lapply
   for (type in c("FORK", "PSOCK")) {
      options(sicr.parallel_type = type)
      m <- message_of(lapply_cores(1:4, function(x) if (x == 3) stop("boom") else x, cores = 2))
      add(paste(type, "error in a worker stops"), grepl("boom", m), m)
      m <- suppressMessages(suppressWarnings(
         lapply_cores(1:4, function(x, main) {
            if (x == 3 && Sys.getpid() != main) tools::pskill(Sys.getpid(), 9)
            x
         }, cores = 2, main = Sys.getpid())))
      add(paste(type, "killed worker is replaced"), identical(m, as.list(1:4)))
      w <- character()
      withCallingHandlers(lapply_cores(1:6, function(x) warning("w", x), cores = 3),
                          warning = function(x) {
                             w <<- c(w, conditionMessage(x)); invokeRestart("muffleWarning")
                          })
      add(paste(type, "warnings in order"), identical(w, paste0("w", 1:6)), paste(w, collapse = " "))
      Sys.sleep(1)
      left <- suppressWarnings(system2("ps", c("-o", "stat=,comm=", "--ppid", Sys.getpid()), stdout = TRUE))
      left <- grep("^[^Z].*\\b(R|Rscript)$", left, value = TRUE)
      add(paste(type, "no worker left running"), length(left) == 0L, paste(left, collapse = "; "))
   }
   options(sicr.parallel_type = NULL)

   sim <- simulation_args("claims_handful")
   for (kind in list(c("Wichmann-Hill", "Inversion", "Rejection"),
                     c("L'Ecuyer-CMRG", "Inversion", "Rejection"),
                     c("Mersenne-Twister", "Box-Muller", "Rounding"))) {
      suppressWarnings(RNGkind(kind[1], kind[2], kind[3]))
      one <- observe(sicr_series, sim, n = 5, cores = 1)
      for (type in c("FORK", "PSOCK")) {
         other <- observe(sicr_series, sim, n = 5, cores = 2, type = type)
         add(paste("series with", kind[1], kind[3], type), identical(one, other), differs(one, other))
      }
      fork <- observe(sicr, sim, n = 40, cores = 2, summary = FALSE)
      psock <- observe(sicr, sim, n = 40, cores = 2, summary = FALSE, type = "PSOCK")
      add(paste("sicr with", kind[1], kind[3], "FORK = PSOCK"), identical(fork, psock), differs(fork, psock))
      add(paste("sicr restores", kind[1], kind[3]), identical(RNGkind(), kind), paste(RNGkind(), collapse = " "))
   }
   suppressWarnings(RNGkind("Mersenne-Twister", "Inversion", "Rejection"))

   # ports in use: the next one is tried; if none is free, the same result without workers
   ports <- 11000L + (Sys.getpid() + 331L * 1:3) %% 1000L
   fork <- observe(sicr, sim, n = 40, cores = 2, summary = FALSE)
   sockets <- list(serverSocket(ports[1]))
   text <- character()
   listen <- function(expr) withCallingHandlers(expr, message = function(m) {
      text <<- c(text, conditionMessage(m)); invokeRestart("muffleMessage")
   })
   one_busy <- listen(observe(sicr, sim, n = 40, cores = 2, summary = FALSE, type = "PSOCK"))
   add("PSOCK one port in use", identical(fork, one_busy) && length(text) == 0L, paste(text, collapse = "; "))
   sockets <- c(sockets, lapply(ports[2:3], serverSocket))
   all_busy <- listen(observe(sicr, sim, n = 40, cores = 2, summary = FALSE, type = "PSOCK"))
   lapply(sockets, close)
   add("PSOCK no port free: same result with a message",
       identical(fork, all_busy) && any(grepl("no worker processes could be started", text)),
       trimws(paste(text, collapse = "; ")))

   # sicr() inside a worker of the caller
   direct <- observe(sicr, sim, n = 40, cores = 2, summary = FALSE)
   nested <- parallel::mclapply(1:2, function(i) observe(sicr, sim, n = 40, cores = 2, summary = FALSE),
                                mc.cores = 2)
   add("sicr called inside mclapply", identical(nested, list(direct, direct)))
   text <- capture.output(summarised <- do.call(sicr, c(list(n = 40, cores = 2, progress = FALSE), sim)))
   plain <- do.call(sicr, c(list(n = 40, cores = 2, progress = FALSE, summary = FALSE), sim))
   add("summary = TRUE gives the same result", length(text) > 0L && identical(summarised, plain))
   do.call(rbind, out)
}


##### run #####
start <- Sys.time()
results <- list()
if ("portfolios" %in% parts) {
   # build_pipeline() cannot process the invalid inputs of the differential test
   valid <- grep("^invalid_", names(portfolio_specs), value = TRUE, invert = TRUE)
   selected <- if (nzchar(arg("only"))) strsplit(arg("only"), ",")[[1]] else valid
   if (length(setdiff(selected, valid))) stop("unknown portfolio in --only")
   got <- parallel::mclapply(selected, function(name) {
      tryCatch(check_portfolio(name), error = function(e) check(paste(name, "runs"), FALSE, conditionMessage(e)))
   }, mc.cores = max(1L, jobs %/% 2L), mc.preschedule = FALSE)  # each one starts up to 8 processes
   lost <- !vapply(got, is.data.frame, NA)
   got[lost] <- lapply(selected[lost], function(name) check(paste(name, "runs"), FALSE, "process lost"))
   results <- c(results, got)
}
if ("statistics" %in% parts) results <- c(results, list(check_statistics(as.integer(arg("replications", "200")))))
if ("faults" %in% parts) results <- c(results, list(check_faults()))
results <- do.call(rbind, results)
cat(sprintf("%-6s %-62s %s\n", ifelse(results$ok, "ok", "FAILED"), results$check, results$detail), sep = "")
cat(sprintf("SUMMARY %d checks, %d failed, %.0f s, %s, %d cores\n", nrow(results), sum(!results$ok),
            as.numeric(Sys.time() - start, units = "secs"), R.version.string, parallel::detectCores()))
quit(status = if (all(results$ok)) 0 else 1)
