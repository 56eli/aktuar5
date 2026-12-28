# Compares sicr() with the exact expected values on all portfolios of the differential test.
#   Rscript benchmarks/exact/check.R --lib=<lib> [--n=2000] [--jobs=<cores>]
# Exit status 1 if a layer differs by 4.5 standard errors or more (about 150 layers).
args <- commandArgs(trailingOnly = TRUE)
arg <- function(name, default = "") {
   h <- grep(paste0("^--", name, "="), args, value = TRUE)
   if (length(h)) sub("^--[^=]+=", "", h[1]) else default
}
here <- dirname(normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))))
.libPaths(c(normalizePath(arg("lib"), mustWork = TRUE), .libPaths()))
suppressPackageStartupMessages(library(sicr))
data.table::setDTthreads(1)
source(file.path(here, "..", "differential", "portfolios.R"))
for (e in parse(file.path(here, "..", "differential", "run.R"))) {
   if (is.call(e) && identical(e[[1]], as.name("<-")) && identical(e[[2]], as.name("build_pipeline"))) eval(e)
}
n <- as.integer(arg("n", "2000"))
jobs <- as.integer(arg("jobs", as.character(parallel::detectCores())))

compare <- function(name) {
   inputs <- portfolio_specs[[name]](1L)
   pipeline <- tryCatch(build_pipeline(inputs), error = function(e) NULL)
   if (is.null(pipeline)) return(NULL)
   sim <- c(pipeline[c("large_claims_list", "pools", "history")],
            inputs[intersect(names(inputs), c("first_orig_year", "last_orig_year", "indices", "exposure",
                                              "years_for_ibnr_pools", "active_annuities", "age_shift", "mortality"))])
   prepared <- do.call(sicr:::.sicr_prepare, sim)
   exact <- vapply(c("claim", "active", "future", "ibnr"), function(layer) sum(sicr:::.exact_means(prepared)[[layer]]), numeric(1))
   # batches of 20 realisations give the standard error of each layer
   plan <- list(needs_xl = FALSE, detailed_export = FALSE, setup = sicr:::.sicr_block_setup(prepared))
   set.seed(1)
   runs <- replicate(ceiling(n / 20), {
      block <- sicr:::.sicr_sample_block(prepared, 20L, plan, FALSE, NULL)
      vapply(block[c("claim", "active", "future", "ibnr")], function(x) sum(x) / 20, numeric(1))
   })
   se <- apply(runs, 1, sd) / sqrt(ncol(runs))
   difference <- rowMeans(runs) - exact
   data.frame(portfolio = name, layer = names(exact), exact = exact, simulated = rowMeans(runs),
              z = ifelse(se > 0, difference / se, ifelse(abs(difference) <= 1e-9 * abs(exact), 0, Inf)))
}
result <- do.call(rbind, parallel::mclapply(names(portfolio_specs), compare, mc.cores = jobs, mc.preschedule = FALSE))
rownames(result) <- NULL
result <- result[result$exact != 0 | result$simulated != 0, ]
print(result[order(-abs(result$z)), ][1:15, ], digits = 6)
cat(sprintf("%d portfolios, %d layers, n = %d: largest |z| %.2f, sd of z %.2f\n", length(unique(result$portfolio)),
            nrow(result), n, max(abs(result$z)), sd(result$z)))
quit(status = if (all(abs(result$z) < 4.5)) 0 else 1)
