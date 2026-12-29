# Statistical check of the per-realisation seed scheme on the full example data: two independent seed sets
# with n = 1000 each, so --seeds=80 compares 80,000 realisations per side (about 5 minutes on 4 cores).
# The same seed gives bit-identical results for every core count, which testset.R checks.
#   Rscript benchmarks/multicore/convergence.R --lib=<lib> [--seeds=80]
# Exit status 1 if a layer differs by 3.5 standard errors or more.
args <- commandArgs(trailingOnly = TRUE)
arg <- function(name, default = "") {
   h <- grep(paste0("^--", name, "="), args, value = TRUE)
   if (length(h)) sub("^--[^=]+=", "", h[1]) else default
}
script <- normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)))
.libPaths(c(normalizePath(arg("lib"), mustWork = TRUE), .libPaths()))
suppressPackageStartupMessages(library(sicr))
source(file.path(dirname(script), "..", "setup.R"))
seeds <- as.integer(arg("seeds", "80"))

# the seeds run in parallel, so each call simulates its blocks in its own process (same result)
assignInNamespace(".safe_workers", function(...) 1L, "sicr")
jobs <- expand.grid(side = 1:2, seed = seq_len(seeds))
totals <- do.call(rbind, parallel::mclapply(seq_len(nrow(jobs)), function(i) {
   # different seeds on both sides, and the seed ranges of the calls do not overlap
   apply(call_sicr(full_args, 1000, jobs$seed[i] * 1000 + 1e6 * jobs$side[i]), 3, sum)
}, mc.cores = parallel::detectCores(), mc.preschedule = FALSE))

first <- totals[jobs$side == 1, ]
second <- totals[jobs$side == 2, ]
result <- data.frame(first_set = colMeans(first),
                     second_set = colMeans(second),
                     rel_diff = colMeans(second) / colMeans(first) - 1,
                     z = (colMeans(second) - colMeans(first)) /
                        sqrt((apply(first, 2, var) + apply(second, 2, var)) / seeds),
                     variance_ratio = apply(second, 2, var) / apply(first, 2, var))
print(result, digits = 5)
cat(sprintf("%d realisations per side, largest |z| %.2f\n", seeds * 1000L, max(abs(result$z))))
quit(status = if (all(abs(result$z) < 3.5)) 0 else 1)
