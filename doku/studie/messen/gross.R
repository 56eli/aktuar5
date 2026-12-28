# sicr 1.1.1 gegen aktuar3 heute, auch mit mehreren Kernen und exact: Rscript gross.R <lib> <n> [cores=4] [exact=TRUE]
a <- commandArgs(TRUE); suppressMessages(library(sicr, lib.loc = file.path(Sys.getenv("ZIEL"), paste0("lib-", a[1]))))
suppressWarnings(suppressMessages(source("benchmarks/setup.R")))
extra <- list(); for (x in strsplit(a[-(1:2)], "=")) extra[[x[1]]] <- eval(parse(text = x[2]))
g <- function(n) do.call(sicr, c(list(n = n), full_args, extra, list(seed = 12345, progress = FALSE, summary = FALSE)))
invisible(g(2)); invisible(gc())
t <- system.time(r <- g(as.integer(a[2])))[[3]]
cat(a, sprintf("elapsed %.2f brutto %.2f xl %.2f\n", t, sum(r[, , "Gross_sum"]), sum(r[, , 6])))
