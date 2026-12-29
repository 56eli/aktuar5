# Accuracy of sicr(exact = TRUE) against sicr() with the same n on the full example data.
#   Rscript benchmarks/exact/precision.R --lib=<lib> [--runs=100] [--n=200]
# Error: root of the mean squared error over the runs, in % of the total; for origin years and claims the sum of
# their errors. The reference comes from other seeds (--reference runs of n = 1000 with exact = TRUE).
args <- commandArgs(trailingOnly = TRUE)
arg <- function(name, default) {
   h <- grep(paste0("^--", name, "="), args, value = TRUE)
   if (length(h)) as.integer(sub("^--[^=]+=", "", h[1])) else default
}
here <- dirname(normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))))
lib <- sub("^--lib=", "", grep("^--lib=", args, value = TRUE))
.libPaths(c(normalizePath(lib, mustWork = TRUE), .libPaths()))
suppressPackageStartupMessages(library(sicr))
source(file.path(here, "..", "setup.R"))
runs <- arg("runs", 100L)
n <- arg("n", 200L)

prepared <- do.call(sicr:::.sicr_prepare, full_args)
cat(sprintf("exact expected values: %.3f s\n", system.time(for (i in 1:5) sicr:::.exact_means(prepared))[["elapsed"]] / 5))
simulate <- function(n, seed, exact) {
   out <- sicr:::.sicr_simulate(prepared, n, seed, progress = FALSE, summary = FALSE, detailed_export = FALSE, exact = exact)
   gross <- rowSums(out[, , "Gross_sum"])
   xl <- rowSums(out[, , "Reinsurance_xl"])
   cbind(gross = gross, xl = xl, net = gross - xl)
}
cores <- parallel::detectCores()
all_runs <- function(seeds, n, exact) {
   simplify2array(parallel::mclapply(seeds, simulate, n = n, exact = exact, mc.cores = cores, mc.preschedule = FALSE))
}
reference <- apply(all_runs(1e6 + seq_len(arg("reference", 40L)) * 1000L, 1000L, TRUE), 1:2, mean)
origin_year <- c(prepared$large_claims_list$Origin_year, prepared$ibnr_list$Origin_year)
levels <- list(total = rep(1, length(origin_year)), origin_year = origin_year, claim = seq_along(origin_year))
for (exact in c(FALSE, TRUE)) {
   difference <- all_runs(seq_len(runs) * n, n, exact) - as.vector(reference)
   cat(sprintf("\nexact = %s, n = %d, %d runs\n", exact, n, runs))
   print(round(vapply(c("gross", "xl", "net"), function(value) {
      x <- difference[, value, ]
      total <- sum(reference[, value]) / 100
      c(vapply(levels, function(level) sum(sqrt(rowMeans(rowsum(x, level)^2))), numeric(1)),
        bias = mean(colSums(x)), bias_se = sd(colSums(x)) / sqrt(runs)) / total
   }, numeric(5)), 3))
}
