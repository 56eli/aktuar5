library(sicr)
example(sicr, echo = FALSE)   # legt die Objekte des Beispiels an

quote_je_jahr <- function(reinsurance) {
   gross <- aggregate_large_claims_results(
      sim_result = result, large_claims_list = large_claims_list,
      large_extended_claims_data = extended_claims_data, history = history,
      reinsurance = reinsurance, indices = indices_xmpl,
      first_orig_year = 1989, last_orig_year = 2023)
   rowSums(gross$large_ceded_quota_payments)
}

# derselbe Vertrag, nur das jüngste Anfalljahr zuerst
umgedreht <- reinsurance_xmpl[order(-reinsurance_xmpl$Origin_year), ]
reinsurance_ok(umgedreht, indices_xmpl, 1989, 2023)

sum(quote_je_jahr(reinsurance_xmpl))
sum(quote_je_jahr(umgedreht))
