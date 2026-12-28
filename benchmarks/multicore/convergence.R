# Convergence of sicr() with cores > 1 against one core on the full example data: many seeds with n = 1000
# each, so --seeds=80 compares 80,000 realisations per side (about 5 minutes on 4 cores).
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

# the seeds run in parallel, so the blocks of one call are simulated in its own process (same result)
assignInNamespace(".safe_workers", function(...) 1L, "sicr")
jobs <- expand.grid(cores = 1:2, seed = seq_len(seeds))
totals <- do.call(rbind, parallel::mclapply(seq_len(nrow(jobs)), function(i) {
   options(sicr.cores = jobs$cores[i])
   # different seeds on both sides, so the samples are independent
   apply(call_sicr(full_args, 1000, jobs$seed[i] + 1e6 * jobs$cores[i]), 3, sum)
}, mc.cores = parallel::detectCores(), mc.preschedule = FALSE))

one <- totals[jobs$cores == 1, ]
several <- totals[jobs$cores == 2, ]
result <- data.frame(one_core = colMeans(one),
                     several_cores = colMeans(several),
                     rel_diff = colMeans(several) / colMeans(one) - 1,
                     z = (colMeans(several) - colMeans(one)) /
                        sqrt((apply(one, 2, var) + apply(several, 2, var)) / seeds),
                     variance_ratio = apply(several, 2, var) / apply(one, 2, var))
print(result, digits = 5)
cat(sprintf("%d realisations per side, largest |z| %.2f\n", seeds * 1000L, max(abs(result$z))))
quit(status = if (all(abs(result$z) < 3.5)) 0 else 1)
