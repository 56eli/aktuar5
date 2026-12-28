# eine Zeitmessung: Rscript zeit.R <lib> <n> <progress TRUE/FALSE>
a <- commandArgs(TRUE); suppressMessages(library(sicr, lib.loc = file.path(Sys.getenv("ZIEL"), paste0("lib-", a[1]))))
suppressWarnings(suppressMessages(source("benchmarks/setup.R")))
g <- function(n, p) do.call(sicr, c(list(n = n), full_args, list(seed = 12345, progress = p, summary = FALSE)))
invisible(g(2, FALSE)); invisible(gc())
sink("/dev/null"); t <- system.time(r <- g(as.integer(a[2]), as.logical(a[3]))); sink()
f <- file.path(Sys.getenv("ZIEL"), sprintf("ref-%s.rds", a[2])); if (!file.exists(f)) saveRDS(c(r), f)
b <- readRDS(f); d <- abs(c(r) - b); s <- pmax(abs(c(r)), abs(b))
cat(a, sprintf("elapsed %.2f cpu %.2f max_rel %.1e identical %s\n", t[3], t[1]+t[2], max(ifelse(s > 0, d / s, 0)), identical(c(r), b)))
