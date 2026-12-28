# Multi-core timing of sicr() and sicr_series() (Issue #18 items 1 and 2): wall-clock seconds per core
# count at n = 10 to 10,000, to find the speed-up and the n from which more cores pay.
#
#   Rscript benchmarks/multicore/times.R --out=<dir> [--rounds=3] [--cores=1,2,4,8,max]
#   --lib=<lib> uses an installed build instead of building the checkout (HEAD) into <out>/lib.
#   --scale=0.02 multiplies every n (smoke test only; names keep the nominal n).
#   --max-foreign=0.25 (cores) and --retries=2: the load gate in gate.R. A scenario during which other
#   processes used more is timed again, up to --retries times.
#   --min-seconds=1.5: a scenario shorter than this repeats until one timing lasts that long.
#
# Each round runs one fresh R process per core count, in rotated order. Round 1 also saves every result
# and checks that all core counts above 1 give identical sicr() results and that sicr_series() is
# identical for every core count. At the end the main process compares sicr() at n = 10,000 on one core
# with the largest core count: the difference of the totals in standard errors. Forked processes (Linux,
# macOS) are timed; their CPU time counts as our own for the gate. Output: <out>/result.json and a
# summary on stdout. Keep <out> outside a small /tmp.
args <- commandArgs(trailingOnly = TRUE)
arg <- function(name, default = "") {
   h <- grep(paste0("^--", name, "="), args, value = TRUE)
   if (length(h)) sub("^--[^=]+=", "", h[1]) else default
}
script <- normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)))
here <- dirname(script)
source(file.path(here, "gate.R"))
max_foreign <- as.numeric(arg("max-foreign", "0.25"))
retries <- as.integer(arg("retries", "2"))
scale <- as.numeric(arg("scale", "1"))

scenario_names <- c("sicr_full_n10", "sicr_noann_n10", "sicr_series_full_n10",
                    "sicr_full_n100", "sicr_noann_n100", "sicr_series_full_n100",
                    "sicr_full_n1000", "sicr_noann_n1000", "sicr_series_full_n1000",
                    "sicr_full_n10000", "sicr_noann_n10000")

# own CPU seconds including finished child processes (the forked workers)
own_cpu <- function(t) sum(t[c("user.self", "sys.self", "user.child", "sys.child")], na.rm = TRUE)
timed <- function(expr) {
   b0 <- gate_busy()
   p0 <- proc.time()
   t <- system.time(expr)
   busy <- gate_busy() - b0
   # a forked worker can end up to a second after it delivered its result, and only then its CPU time counts
   # as ours: without the wait it looked like one or two busy foreign cores
   if (gate_on && t[["elapsed"]] >= gate_min_seconds && (busy - own_cpu(t)) / t[["elapsed"]] > max_foreign) {
      Sys.sleep(2)
      t[] <- replace(proc.time() - p0, 3L, t[["elapsed"]])
   }
   foreign <- if (!gate_on || t[["elapsed"]] < gate_min_seconds) NA_real_ else
      max(0, (busy - own_cpu(t)) / t[["elapsed"]])
   list(time = t, foreign = foreign)
}

if ("--worker" %in% args) {
   .libPaths(c(normalizePath(arg("lib"), mustWork = TRUE), arg("deps"), .libPaths()))
   suppressPackageStartupMessages(library(sicr))
   source(file.path(here, "..", "setup.R"))
   cores <- as.integer(arg("cores"))
   N <- function(n) max(2L, as.integer(round(n * scale)))
   run <- function(scenario_args, n, series = FALSE) {
      f <- if (series) sicr_series else sicr
      extra <- if (series) list() else list(summary = FALSE)
      do.call(f, c(list(n = N(n), progress = FALSE, seed = 12345, cores = cores), extra, scenario_args))
   }
   runs <- list(
      sicr_full_n10 = function() run(full_args, 10),
      sicr_noann_n10 = function() run(noann_args, 10),
      sicr_series_full_n10 = function() run(full_args, 10, series = TRUE),
      sicr_full_n100 = function() run(full_args, 100),
      sicr_noann_n100 = function() run(noann_args, 100),
      sicr_series_full_n100 = function() run(full_args, 100, series = TRUE),
      sicr_full_n1000 = function() run(full_args, 1000),
      sicr_noann_n1000 = function() run(noann_args, 1000),
      sicr_series_full_n1000 = function() run(full_args, 1000, series = TRUE),
      sicr_full_n10000 = function() run(full_args, 10000),
      sicr_noann_n10000 = function() run(noann_args, 10000)
   )
   save_dir <- arg("save")
   min_seconds <- as.numeric(arg("min-seconds", "1.5"))
   invisible(runs$sicr_full_n10())  # warm-up, also starts the workers once
   for (nm in strsplit(arg("only"), ",")[[1]]) {
      f <- runs[[nm]]
      for (attempt in seq_len(retries + 1L)) {
         gc()
         g <- timed(res <- f())
         reps <- 1L
         if (g$time[["elapsed"]] < min_seconds) {
            reps <- min(1000L, as.integer(ceiling(min_seconds / max(g$time[["elapsed"]], 1e-3))))
            gc()
            g <- timed(for (i in seq_len(reps)) res <- f())
         }
         if (is.na(g$foreign) || g$foreign <= max_foreign) break
         message(sprintf("%s on %d cores: other processes used %.2f cores, timing again", nm, cores, g$foreign))
      }
      t <- g$time
      cat("\nTIME\t", nm, "\t", t[["elapsed"]] / reps, "\t", own_cpu(t) / reps, "\t", g$foreign, "\t",
          reps, "\t", attempt, "\n", sep = "")
      if (nzchar(save_dir)) saveRDS(list(res, .Random.seed), file.path(save_dir, paste0(nm, ".rds")))
      rm(res)
   }
   quit(status = 0)
}

