library(sicr)
example(sicr, echo = FALSE)   # legt die Objekte des Beispiels an

pools_je_tail <- function(start_of_tail) {
   generate_pools(extended_claims_data = extended_claims_data,
                  reserve_classes = c(1, 200001, 400001, 700001, 1400001),
                  years_for_pools = 2014:2023,
                  start_of_tail = start_of_tail, end_of_tail = 50,
                  pool_of_annuities = pool_of_annuities_xmpl)
}
# Anzahl der Pools vor dem Tail je Reserveklasse, erwartet: start_of_tail - 2
length(pools_je_tail(4)[[1]][[1]])
length(pools_je_tail(3)[[1]][[1]])
length(pools_je_tail(2)[[1]][[1]])
