# Definitive Ryzen session for issue #18: every speed merge timed against main just before it,
# with ryzen.R (load gate, short scenarios repeated in-process), then the whole round at once.
#
#   Rscript benchmarks/issue-18/session.R --out=<dir> [--rounds=7] [--pairs=pr19,pr20,...]
#   [--max-foreign=0.25] [--scale=0.02 for a smoke test]
#
# Each pair writes <out>/<pair>/ (result.json, summary.tsv, run.log). A pair whose summary.tsv
# exists is skipped, so an interrupted session continues where it stopped. At the end
# <out>/session.tsv holds every pair's gains and stdout shows them as one table.
args <- commandArgs(trailingOnly = TRUE)
arg <- function(name, default = "") {
   h <- grep(paste0("^--", name, "="), args, value = TRUE)
   if (length(h)) sub("^--[^=]+=", "", h[1]) else default
}
script <- normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)))
here <- dirname(script)

# Merge commits on main and their first parents (main before the merge), measured with
# git log --first-parent --merges on f628890.
pairs <- list(
   pr19 = c("f7b5c16", "0d8a35a"),   # item 3
   pr20 = c("0d8a35a", "40a405c"),   # item 4
   pr21 = c("40a405c", "b32e95c"),   # item 6
   pr22 = c("b32e95c", "29c3a47"),   # item 7
   pr23 = c("29c3a47", "8375cdf"),   # item 15
   pr27 = c("bcc6843", "87a74d8"),   # item 8
   pr30 = c("1d95502", "5f0f7ee"),   # items 11/12, series XL skip
   pr32 = c("b28aaad", "ac57e25"),   # item 9
   pr31 = c("ac57e25", "f628890"),   # item 14
   round = c("f7b5c16", "f628890")   # the whole round
)
out <- arg("out")
if (!nzchar(out)) stop("usage: Rscript benchmarks/issue-18/session.R --out=<dir> [--rounds=7] [--pairs=...]")
if (nzchar(arg("pairs"))) {
   want <- strsplit(arg("pairs"), ",")[[1]]
   unknown <- setdiff(want, names(pairs))
   if (length(unknown)) stop("unknown pair: ", paste(unknown, collapse = ", "), "; known: ", paste(names(pairs), collapse = ", "))
   pairs <- pairs[want]
}
dir.create(out, recursive = TRUE, showWarnings = FALSE)
out <- normalizePath(out)
pass <- grep("^--(rounds|max-foreign|retries|scale|min-seconds)=|^--progress$", args, value = TRUE)
if (!any(startsWith(pass, "--rounds="))) pass <- c(pass, "--rounds=7")

for (p in names(pairs)) {
   dir <- file.path(out, p)
   if (file.exists(file.path(dir, "summary.tsv"))) { cat(p, "done earlier, skipped\n"); next }
   dir.create(dir, showWarnings = FALSE)
   cat(format(Sys.time(), "%Y-%m-%d %H:%M:%S UTC", tz = "UTC"), p, pairs[[p]][1], "->", pairs[[p]][2], "\n")
   status <- system2(file.path(R.home("bin"), "Rscript"),
                     c(file.path(here, "ryzen.R"), paste0("--base=", pairs[[p]][1]), paste0("--cand=", pairs[[p]][2]),
                       paste0("--out=", dir), pass),
                     stdout = file.path(dir, "run.log"), stderr = file.path(dir, "run.log"))
   if (status != 0) cat(p, "FAILED (exit", status, "), see", file.path(dir, "run.log"), "\n")
}

done <- names(pairs)[file.exists(file.path(out, names(pairs), "summary.tsv"))]
if (!length(done)) stop("no pair finished")
all <- do.call(rbind, lapply(done, function(p) {
   x <- read.delim(file.path(out, p, "summary.tsv"))
   cbind(pair = p, x)
}))
write.table(all, file.path(out, "session.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
cat("\nGAIN % (CPU per call, median; + = merge faster). * = results not identical\n")
tab <- tapply(sprintf("%+.1f%s", all$gain_pct, ifelse(all$identical, "", "*")),
              list(all$scenario, all$pair), identity)
tab <- tab[unique(all$scenario), done, drop = FALSE]
tab[is.na(tab)] <- ""
print(noquote(tab))
cat("Wrote", file.path(out, "session.tsv"), "\n")
