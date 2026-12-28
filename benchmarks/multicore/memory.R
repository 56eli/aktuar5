# Peak memory of sicr() per core count (Linux): PSS of the process and its workers, sampled every 0.1 s.
#   Rscript benchmarks/multicore/memory.R --lib=<lib> [--n=1000] [--cores=1,2,4] [--series|--detailed] [--type=PSOCK]
# PSS counts a page shared by k processes as 1/k in each, so the sum is what the machine really uses.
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
   gc()
   options(sicr.cores = as.integer(arg("cores")), sicr.safeguards = FALSE)
   if (nzchar(arg("type"))) options(sicr.parallel_type = arg("type"))
   n <- as.integer(arg("n"))
   invisible(if ("--series" %in% args) call_series(full_args, n, 12345) else
      call_sicr(full_args, n, 12345, detailed = "--detailed" %in% args))
   quit(status = 0)
}
tree <- function(pid) {
   children <- suppressWarnings(tryCatch(
      scan(sprintf("/proc/%d/task/%d/children", pid, pid), quiet = TRUE), error = function(e) numeric()))
   c(pid, unlist(lapply(as.integer(children), tree)))
}
pss <- function(pid) {
   lines <- suppressWarnings(tryCatch(readLines(sprintf("/proc/%d/smaps_rollup", pid)), error = function(e) ""))
   line <- grep("^Pss:", lines, value = TRUE)
   if (length(line)) as.numeric(gsub("[^0-9]", "", line)) / 1024 else 0
}
n <- arg("n", "1000")
for (cores in strsplit(arg("cores", "1,2,4"), ",")[[1]]) {
   job <- parallel::mcparallel(system2(file.path(R.home("bin"), "Rscript"),
      c(script, "--worker", paste0("--lib=", lib), paste0("--cores=", cores), paste0("--n=", n), paste0("--type=", arg("type")),
        intersect(args, c("--series", "--detailed")))))
   peak <- 0; peak_one <- 0
   repeat {
      # socket workers are started through a shell and are not children of the process
      sockets <- if (arg("type") == "PSOCK") as.integer(suppressWarnings(
         system2("pgrep", c("-f", "'exec/R.*workRSOCK'"), stdout = TRUE)))
      use <- vapply(c(setdiff(tree(job$pid), job$pid), sockets), pss, numeric(1))
      peak <- max(peak, sum(use)); peak_one <- max(peak_one, use)
      done <- parallel::mccollect(job, wait = FALSE, timeout = 0.1)
      if (!is.null(done)) break
   }
   if (!identical(done[[1]], 0L)) stop("worker failed")
   cat(sprintf("%s n = %s, %s cores: peak %.0f MB in total, %.0f MB in the largest process\n",
               if ("--series" %in% args) "sicr_series" else if ("--detailed" %in% args) "sicr detailed" else "sicr", n, cores, peak, peak_one))
}
