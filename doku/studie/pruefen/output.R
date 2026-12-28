library(sicr)
example(sicr, echo = FALSE)   # legt die Objekte des Beispiels an

xl <- function(output) {
   dim(xl_cashflow(future_payments = matrix(0, nrow(history), 250),
                   claims_list = large_claims_list, history = history,
                   reinsurance = reinsurance_xmpl, indices = indices_xmpl,
                   output = output))
}
xl("future")
xl("Future")   # Tippfehler: Warnung, danach müsste dasselbe herauskommen
