# Ergebnisse aller Szenarien mit einer Bibliothek speichern (Issue #18).
# Rscript benchmarks/issue-18/check.R --lib=<lib> --out=<datei.rds>
# Vergleich: Rscript benchmarks/issue-18/check.R --compare=<ref.rds>,<kand.rds>
args <- commandArgs(trailingOnly = TRUE)
arg <- function(name) { h <- grep(paste0("^--", name, "="), args, value = TRUE); if (length(h)) sub("^--[^=]+=", "", h[1]) else "" }
here <- dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)))
if (nzchar(arg("compare"))) {
   files <- strsplit(arg("compare"), ",")[[1]]
   ref <- readRDS(files[1]); cand <- readRDS(files[2])
   worst <- 0
   for (nm in names(ref)) {
      a <- ref[[nm]]; b <- cand[[nm]]
      same <- identical(a, b)
      va <- unlist(a$value); vb <- unlist(b$value)
      structure_same <- identical(attributes(a$value), attributes(b$value))
      rel <- if (length(va) == length(vb)) {
         d <- abs(va - vb); s <- pmax(abs(va), abs(vb))
         r <- ifelse(d == 0, 0, d / s); max(r, na.rm = TRUE)
      } else Inf
      tot <- abs(sum(va, na.rm = TRUE) - sum(vb, na.rm = TRUE)) / max(abs(sum(va, na.rm = TRUE)), 1)
      worst <- max(worst, rel)
      cat(sprintf("%-32s identical=%-5s attributes=%-5s seed=%-5s max_rel_cell=%.3g rel_total=%.3g\n",
                  nm, same, structure_same, identical(a$seed, b$seed), rel, tot))
   }
   cat(sprintf("WORST max_rel_cell=%.3g (Grenze 1e-4)\n", worst))
   quit(status = if (worst <= 1e-4) 0 else 1)
}
.libPaths(c(normalizePath(arg("lib"), mustWork = TRUE), .libPaths()))
suppressPackageStartupMessages(library(sicr))
source(file.path(here, "setup.R"))
out <- list()
for (nm in names(scenarios)) {
   value <- scenarios[[nm]]()
   out[[nm]] <- list(value = value, seed = get(".Random.seed", envir = globalenv()))
}
saveRDS(out, arg("out"))
cat("gespeichert:", arg("out"), "\n")
