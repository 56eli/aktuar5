library(sicr)
library(openxlsx2)

zahlungen <- cbind(skeleton_triangle(2019, 2023), skeleton_prediction(2019, 2023))
kette <- function(blaetter) {
   mappe <- wb_workbook()
   aufruf <- quote(mappe)
   for (i in seq_len(blaetter)) {
      aufruf <- bquote(.(aufruf) %>% add_sicr_worksheet(.(paste("Blatt", i)), zahlungen))
   }
   eval(aufruf)
}
library(dplyr)
for (blaetter in 1:4) print(system.time(kette(blaetter)))
