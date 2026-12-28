# Paired A/B timing of two commits at the n users run (Issue #18, #26: 100 to
# 10,000), for a quiet machine other than br1.
#
#   Rscript benchmarks/issue-18/ryzen.R --base=<commit> --cand=<commit> --out=<dir> [--rounds=5]
#   --scale=0.02 multiplies every n (smoke test only; names keep the nominal n).
#   --progress runs with progress = TRUE (the default users get) instead of FALSE.
#   --max-foreign=0.25 (cores) and --retries=3: the load gate in gate.R. Each worker
#   starts once other processes use less than that, and a scenario during which they
#   used more is run again in a fresh process, up to --retries times.
#   --only=<name>[,<name>] runs only these scenarios (a targeted re-run).
#   --min-seconds=1.5: a scenario shorter than this repeats in its process until one timing
#   lasts that long, because the gate gives NA below 1 s. The first worker (base, round 1)
#   picks the repetitions per scenario and every later worker uses the same; seconds, cpu
#   and gc are reported per call.
#
# Run from a clone of 56eli/aktuar3. Both commits are built from git into
# <out>/lib-base and <out>/lib-cand; missing CRAN dependencies go into
# <out>/deps, so the system library is not changed. Each round runs one fresh
# R process per build, alternating which goes first. Round 1 also saves every
# result and checks base and cand are identical. n = 10,000 runs in round 1
# only. Output: <out>/result.json (raw rows, identity, machine) and a summary
# on stdout.
args <- commandArgs(trailingOnly = TRUE)
arg <- function(name, default = "") {
   h <- grep(paste0("^--", name, "="), args, value = TRUE)
   if (length(h)) sub("^--[^=]+=", "", h[1]) else default
}
script <- normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)))
here <- dirname(script)
source(file.path(here, "gate.R"))
max_foreign <- as.numeric(arg("max-foreign", "0.25"))
retries <- as.integer(arg("retries", "3"))

scenario_names <- c("sicr_full_n1", "sicr_full_n10", "sicr_series_full_n10",
                    "sicr_full_n100", "sicr_noann_n100", "sicr_full_n100_detailed",
                    "sicr_full_n1000", "sicr_noann_n1000",
                    "sicr_series_full_n100", "sicr_series_full_n100_detail",
                    "sicr_series_full_n1000",
                    "sicr_full_n10000")
big <- "sicr_full_n10000"

if ("--worker" %in% args) {
   .libPaths(c(normalizePath(arg("lib"), mustWork = TRUE), arg("deps"), .libPaths()))
   suppressPackageStartupMessages(library(sicr))
   options(bench.progress = "--progress" %in% args)
   source(file.path(here, "setup.R"))
   scale <- as.numeric(arg("scale", "1"))
   N <- function(n) max(1L, as.integer(round(n * scale)))
   runs <- list(
      sicr_full_n1 = function() call_sicr(full_args, N(1), 12345),
      sicr_full_n10 = function() call_sicr(full_args, N(10), 12345),
      sicr_series_full_n10 = function() call_series(full_args, N(10), 12345),
      sicr_full_n100 = function() call_sicr(full_args, N(100), 12345),
      sicr_noann_n100 = function() call_sicr(noann_args, N(100), 12345),
      sicr_full_n100_detailed = function() call_sicr(full_args, N(100), 12345, detailed = TRUE),
      sicr_full_n1000 = function() call_sicr(full_args, N(1000), 12345),
      sicr_noann_n1000 = function() call_sicr(noann_args, N(1000), 12345),
      sicr_series_full_n100 = function() call_series(full_args, N(100), 12345),
      sicr_series_full_n100_detail = function() call_series(full_args, N(100), 12345, columns = detail_columns),
      sicr_series_full_n1000 = function() call_series(full_args, N(1000), 12345),
      sicr_full_n10000 = function() call_sicr(full_args, N(10000), 12345)
   )
   names_run <- strsplit(arg("only"), ",")[[1]]
   save_dir <- arg("save")
   min_seconds <- as.numeric(arg("min-seconds", "1.5"))
   # --reps=<name>:<k>,... fixes the repetitions; a scenario without one calibrates: its first
   # call is timed, and counts as the measurement when it lasts min_seconds.
   given <- strsplit(strsplit(arg("reps"), ",")[[1]], ":")
   given <- setNames(as.integer(vapply(given, `[`, "", 2)), vapply(given, `[`, "", 1))
   invisible(runs$sicr_full_n100())  # warm-up
   for (nm in names_run) {
      f <- runs[[nm]]
      reps <- if (nm %in% names(given)) given[[nm]] else NA_integer_
      gc()
      g0 <- gc.time()[1]
      g <- gate_time(res <- f())
      if (is.na(reps)) {
         reps <- if (g$time[["elapsed"]] >= min_seconds) 1L else
            min(1000L, as.integer(ceiling(min_seconds / max(g$time[["elapsed"]], 1e-3))))
      }
      if (reps > 1L) {
         gc()
         g0 <- gc.time()[1]
         g <- gate_time(for (i in seq_len(reps)) res <- f())
      }
      t <- g$time
      # leading newline: a progress line ends without one
      cat("\nTIME\t", nm, "\t", t[["elapsed"]] / reps, "\t", (t[["user.self"]] + t[["sys.self"]]) / reps, "\t",
          (gc.time()[1] - g0) / reps, "\t", g$foreign, "\t", reps, "\n", sep = "")
      if (nzchar(save_dir)) saveRDS(list(res, .Random.seed), file.path(save_dir, paste0(nm, ".rds")))
      rm(res)
   }
   quit(status = 0)
}

