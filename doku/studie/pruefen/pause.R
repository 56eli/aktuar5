library(sicr)
example(sicr, echo = FALSE)   # legt die Objekte des Beispiels an

rechnen <- function(progress) {
   sicr(n = 50, large_claims_list = large_claims_list,
        first_orig_year = 1989, last_orig_year = 2023,
        pools = pools, indices = indices_xmpl, history = history,
        progress = progress, summary = FALSE)
}
system.time(mit_anzeige <- rechnen(TRUE))
system.time(ohne_anzeige <- rechnen(FALSE))
identical(mit_anzeige, ohne_anzeige)
