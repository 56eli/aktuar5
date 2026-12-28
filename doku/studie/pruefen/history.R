library(sicr)
example(sicr, echo = FALSE)   # legt die Objekte des Beispiels an

xl_anteil <- function(history) {
   ergebnis <- sicr(n = 5, large_claims_list = large_claims_list,
                    first_orig_year = 1989, last_orig_year = 2023,
                    pools = pools, indices = indices_xmpl, history = history,
                    reinsurance = reinsurance_xmpl,
                    progress = FALSE, summary = FALSE)
   sum(ergebnis[, , "Reinsurance_xl"])
}
# dieselbe Historie, nur nach Schadennummer sortiert
sortiert <- history[order(rownames(history)), ]

xl_anteil(history)
xl_anteil(sortiert)
