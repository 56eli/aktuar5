library(sicr)
example(sicr, echo = FALSE)   # legt die Objekte des Beispiels an

spaetschaeden <- function(exposure) {
   liste <- prepare_ibnr(large_claims_list, 1989, 2023, exposure, 2014:2023)[[1]]
   table(liste$Origin_year)
}
vertauscht <- exposure_xmpl[c(1:33, 35, 34), ]   # 2023 steht vor 2022
exposure_ok(vertauscht, 1989, 2023)

spaetschaeden(exposure_xmpl)
spaetschaeden(vertauscht)
