# Wie viele Schaeden rechnet xl_cashflow() mit der xl-Aenderung je Realisierung?
suppressMessages(library(sicr, lib.loc = file.path(Sys.getenv("ZIEL"), "lib-xl"))); suppressWarnings(suppressMessages(source("benchmarks/setup.R")))
k <- integer(0); ib <- logical(0); f <- sicr:::xl_cashflow
g <- function(future_payments, claims_list, ...) {
   k <<- c(k, NROW(claims_list)); ib <<- c(ib, grepl("IBNR", claims_list$Claim_id[1])); f(future_payments, claims_list, ...)}
assignInNamespace("xl_cashflow", g, "sicr")
invisible(do.call(sicr, c(list(n = 100), full_args, list(progress = FALSE, summary = FALSE))))
cat("Schaeden", NROW(large_claims_list), "Aufrufe", length(k), "davon IBNR", sum(ib), "\n"); print(summary(k[!ib])); print(summary(k[ib]))