base_ref <- arg("base"); cand_ref <- arg("cand"); out <- arg("out")
rounds <- as.integer(arg("rounds", "5"))
if (!nzchar(base_ref) || !nzchar(cand_ref) || !nzchar(out)) {
   stop("usage: Rscript benchmarks/issue-18/ryzen.R --base=<commit> --cand=<commit> --out=<dir> [--rounds=5]")
}
if (nzchar(arg("only"))) {
   unknown <- setdiff(strsplit(arg("only"), ",")[[1]], scenario_names)
   if (length(unknown)) stop("unknown scenario: ", paste(unknown, collapse = ", "))
   scenario_names <- intersect(scenario_names, strsplit(arg("only"), ",")[[1]])
}
dir.create(out, recursive = TRUE, showWarnings = FALSE)
out <- normalizePath(out)
repo <- normalizePath(file.path(here, "..", ".."))
deps <- file.path(out, "deps")
dir.create(deps, showWarnings = FALSE)
.libPaths(c(deps, .libPaths()))

# Dependencies: Imports of the package plus what setup.R needs.
needed <- c("data.table", "dplyr", "tidyr", "openxlsx2", "ggplot2")
missing <- needed[!vapply(needed, requireNamespace, logical(1), quietly = TRUE)]
if (length(missing)) {
   cat("Installing missing packages into", deps, ":", missing, "\n")
   install.packages(missing, lib = deps, repos = "https://cloud.r-project.org")
}

sha <- function(ref) system2("git", c("-C", repo, "rev-parse", ref), stdout = TRUE)
build <- function(ref, label) {
   src <- file.path(out, paste0("src-", label)); lib <- file.path(out, paste0("lib-", label))
   unlink(c(src, lib), recursive = TRUE); dir.create(src); dir.create(lib)
   tar <- file.path(out, paste0(label, ".tar"))
   if (system2("git", c("-C", repo, "archive", "-o", tar, ref)) != 0) stop("git archive failed: ", ref)
   utils::untar(tar, exdir = src); unlink(tar)
   status <- system2(file.path(R.home("bin"), "R"),
                     c("CMD", "INSTALL", "--no-docs", "-l", lib, src),
                     env = paste0("R_LIBS=", paste(.libPaths(), collapse = .Platform$path.sep)),
                     stdout = file.path(out, paste0("build-", label, ".log")),
                     stderr = file.path(out, paste0("build-", label, ".log")))
   if (status != 0) stop("build failed for ", ref, ", see build-", label, ".log")
   lib
}
libs <- c(base = build(base_ref, "base"), cand = build(cand_ref, "cand"))
if (gate_on) {
   b0 <- gate_busy(); Sys.sleep(5)
   cat(sprintf("Idle check: other processes use %.2f cores (gate limit %.2f)\n", (gate_busy() - b0) / 5, max_foreign))
}

loadavg <- function() {
   if (file.exists("/proc/loadavg")) as.numeric(strsplit(readLines("/proc/loadavg"), " ")[[1]][1]) else NA
}
# Repetitions per scenario, fixed by the first worker; NA until then.
reps <- setNames(rep(NA_integer_, length(scenario_names)), scenario_names)
# One worker process for `label` on scenarios `only`; returns its TIME rows.
run_worker <- function(label, only, save_dir, r, attempt) {
   known <- only[!is.na(reps[only])]
   idle <- gate_wait(max_foreign)
   load_before <- loadavg()
   res <- system2(file.path(R.home("bin"), "Rscript"),
                  c(script, "--worker", paste0("--lib=", libs[[label]]), paste0("--deps=", deps), paste0("--scale=", arg("scale", "1")), if ("--progress" %in% args) "--progress",
                    paste0("--only=", paste(only, collapse = ",")),
                    paste0("--min-seconds=", arg("min-seconds", "1.5")),
                    if (length(known)) paste0("--reps=", paste0(known, ":", reps[known], collapse = ",")),
                    if (nzchar(save_dir)) paste0("--save=", save_dir)),
                  stdout = TRUE)
   res <- grep("^TIME\t", res, value = TRUE)
   if (!length(res)) stop("worker produced no timings (", label, ", round ", r, ")")
   parts <- do.call(rbind, strsplit(res, "\t"))
   data.frame(round = r, label = label, scenario = parts[, 2],
              seconds = as.numeric(parts[, 3]), cpu = as.numeric(parts[, 4]),
              gc = as.numeric(parts[, 5]), foreign = gate_num(parts[, 6]),
              idle_before = idle, load_before = load_before, attempt = attempt,
              reps = as.integer(parts[, 7]))
}
rows <- list()
for (r in seq_len(rounds)) {
   order <- if (r %% 2 == 1) c("base", "cand") else c("cand", "base")
   only <- if (r == 1) scenario_names else setdiff(scenario_names, big)
   if (!length(only)) next
   for (label in order) {
      save_dir <- if (r == 1) file.path(out, paste0("res-", label)) else ""
      if (nzchar(save_dir)) dir.create(save_dir, showWarnings = FALSE)
      got <- run_worker(label, only, save_dir, r, 1L)
      fresh <- is.na(reps[got$scenario])
      reps[got$scenario[fresh]] <- got$reps[fresh]
      # disturbed scenarios run again in a fresh process; the last attempt counts
      for (attempt in seq_len(retries) + 1L) {
         bad <- got$scenario[!is.na(got$foreign) & got$foreign > max_foreign]
         if (!length(bad)) break
         cat(sprintf("round %d %s: re-running %s (other processes used > %.2f cores)\n",
                     r, label, paste(bad, collapse = ","), max_foreign))
         got <- rbind(got[!got$scenario %in% bad, ], run_worker(label, bad, save_dir, r, attempt))
      }
      rows[[length(rows) + 1L]] <- got
      cat(sprintf("round %d %s done (load %.2f, other processes max %.2f cores)\n",
                  r, label, got$load_before[1], gate_max(got$foreign)))
   }
}
d <- do.call(rbind, rows)

