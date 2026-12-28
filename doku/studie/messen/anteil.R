# Zeit in xl_cashflow() fuer die bekannten Schaeden und Gesamtzeit: Rscript anteil.R <lib> <n>
a <- commandArgs(TRUE); suppressMessages(library(sicr, lib.loc = file.path(Sys.getenv("ZIEL"), paste0("lib-", a[1]))))
suppressWarnings(suppressMessages(source("benchmarks/setup.R")))
z <- 0; f <- sicr:::xl_cashflow
g <- function(future_payments, claims_list, ...) {
   t <- proc.time()[[3]]; r <- f(future_payments, claims_list, ...)
   if (!grepl("IBNR", claims_list$Claim_id[1])) z <<- z + proc.time()[[3]] - t
   r}
assignInNamespace("xl_cashflow", g, "sicr")
h <- function(n) do.call(sicr, c(list(n = n), full_args, list(seed = 12345, progress = FALSE, summary = FALSE)))
invisible(h(2)); invisible(gc()); z <- 0
t <- system.time(h(as.integer(a[2])))[[3]]
cat(a[1], sprintf("gesamt %.2f xl_cashflow %.2f\n", t, z))
