library(sicr)
example(sicr, echo = FALSE)   # legt die Objekte des Beispiels an

ohne <- sicr(n = 2, large_claims_list = large_claims_list,
             first_orig_year = 1989, last_orig_year = 2023,
             pools = pools, indices = indices_xmpl, history = history,
             progress = FALSE, summary = FALSE)
gross <- aggregate_large_claims_results(
   sim_result = ohne, large_claims_list = large_claims_list,
   large_extended_claims_data = extended_claims_data, history = history,
   reinsurance = NULL, indices = indices_xmpl,
   first_orig_year = 1989, last_orig_year = 2023)
special <- compute_special_claims(NULL, extended_claims_data, 1989, 2023, 50)
klein <- compute_small_claims(
   first_orig_year = 1989, last_orig_year = 2023, indices = indices_xmpl,
   all_claims_paid = all_claims_paid_xmpl,
   all_claims_reserved = all_claims_reserved_xmpl,
   large_claims_list = large_claims_list, large_claims_results = gross,
   special_claims = NULL, special_claims_results = special)
dim(klein$small_claims_payments)
dim(klein$small_ceded_quota_payments)
length(klein$small_ceded_quota_payments)
