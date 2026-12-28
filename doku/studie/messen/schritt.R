# Zeit in den einzelnen Rechenschritten innerhalb eines ganzen Laufs: Rscript schritt.R <lib> <n>
# Die Uhr wird vor und nach dem Schritt in den Quelltext der installierten Kopie eingesetzt.
a <- commandArgs(TRUE); ziel <- Sys.getenv("ZIEL")
suppressMessages(library(sicr, lib.loc = file.path(ziel, paste0("lib-", a[1]))))
suppressWarnings(suppressMessages(source("benchmarks/setup.R")))
uhr <- new.env(); uhr$t <- uhr$n <- c(renten = 0, ibnrzahlung = 0, ibnrxl = 0, cum2inc = 0)
start <- function(k) uhr$s <- as.numeric(Sys.time())
ende <- function(k) {uhr$t[[k]] <- uhr$t[[k]] + as.numeric(Sys.time()) - uhr$s; uhr$n[[k]] <- uhr$n[[k]] + 1}
q <- readLines(file.path(ziel, a[1], "R/sicr.R"))
# von: erste Zeile des Schritts, nach: erste Zeile danach
rahmen <- function(q, k, von, nach) {
   i <- grep(von, q); stopifnot(length(i) == 1); j <- grep(nach, q); j <- j[j > i][1]; stopifnot(!is.na(j))
   append(append(q, sprintf("ende('%s')", k), j - 1), sprintf("start('%s')", k), i - 1)}
q <- rahmen(q, "renten", "future_annuities_indices <- known_claims", "if \\(NROW\\(positive_indices\\)")
q <- rahmen(q, "ibnrzahlung", "^ +shift <- ibnr_list", "rownames\\(ibnr_payments\\) <-")
ns <- asNamespace("sicr"); e <- new.env(parent = ns); e$start <- start; e$ende <- ende
eval(parse(text = q), e)
huelle <- function(name, k) {
   f <- get(name, ns)
   assignInNamespace(name, function(...) {start(k); r <- f(...); ende(k); r}, "sicr")}
huelle("generate_xl_indices_per_claim", "ibnrxl"); huelle("cum2inc", "cum2inc")
g <- function(n) do.call(e$sicr, c(list(n = n), full_args, list(seed = 12345, progress = FALSE, summary = FALSE)))
invisible(g(2)); invisible(gc()); uhr$t[] <- uhr$n[] <- 0
t <- system.time(r <- g(as.integer(a[2])))[[3]]
f <- file.path(ziel, sprintf("ref-%s.rds", a[2]))
cat(a[1], sprintf("gesamt %.2f", t), sprintf("%s %.3f (%d)", names(uhr$t), uhr$t, as.integer(uhr$n)),
    "gleich", identical(c(r), readRDS(f)), "\n")
