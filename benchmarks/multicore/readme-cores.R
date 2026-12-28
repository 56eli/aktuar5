# Times of sicr() for the README table by number of cores: full example data, seed 12345, summary = TRUE, one R
# process per run with a warm-up run (n = 2), elapsed time. The core counts take turns in every round.
#   Rscript benchmarks/multicore/readme-cores.R --lib=<lib> [--cores=1,2,3,4]
args <- commandArgs(trailingOnly = TRUE)
arg <- function(name, default = "") {
   h <- grep(paste0("^--", name, "="), args, value = TRUE)
   if (length(h)) sub("^--[^=]+=", "", h[1]) else default
}
script <- normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)))
lib <- normalizePath(arg("lib"), mustWork = TRUE)
if ("--worker" %in% args) {
   .libPaths(c(lib, .libPaths()))
   suppressPackageStartupMessages(library(sicr))
   source(file.path(dirname(script), "..", "setup.R"))
   run <- function(n, cores) {
      do.call(sicr, c(list(n = n, seed = 12345, progress = FALSE, summary = TRUE, cores = cores), full_args))
   }
   capture.output(run(2, 1))
   capture.output(time <- system.time(run(as.integer(arg("n")), as.integer(arg("cores"))))[["elapsed"]])
   cat("elapsed", time, "\n")
   quit(status = 0)
}
all_cores <- strsplit(arg("cores", "1,2,3,4"), ",")[[1]]
rounds <- c("1" = 7, "10" = 7, "100" = 7, "1000" = 3, "10000" = 2)
result <- NULL
for (n in names(rounds)) {
   for (round in seq_len(rounds[[n]])) {
      for (cores in all_cores[(seq_along(all_cores) + round - 2) %% length(all_cores) + 1]) {
         load <- if (file.exists("/proc/loadavg")) sub(" .*", "", readLines("/proc/loadavg")) else NA
         out <- system2(file.path(R.home("bin"), "Rscript"),
                        c(script, "--worker", paste0("--lib=", lib), paste0("--n=", n), paste0("--cores=", cores)),
                        stdout = TRUE)
         seconds <- as.numeric(sub("elapsed ", "", grep("^elapsed", out, value = TRUE)))
         if (length(seconds) != 1L) {stop("run failed")}
         cat(sprintf("n=%s cores=%s elapsed=%.3f load=%s started before %s UTC\n", n, cores, seconds, load,
                     format(Sys.time(), "%Y-%m-%d %H:%M:%S", tz = "UTC")))
         result <- rbind(result, data.frame(n = as.integer(n), cores = cores, seconds = seconds))
      }
   }
}
cat("\nMedian seconds\n")
print(round(tapply(result$seconds, result[c("n", "cores")], median), 2))
