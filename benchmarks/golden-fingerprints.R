# Schreibt tests/testthat/golden-fingerprints.rds aus 1.1.1-Objekten.
# Ablauf: die Testsuite einmal auf einem bitgleichen Stand (main vor der
# Aenderung) und einmal auf dem Kandidaten laufen lassen, jeweils mit einem
# golden_hash(), das jedes Objekt als <hash>.rds und die Aufrufreihenfolge in
# order.txt ablegt. Abweichende Aufrufe verbinden Basis- und Kandidaten-Hash;
# fuer die Basisobjekte entsteht je ein Fingerabdruck.
# Rscript benchmarks/golden-fingerprints.R <basis-dir> <kandidat-dir>
args <- commandArgs(trailingOnly = TRUE)
source(file.path("tests", "testthat", "helper-golden.R"))
base <- readLines(file.path(args[1], "order.txt"))
cand <- readLines(file.path(args[2], "order.txt"))
stopifnot(length(base) == length(cand))
out_path <- file.path("tests", "testthat", "golden-fingerprints.rds")
fps <- if (file.exists(out_path)) readRDS(out_path) else list()
for (h in unique(base[base != cand])) {
   x <- readRDS(file.path(args[1], paste0(h, ".rds")))
   if (is.double(x) || is.list(x)) fps[[h]] <- golden_fingerprint(x)
}
saveRDS(fps[order(names(fps))], out_path, compress = "xz")
cat(length(fps), "Fingerabdruecke in", out_path, "\n")
