# Zufallsfehler des Netto-Best-Estimates: 600 Realisierungen mit exact = TRUE gegen 10.000 simulierte
suppressMessages(library(sicr, lib.loc = file.path(Sys.getenv("ZIEL"), "lib-heute")))
suppressWarnings(suppressMessages(source("benchmarks/setup.R")))
netto <- function(seed, ...) {
   r <- do.call(sicr, c(list(...), full_args, list(seed = seed, progress = FALSE, summary = FALSE)))
   sum(r[, , "Gross_sum"]) - sum(r[, , "Reinsurance_sum"])
}
exakt <- unlist(parallel::mclapply(1:60 * 1000, netto, n = 600, exact = TRUE, mc.cores = 4))
# the standard error of n = 10000 follows from the spread of means of 200 realisations
simuliert <- unlist(parallel::mclapply(1:120 * 1000, netto, n = 200, mc.cores = 4))
cat(sprintf("Netto exakt %.0f, simuliert %.0f\n", mean(exakt), mean(simuliert)))
cat(sprintf("Standardfehler: exact n=600 %.0f, simuliert n=10000 %.0f\n", sd(exakt), sd(simuliert) / sqrt(50)))
cat(sprintf("gleich genau wie %.0f simulierte Realisierungen\n", 200 * var(simuliert) / var(exakt)))
