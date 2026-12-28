library(sicr)
example(sicr, echo = FALSE)   # legt die Objekte des Beispiels an

ergebnis <- sicr(n = 100, large_claims_list = large_claims_list,
                 first_orig_year = 1989, last_orig_year = 2023,
                 pools = pools, indices = indices_xmpl, history = history,
                 exposure = exposure_xmpl, years_for_ibnr_pools = 2014:2023,
                 active_annuities = active_annuities_xmpl,
                 age_shift = age_shift_xmpl, mortality = mortality_xmpl,
                 reinsurance = reinsurance_xmpl,
                 progress = FALSE, summary = FALSE)

# Bei wie vielen bekannten Schäden zahlt der XL in 100 Realisierungen überhaupt?
xl <- ergebnis[seq_len(nrow(large_claims_list)), , 6]
table(rowSums(xl != 0) > 0)

# Vor dem Umbau speichern, danach vergleichen
if (!file.exists("xl_vorher.rds")) saveRDS(ergebnis, "xl_vorher.rds")
identical(ergebnis, readRDS("xl_vorher.rds"))
