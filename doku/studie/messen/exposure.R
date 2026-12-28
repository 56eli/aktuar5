# IBNR bei anders sortiertem Exposure oder zusaetzlichem Jahr: Rscript exposure.R <lib>
a <- commandArgs(TRUE); suppressMessages(library(sicr, lib.loc = file.path(Sys.getenv("ZIEL"), paste0("lib-", a[1]))))
suppressWarnings(suppressMessages(source("benchmarks/setup.R")))
g <- function(ex) {
   r <- do.call(sicr, c(list(n = 100), modifyList(full_args, list(exposure = ex)), list(progress = FALSE, summary = FALSE)))
   i <- grep("^IBNR", rownames(r)); cat(a[1], length(i), "IBNR-Schaeden", sprintf("%.0f\n", sum(r[i, , "Gross_sum"]))); r}
s <- g(exposure_xmpl)
mit_2024 <- rbind(exposure_xmpl, data.frame(Origin_year = 2024, Exposure = tail(exposure_xmpl$Exposure, 1)))
f <- list(umgedreht = exposure_xmpl[order(-exposure_xmpl$Origin_year), ], "2022 und 2023 vertauscht" = exposure_xmpl[c(1:33, 35, 34), ],
          "zusaetzlich 2024" = mit_2024)
for (x in names(f)) {
   cat(x, "| exposure_ok:", exposure_ok(f[[x]], 1989, 2023), "| ")
   u <- tryCatch(g(f[[x]]), error = function(e) {cat("Abbruch:", conditionMessage(e), "\n"); NULL})
   if (!is.null(u)) {cat("  Bitgleich mit sortiert:", identical(s, u), "\n"); print(table(attr(u, "ibnr_list")$Origin_year))}
}
