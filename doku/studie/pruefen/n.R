library(sicr)
example(sicr, echo = FALSE)   # legt die Objekte des Beispiels an

summe <- function(n) {
   ergebnis <- sicr(n = n, large_claims_list = large_claims_list,
                    first_orig_year = 1989, last_orig_year = 2023,
                    pools = pools, indices = indices_xmpl, history = history,
                    progress = FALSE, summary = FALSE)
   sum(ergebnis[, , "Gross_sum"])
}
summe(2)
summe(2.5)   # rechnet 2 Realisierungen, teilt aber durch 2,5
summe(0)