out <- arg("out")
rounds <- as.integer(arg("rounds", "3"))
if (!nzchar(out)) stop("usage: Rscript benchmarks/multicore/times.R --out=<dir> [--rounds=3] [--cores=1,2,4,8,max]")
dir.create(out, recursive = TRUE, showWarnings = FALSE)
out <- normalizePath(out)
repo <- normalizePath(file.path(here, "..", ".."))
deps <- file.path(out, "deps")
dir.create(deps, showWarnings = FALSE)
.libPaths(c(deps, .libPaths()))

needed <- c("data.table", "dplyr", "tidyr", "openxlsx2", "ggplot2")
missing <- needed[!vapply(needed, requireNamespace, logical(1), quietly = TRUE)]
if (length(missing)) {
   cat("Installing missing packages into", deps, ":", missing, "\n")
   install.packages(missing, lib = deps, repos = "https://cloud.r-project.org")
}

commit <- tryCatch(system2("git", c("-C", repo, "rev-parse", "HEAD"), stdout = TRUE), error = function(e) NA)
lib <- arg("lib")
if (nzchar(lib)) {
   lib <- normalizePath(lib, mustWork = TRUE)
} else {
   src <- file.path(out, "src"); lib <- file.path(out, "lib")
   unlink(c(src, lib), recursive = TRUE); dir.create(src); dir.create(lib)
   tar <- file.path(out, "head.tar")
   if (system2("git", c("-C", repo, "archive", "-o", tar, "HEAD")) != 0) stop("git archive failed")
   utils::untar(tar, exdir = src); unlink(tar)
   status <- system2(file.path(R.home("bin"), "R"), c("CMD", "INSTALL", "--no-docs", "-l", lib, src),
                     env = paste0("R_LIBS=", paste(.libPaths(), collapse = .Platform$path.sep)),
                     stdout = file.path(out, "build.log"), stderr = file.path(out, "build.log"))
   if (status != 0) stop("build failed, see build.log")
}

machine_cores <- parallel::detectCores()
core_spec <- strsplit(arg("cores", "1,2,4,8,max"), ",")[[1]]
core_counts <- sort(unique(pmin(machine_cores,
                                ifelse(core_spec == "max", machine_cores, suppressWarnings(as.integer(core_spec))))))
if (anyNA(core_counts) || any(core_counts < 1)) stop("--cores: whole numbers >= 1 or max")
if (!1L %in% core_counts) core_counts <- c(1L, core_counts)
cat(sprintf("Machine: %d cores; timing cores %s; commit %s\n", machine_cores,
            paste(core_counts, collapse = ","), commit))
if (gate_on) {
   b0 <- gate_busy(); Sys.sleep(5)
   cat(sprintf("Idle check: other processes use %.2f cores (gate limit %.2f)\n", (gate_busy() - b0) / 5, max_foreign))
}

run_worker <- function(cores, only, save_dir, r) {
   idle <- gate_wait(max_foreign)
   res <- system2(file.path(R.home("bin"), "Rscript"),
                  c(script, "--worker", paste0("--lib=", lib), paste0("--deps=", deps),
                    paste0("--cores=", cores), paste0("--scale=", scale),
                    paste0("--only=", paste(only, collapse = ",")),
                    paste0("--min-seconds=", arg("min-seconds", "1.5")),
                    paste0("--max-foreign=", max_foreign), paste0("--retries=", retries),
                    if (nzchar(save_dir)) paste0("--save=", save_dir)),
                  stdout = TRUE)
   res <- grep("^TIME\t", res, value = TRUE)
   if (!length(res)) stop("worker produced no timings (cores ", cores, ", round ", r, ")")
   parts <- do.call(rbind, strsplit(res, "\t"))
   data.frame(round = r, cores = cores, scenario = parts[, 2], seconds = as.numeric(parts[, 3]),
              cpu = as.numeric(parts[, 4]), foreign = gate_num(parts[, 5]), reps = as.integer(parts[, 6]),
              attempt = as.integer(parts[, 7]), idle_before = idle)
}

