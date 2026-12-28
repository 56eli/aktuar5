library(sicr)
example(sicr, echo = FALSE)   # legt die Objekte des Beispiels an

serie <- sicr_series(n = 3, large_claims_list = large_claims_list,
                     first_orig_year = 1989, last_orig_year = 2023,
                     pools = pools, indices = indices_xmpl, history = history,
                     progress = FALSE)
# extended_claims_data endet 2023, es gibt also noch kein neues Jahr zum Vergleich
bild <- backtesting_multiyears(serie, extended_claims_data)
bild$data