identity <- vapply(scenario_names, function(nm) {
   identical(readRDS(file.path(out, "res-base", paste0(nm, ".rds"))),
             readRDS(file.path(out, "res-cand", paste0(nm, ".rds"))))
}, logical(1))

q <- function(x) paste0('"', gsub('"', '\\\\"', x), '"')
num <- function(x) ifelse(is.na(x), "null", format(x, digits = 6))
cpu_model <- if (file.exists("/proc/cpuinfo")) {
   sub(".*: ", "", grep("^model name", readLines("/proc/cpuinfo"), value = TRUE)[1])
} else NA
json <- paste0(
   "{\n",
   ' "base": ', q(sha(base_ref)), ', "cand": ', q(sha(cand_ref)), ",\n",
   ' "scale": ', arg("scale", "1"), ', "r": ', q(R.version.string), ', "cpu": ', q(cpu_model),
   ', "cores": ', parallel::detectCores(), ', "installed_deps": [', if (length(missing)) paste(q(missing), collapse = ", ") else "", "],\n",
   ' "identical": {', paste0(q(names(identity)), ": ", tolower(identity), collapse = ", "), "},\n",
   ' "rows": [\n',
   paste0("  {", "\"round\": ", d$round, ", \"label\": ", q(d$label), ", \"scenario\": ", q(d$scenario),
          ", \"seconds\": ", num(d$seconds), ", \"cpu\": ", num(d$cpu), ", \"gc\": ", num(d$gc),
          ", \"load_before\": ", num(d$load_before), ", \"foreign\": ", num(d$foreign),
          ", \"idle_before\": ", num(d$idle_before), ", \"attempt\": ", d$attempt, ", \"reps\": ", d$reps, "}", collapse = ",\n"),
   "\n ]\n}\n")
writeLines(json, file.path(out, "result.json"))

cat("\nIDENTICAL:", paste0(names(identity), "=", identity, collapse = " "), "\n")
cat("SUMMARY (median CPU seconds per call; gain = 1 - cand/base; nonGC = cpu - gc; reps = calls per timing)\n")
tsv <- character()
for (nm in scenario_names) {
   pick <- function(label, col) d[[col]][d$scenario == nm & d$label == label]
   b <- median(pick("base", "cpu")); k <- median(pick("cand", "cpu"))
   bn <- median(pick("base", "cpu") - pick("base", "gc")); kn <- median(pick("cand", "cpu") - pick("cand", "gc"))
   cat(sprintf("%-30s cpu base %8.4f cand %8.4f gain %+6.1f %% | nonGC base %8.4f cand %8.4f gain %+6.1f %% | reps %d\n",
               nm, b, k, 100 * (1 - k / b), bn, kn, 100 * (1 - kn / bn), reps[[nm]]))
   tsv <- c(tsv, paste(nm, reps[[nm]], b, k, 100 * (1 - k / b), 100 * (1 - kn / bn), identity[[nm]], sep = "\t"))
}
writeLines(c("scenario\treps\tbase_cpu\tcand_cpu\tgain_pct\tnongc_gain_pct\tidentical", tsv),
           file.path(out, "summary.tsv"))
disturbed <- d[!is.na(d$foreign) & d$foreign > max_foreign, ]
cat(sprintf("LOAD GATE: limit %.2f cores; other processes during a timed scenario: median %.3f, max %.3f; re-runs %d; still above the limit after %d re-runs: %d\n",
            max_foreign, median(d$foreign, na.rm = TRUE), gate_max(d$foreign), sum(d$attempt > 1), retries, nrow(disturbed)))
if (nrow(disturbed)) print(disturbed[, c("round", "label", "scenario", "foreign")], row.names = FALSE)
cat("Wrote", file.path(out, "result.json"), "\n")