rows <- list()
for (r in seq_len(rounds)) {
   order <- core_counts[(seq_along(core_counts) + r - 2L) %% length(core_counts) + 1L]
   for (cores in order) {
      save_dir <- if (r == 1) file.path(out, paste0("res-cores", cores)) else ""
      if (nzchar(save_dir)) dir.create(save_dir, showWarnings = FALSE)
      got <- run_worker(cores, scenario_names, save_dir, r)
      rows[[length(rows) + 1L]] <- got
      cat(sprintf("round %d, %d cores done (other processes max %.2f cores)\n", r, cores, gate_max(got$foreign)))
   }
}
d <- do.call(rbind, rows)
if (is.null(d)) stop("no timings")

# identity: sicr() equal across cores > 1, sicr_series() equal across all core counts
saved <- function(cores, nm) readRDS(file.path(out, paste0("res-cores", cores), paste0(nm, ".rds")))
identity <- vapply(scenario_names, function(nm) {
   compare <- if (grepl("series", nm)) core_counts else core_counts[core_counts > 1L]
   if (length(compare) < 2L) return(NA)
   reference <- saved(compare[1], nm)
   all(vapply(compare[-1], function(k) identical(saved(k, nm), reference), logical(1)))
}, logical(1))

# convergence: sicr() at n = 10,000 on one core against the largest core count, in standard errors of
# the difference; the standard error comes from 200 sicr_series() realisations of the gross sums
.libPaths(c(lib, .libPaths()))
suppressPackageStartupMessages(library(sicr))
source(file.path(here, "..", "setup.R"))
big_n <- max(2L, as.integer(round(10000 * scale)))
serial <- saved(1L, "sicr_full_n10000")[[1]]
parallel_result <- saved(max(core_counts), "sicr_full_n10000")[[1]]
gross_series <- do.call(sicr_series, c(list(n = 200, columns = "Gross_sum", drop_ibnr_claims = FALSE,
                                            progress = FALSE, cores = max(core_counts)), full_args))
se_difference <- stats::sd(apply(gross_series, 3, sum)) * sqrt(2 / big_n)
layers <- dimnames(serial)[[3]]
convergence <- data.frame(layer = layers,
                          serial = vapply(layers, function(l) sum(serial[, , l]), numeric(1)),
                          parallel = vapply(layers, function(l) sum(parallel_result[, , l]), numeric(1)))
convergence$rel_diff <- ifelse(convergence$serial == 0, 0, convergence$parallel / convergence$serial - 1)
gross_z <- (convergence$parallel[1] - convergence$serial[1]) / se_difference

# summary: median seconds per scenario and core count, speed-up against one core
med <- aggregate(seconds ~ scenario + cores, d, median)
cat("\nMedian wall-clock seconds (speed-up against 1 core):\n")
for (nm in scenario_names) {
   one <- med$seconds[med$scenario == nm & med$cores == 1L]
   cells <- vapply(core_counts, function(k) {
      s <- med$seconds[med$scenario == nm & med$cores == k]
      sprintf("%d: %.3f s (x%.2f)", k, s, one / s)
   }, "")
   cat(sprintf("  %-24s %s  identical=%s\n", nm, paste(cells, collapse = "  "), identity[[nm]]))
}
cat(sprintf("\nConvergence at n = %d, 1 vs %d cores: gross total differs by %.2f standard errors\n",
            big_n, max(core_counts), gross_z))
print(convergence, row.names = FALSE, digits = 6)

q <- function(x) paste0('"', gsub('"', '\\\\"', x), '"')
num <- function(x) ifelse(is.na(x), "null", format(x, digits = 6))
row_json <- apply(d, 1, function(x) {
   paste0("{", paste(q(names(x)), ifelse(names(x) == "scenario", q(trimws(x)), num(suppressWarnings(as.numeric(x)))),
                     sep = ":", collapse = ","), "}")
})
cpu_model <- if (file.exists("/proc/cpuinfo")) {
   sub(".*: ", "", grep("^model name", readLines("/proc/cpuinfo"), value = TRUE)[1])
} else NA
json <- paste0("{",
               q("commit"), ":", q(commit), ",",
               q("machine"), ":{", q("cores"), ":", machine_cores, ",", q("cpu"), ":", q(cpu_model), ",",
               q("r"), ":", q(R.version.string), "},",
               q("scale"), ":", scale, ",", q("rounds"), ":", rounds, ",",
               q("identity"), ":{", paste(q(names(identity)), ifelse(is.na(identity), "null", tolower(identity)),
                                          sep = ":", collapse = ","), "},",
               q("convergence"), ":{", q("n"), ":", big_n, ",", q("gross_z"), ":", num(gross_z), ",",
               q("layers"), ":[", paste0("{", q("layer"), ":", q(convergence$layer), ",", q("rel_diff"), ":",
                                         num(convergence$rel_diff), "}", collapse = ","), "]},",
               q("rows"), ":[", paste(row_json, collapse = ","), "]}")
writeLines(json, file.path(out, "result.json"))
cat("\nWritten:", file.path(out, "result.json"), "\n")
if (any(identity %in% FALSE)) {
   cat("NOT IDENTICAL:", names(identity)[identity %in% FALSE], "\n")
   quit(status = 1)
}
