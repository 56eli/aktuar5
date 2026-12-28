##### ---------- SAFEGUARDS FOR SMALL MACHINES (cores > 1) ---------- #####
# The result does not depend on the number of workers (see R/parallel.R), so the requested cores are only
# an upper limit: fewer workers are used if the machine has fewer cores or too little free memory, or if
# starting workers takes longer than it saves. options(sicr.safeguards = FALSE) turns the checks off.

.safeguards_on <- function() !isFALSE(getOption("sicr.safeguards", TRUE))


# first number in a file, NA if there is none ("max", missing file)
.read_number <- function(path) {
   if (!file.exists(path)) {return(NA_real_)}
   line <- tryCatch(suppressWarnings(readLines(path, n = 1L)), error = function(e) character())
   if (!length(line)) {return(NA_real_)}
   suppressWarnings(as.numeric(strsplit(line, " ")[[1]][1]))
}


# Directories of the control groups (Docker, Slurm, systemd) that limit this process, with their parents.
# In a container the listed path may not exist; the mount point itself is the group then.
.cgroup_dirs <- function(controller, root = "/sys/fs/cgroup", self = "/proc/self/cgroup") {
   if (!file.exists(self)) {return(character())}
   entries <- strsplit(tryCatch(readLines(self), error = function(e) character()), ":", fixed = TRUE)
   dirs <- character()
   for (entry in entries) {
      if (length(entry) < 3L) {next}
      mount <- if (!nzchar(entry[2])) root else
         if (controller %in% strsplit(entry[2], ",")[[1]]) file.path(root, controller) else next
      path <- entry[3]
      repeat {
         dirs <- c(dirs, if (path %in% c("/", ".")) mount else paste0(mount, path))
         if (path %in% c("/", ".", "")) {break}
         path <- dirname(path)
      }
   }
   unique(dirs[dir.exists(dirs)])
}


# cores this process may use: the machine's, less what an affinity mask or a control group allows
.available_cores <- function() {
   cores <- parallel::detectCores()
   if (.Platform$OS.type != "windows") {
      affinity <- tryCatch(getExportedValue("parallel", "mcaffinity")(), error = function(e) NULL)
      if (length(affinity)) {cores <- min(cores, length(affinity), na.rm = TRUE)}
   }
   for (dir in .cgroup_dirs("cpu")) {
      quota <- .read_number(file.path(dir, "cpu.cfs_quota_us")) /
         .read_number(file.path(dir, "cpu.cfs_period_us"))
      version2 <- file.path(dir, "cpu.max")
      if (file.exists(version2)) {
         limit <- suppressWarnings(as.numeric(strsplit(readLines(version2, n = 1L), " ")[[1]]))
         quota <- limit[1] / limit[2]
      }
      if (!is.na(quota) && quota > 0) {cores <- min(cores, max(1, floor(quota)), na.rm = TRUE)}
   }
   if (is.na(cores)) 1L else as.integer(cores)
}


# Free memory in MB within the limit of one control group, NA if it has none. The file cache counts as used but
# is given back when needed. swap: free swap space of the machine in MB, of which the group may allow less.
.group_free_memory <- function(dir, swap = 0) {
   number <- function(name) .read_number(file.path(dir, name))
   limit <- number("memory.max")
   used <- number("memory.current")
   group_swap <- number("memory.swap.max") - number("memory.swap.current")
   if (is.na(limit)) {
      limit <- number("memory.limit_in_bytes")
      used <- number("memory.usage_in_bytes")
      # version 1 limits and counts memory and swap together
      group_swap <- (number("memory.memsw.limit_in_bytes") - limit) -
         (number("memory.memsw.usage_in_bytes") - used)
   }
   if (is.na(limit) || is.na(used)) {return(NA_real_)}
   stat <- file.path(dir, "memory.stat")
   lines <- if (file.exists(stat)) readLines(stat) else character()
   cache <- sum(vapply(c("inactive_file", "active_file"), function(name) {
      line <- grep(paste0("^(total_)?", name, " "), lines, value = TRUE)
      max(0, as.numeric(sub(".* ", "", line)))
   }, numeric(1)))
   max(0, limit - used + cache) / 1024^2 + min(swap, max(0, group_swap / 1024^2), na.rm = TRUE)
}


