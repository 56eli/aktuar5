# Quotenanteil der Grossschaeden: Vertragszeilen sortiert und umgedreht
a <- commandArgs(TRUE); suppressMessages(library(sicr, lib.loc = file.path(Sys.getenv("ZIEL"), paste0("lib-", a[1]))))
suppressWarnings(suppressMessages(source("benchmarks/setup.R")))
r <- do.call(sicr, c(list(n = 100), full_args, list(progress = FALSE, summary = FALSE)))
f <- function(re) aggregate_large_claims_results(sim_result = r, large_claims_list = large_claims_list,
   large_extended_claims_data = extended_claims_data, history = history, reinsurance = re, indices = indices_xmpl,
   first_orig_year = 1989, last_orig_year = 2023)
s <- f(reinsurance_xmpl); u <- f(reinsurance_xmpl[35:1, ])
r2 <- do.call(sicr, c(list(n = 5), modifyList(full_args, list(reinsurance = reinsurance_xmpl[35:1, ])), list(progress = FALSE, summary = FALSE)))
r1 <- do.call(sicr, c(list(n = 5), full_args, list(progress = FALSE, summary = FALSE)))
fut <- 36:285
cat(a[1], "sicr() selbst gleich:", identical(r1, r2), "\n")
for (x in names(s)) if (!identical(s[[x]], u[[x]])) cat(x, "verschieden\n")
cat(sprintf("Quote gesamt sortiert %.0f umgedreht %.0f | nur Zukunft %.0f %.0f\n", sum(s$large_ceded_quota_payments), sum(u$large_ceded_quota_payments),
  sum(s$large_ceded_quota_payments[, fut]), sum(u$large_ceded_quota_payments[, fut])))
for (y in c(1, 18, 35)) cat(rownames(s[[1]])[y], sprintf("%.0f %.0f\n", sum(s$large_ceded_quota_payments[y, fut]), sum(u$large_ceded_quota_payments[y, fut])))
# dieselbe Pruefung fuer Special Claims und Kleinschaeden
# je ein Schaden aus dem aeltesten und dem juengsten Jahr; 2006 haette umgedreht dieselbe Quote
special <- data.frame(Claim_id = large_claims_list$Claim_id[match(range(large_claims_list$Origin_year), large_claims_list$Origin_year)],
   Reserve2BE_percentage = .8, Rollout_type = "linear")
g <- function(re, large) {
   sp <- compute_special_claims(special, extended_claims_data, 1989, 2023, 50, NULL, active_annuities_xmpl,
      age_shift_xmpl, mortality_xmpl, re, indices_xmpl)
   kl <- compute_small_claims(first_orig_year = 1989, last_orig_year = 2023, indices = indices_xmpl,
      all_claims_paid = all_claims_paid_xmpl, all_claims_reserved = all_claims_reserved_xmpl,
      all_annuities_paid = all_annuities_paid_xmpl, all_annuities_reserved = all_annuities_reserved_xmpl,
      large_claims_list = large_claims_list, large_claims_results = large,
      special_claims = special, special_claims_results = sp, active_annuities = active_annuities_xmpl,
      mortality = mortality_xmpl, age_shift = age_shift_xmpl, pool_of_annuities = pool_of_annuities_xmpl, reinsurance = re)
   list(special = sp, klein = kl)}
cat("Special Claims aus", large_claims_list$Origin_year[match(special$Claim_id, large_claims_list$Claim_id)], "\n")
gs <- g(reinsurance_xmpl, s); gu <- g(reinsurance_xmpl[35:1, ], s)
for (t in names(gs)) for (x in names(gs[[t]])) if (!identical(gs[[t]][[x]], gu[[t]][[x]]))
   cat(t, x, sprintf("verschieden: %.0f %.0f\n", sum(gs[[t]][[x]]), sum(gu[[t]][[x]])))
cat("Bitgleich sortiert/umgedreht:", identical(s, u) && identical(gs, gu), "\n")