# free memory in MB, NA if unknown. swap = TRUE adds free swap space (Linux only).
.available_memory <- function(swap = FALSE) {
   if (file.exists("/proc/meminfo")) {
      info <- readLines("/proc/meminfo")
      field <- function(name) {
         line <- grep(paste0("^", name, ":"), info, value = TRUE)
         if (length(line)) as.numeric(gsub("[^0-9]", "", line[1])) / 1024 else NA_real_
      }
      free_swap <- if (swap) max(0, field("SwapFree"), na.rm = TRUE) else 0
      free <- field("MemAvailable") + free_swap
      for (dir in .cgroup_dirs("memory")) {
         free <- min(free, .group_free_memory(dir, free_swap), na.rm = TRUE)
      }
      return(if (is.finite(free)) free else NA_real_)
   }
   if (requireNamespace("ps", quietly = TRUE)) {
      free <- tryCatch(ps::ps_system_memory()[["avail"]] / 1024^2, error = function(e) NA_real_)
      return(as.numeric(free))
   }
   NA_real_
}


# rough time of the simulation on one core in seconds, only to decide whether workers pay
.estimated_seconds <- function(prepared, n) {
   # microseconds per claim, measured with the example data on a cloud VM (Xeon 2.1 GHz)
   per_claim <- 3 + 1.5 * prepared$include_reinsurance +
      1.5 * (prepared$include_active_annuities || prepared$include_future_annuities)
   n * (prepared$claims_count + prepared$ibnr_count) * per_claim * 1e-6
}


# memory in MB that one more worker needs: its own copy of R's working memory, the matrices of the
# simulation and, for socket workers, R and the packages, which forked workers share
.worker_memory <- function(prepared, type = .parallel_type()) {
   matrix_mb <- (prepared$claims_count + prepared$ibnr_count) * 250 * 8 / 1024^2
   (if (type == "FORK") 100 else 250) + 60 * matrix_mb
}


# number of workers to use, at most cores; result_mb: memory for the result of sicr_series()
.safe_workers <- function(cores, prepared, n, result_mb = 0) {
   if (!.safeguards_on() || cores <= 1L) {return(cores)}
   type <- .parallel_type()
   available <- .available_cores()
   workers <- min(cores, available)
   reason <- if (workers < cores) paste(available, if (available == 1L) "core" else "cores", "available")

   # workers must save more time than their start costs (measured like the times above, with 2 workers)
   start_seconds <- if (type == "FORK") 0.3 else 3
   if (workers > 1L && .estimated_seconds(prepared, n) * (1 - 1 / workers) < start_seconds) {return(1L)}

   if (workers > 1L) {
      free <- .available_memory()
      if (is.na(free)) {
         fits <- 2L
         why <- "free memory unknown, the package ps can read it"
      } else {
         # leave a fifth of the free memory to the main process and other programs
         fits <- floor((0.8 * free - result_mb) / .worker_memory(prepared, type))
         why <- sprintf("%.0f MB memory free", free)
      }
      if (fits < workers) {
         workers <- max(1L, as.integer(fits))
         reason <- why
      }
   }
   if (workers < cores && !is.null(reason)) {
      message("sicr: using ", workers, " instead of ", cores, " cores (", reason,
              "); the results are the same.")
   }
   workers
}


# stops before the simulation if the result of sicr_series() cannot fit into memory and swap space.
# Only where both are known (Linux); elsewhere R stops by itself when it reserves the memory.
.check_series_memory <- function(result_mb, n) {
   if (!.safeguards_on() || result_mb < 1024 || !file.exists("/proc/meminfo")) {return(invisible(NULL))}
   free <- .available_memory(swap = TRUE)
   if (!is.na(free) && result_mb > free) {
      # removed objects count as used until R collects them
      gc()
      free <- .available_memory(swap = TRUE)
   }
   if (!is.na(free) && result_mb > free) {
      stop(sprintf(paste("The result of sicr_series() with n = %.0f needs %.1f GB, but only %.1f GB memory are",
                         "free. Use a smaller n or fewer claims."), n, result_mb / 1024, free / 1024),
           call. = FALSE)
   }
   invisible(NULL)
}
