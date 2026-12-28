##### ---------- PARALLEL SIMULATION (cores > 1) ---------- #####
# sicr(): the n realisations are split into a fixed number of blocks, each with its own random stream
# (L'Ecuyer-CMRG). The block sums are added along a fixed binary tree, so the result depends on seed and n
# only, never on the number of workers. It differs from cores = 1, which draws all realisations from one
# stream, but both converge to the same values for larger n.
# sicr_series(): every realisation sets its own seed, so the realisations are split over the workers and
# the result is identical to cores = 1.
# So the number of workers is free: R/safeguards.R lowers it on small machines and for small n, and what a
# lost worker did not deliver is computed in this process. Neither changes a result.

# number of blocks for sicr(): enough to keep up to 32 cores busy, independent of the cores used. Each block
# has a fixed cost, so for n < 128 there are fewer, with at least 4 realisations each.
.parallel_block_count <- function(n) as.integer(min(32, max(1, n %/% 4)))


# check the cores argument
.check_cores <- function(cores) {
   if (!is.numeric(cores) || length(cores) != 1L || !is.finite(cores) || cores < 1 ||
       cores != floor(cores)) {
      stop("cores must be one whole number >= 1")
   }
   as.integer(cores)
}


# realisations per block: k nearly equal sizes that add up to n
.block_sizes <- function(n, k) {
   k <- min(n, k)
   as.integer(diff(round(seq(0, n, length.out = k + 1L))))
}


# one independent random stream per block, all derived from seed
.rng_streams <- function(seed, count) {
   set.seed(seed, kind = "L'Ecuyer-CMRG")
   streams <- vector("list", count)
   streams[[1]] <- get(".Random.seed", envir = globalenv())
   if (count > 1L) {
      for (i in 2:count) {streams[[i]] <- parallel::nextRNGStream(streams[[i - 1L]])}
   }
   streams
}


# adds two results of .sicr_sample_block(); NULL entries (layers not simulated) stay NULL
.add_block_sums <- function(x, y) {
   for (name in names(x)) {
      if (is.null(x[[name]])) {next}
      x[[name]] <- if (name %in% c("gross_results", "reinsurance_results")) {
         c(x[[name]], y[[name]])
      } else {
         x[[name]] + y[[name]]
      }
   }
   x
}


# The tree halves the blocks first..last until single blocks are left. A worker computes the blocks of its
# range and returns the sums of the largest subtrees in it, usually one or two instead of one per block:
# that keeps few matrices in memory and sends few of them. Names: "first-last".
.tree_name <- function(first, last) paste0(first, "-", last)

.tree_sums <- function(first, last, range, block) {
   if (last < range[1] || first > range[2]) {return(list())}
   if (first == last) {
      sums <- list(block(first))
      names(sums) <- .tree_name(first, last)
      return(sums)
   }
   middle <- (first + last) %/% 2L
   left <- .tree_sums(first, middle, range, block)
   right <- .tree_sums(middle + 1L, last, range, block)
   if (first < range[1] || last > range[2]) {return(c(left, right))}
   sums <- list(.add_block_sums(left[[1]], right[[1]]))
   names(sums) <- .tree_name(first, last)
   sums
}

# sum of all blocks from the subtrees of the workers
.tree_total <- function(first, last, parts) {
   part <- parts[[.tree_name(first, last)]]
   if (!is.null(part)) {return(part)}
   middle <- (first + last) %/% 2L
   .add_block_sums(.tree_total(first, middle, parts), .tree_total(middle + 1L, last, parts))
}


# the subtree sums of a range of blocks (runs on a worker)
.sicr_run_blocks <- function(range, prepared, block_sizes, streams, plan) {
   .tree_sums(1L, length(block_sizes), range, function(block) {
      assign(".Random.seed", streams[[block]], envir = globalenv())
      plan$realisations_before <- sum(block_sizes[seq_len(block - 1L)])
      .sicr_sample_block(prepared, block_sizes[block], plan, progress = FALSE, start_time = NULL)
   })
}


# contiguous ranges list(c(first, last), ...) of nearly equal length
.split_ranges <- function(count, parts) {
   last <- cumsum(.block_sizes(count, parts))
   Map(c, c(1L, last[-length(last)] + 1L), last)
}


# sums over n realisations, computed in blocks on several cores
.sicr_parallel_sums <- function(prepared, n, seed, plan, cores, progress) {
   # the streams switch the random number generator to L'Ecuyer-CMRG; switch back afterwards
   old_kind <- RNGkind()
   on.exit(suppressWarnings(set.seed(seed, kind = old_kind[1], normal.kind = old_kind[2],
                                     sample.kind = old_kind[3])))

   block_sizes <- .block_sizes(n, .parallel_block_count(n))
   blocks <- length(block_sizes)
   streams <- .rng_streams(seed, blocks)
   workers <- .safe_workers(min(cores, blocks), prepared, n)
   plan$setup <- .sicr_block_setup(prepared)
   if (progress) {
      cat(" ", n, " realisations in ", blocks, " blocks on ", workers,
          if (workers == 1L) " core ..." else " cores ...", sep = "")
      flush.console()
   }

   parts <- .parallel_lapply(.split_ranges(blocks, workers), .sicr_run_blocks, workers,
                             prepared = prepared, block_sizes = block_sizes,
                             streams = streams, plan = plan)
   sums <- .tree_total(1L, blocks, do.call(c, unname(parts)))
   if (progress) {cat(" done\n")}
   sums
}


# Runs task on a worker and keeps its warnings, so the main process can repeat them in order. An error is
# returned as its message only: the main process repeats the task, where a real error stops as usual and a
# problem of the worker alone (for example too little memory) does not occur again.
.parallel_task <- function(x, task, ...) {
   warnings <- list()
   value <- withCallingHandlers(
      task(x, ...),
      warning = function(w) {
         warnings[[length(warnings) + 1L]] <<- w
         invokeRestart("muffleWarning")
      })
   list(value = value, warnings = warnings)
}

.parallel_try_task <- function(x, task, ...) {
   tryCatch(.parallel_task(x, task, ...), error = conditionMessage)
}


# Starts socket workers that have loaded sicr from the same library as this process, or returns the error.
# R draws the port from the random seed and the time, so calls that start together with the same seed collide;
# the process id differs. A port in use fails at once and the next one is tried; a slow failure (workers
# blocked) is not repeated.
.start_socket_cluster <- function(workers) {
   for (attempt in 1:3) {
      started <- proc.time()[["elapsed"]]
      cluster <- tryCatch({
         if (attempt == 1L && nzchar(Sys.getenv("R_PARALLEL_PORT"))) {
            parallel::makePSOCKcluster(workers)
         } else {
            parallel::makePSOCKcluster(workers, port = 11000L + (Sys.getpid() + 331L * attempt) %% 1000L)
         }
      }, error = function(e) e)
      if (!inherits(cluster, "error") || proc.time()[["elapsed"]] - started > 5) {break}
   }
   if (inherits(cluster, "error")) {return(cluster)}
   # the function lives in globalenv so that sending it does not need sicr on the worker yet
   load_sicr <- function(paths) {
      .libPaths(paths)
      loadNamespace("sicr")
      NULL
   }
   environment(load_sicr) <- globalenv()
   loaded <- tryCatch(parallel::clusterCall(cluster, load_sicr, .libPaths()), error = function(e) e)
   if (inherits(loaded, "error")) {
      .stop_socket_cluster(cluster)
      return(loaded)
   }
   cluster
}

# also when a worker is gone
.stop_socket_cluster <- function(cluster) {
   for (i in seq_along(cluster)) {try(parallel::stopCluster(cluster[i]), silent = TRUE)}
}

.parallel_type <- function() {
   getOption("sicr.parallel_type", if (.Platform$OS.type == "windows") "PSOCK" else "FORK")
}


# lapply over X on up to cores processes: forked processes (Linux, macOS) or a socket cluster (Windows,
# or options(sicr.parallel_type = "PSOCK")); the results are the same with both
.parallel_lapply <- function(X, FUN, cores, ...) {
   cores <- min(cores, length(X))
   if (cores <= 1L) {return(lapply(X, FUN, ...))}

   if (.parallel_type() == "FORK") {
      # the warnings of mclapply only report lost workers, see below
      results <- suppressWarnings(parallel::mclapply(X, .parallel_try_task, task = FUN, ...,
                                                     mc.cores = cores, mc.set.seed = FALSE))
   } else {
      cluster <- .start_socket_cluster(cores)
      if (inherits(cluster, "error")) {
         message("sicr: no worker processes could be started (", conditionMessage(cluster),
                 "); simulating in this process with the same results.")
         return(lapply(X, FUN, ...))
      }
      on.exit(.stop_socket_cluster(cluster))
      results <- tryCatch(parallel::parLapply(cluster, X, .parallel_try_task, task = FUN, ...),
                          error = function(e) vector("list", length(X)))
   }

   # a worker that was killed returns NULL or a try-error, an error in the task its message
   killed <- vapply(results, function(x) is.null(x) || inherits(x, "try-error"), NA)
   if (any(killed)) {
      message("sicr: a worker process ended early (out of memory?); simulating its part in this process ",
              "with the same results.")
   }
   for (i in seq_along(X)) {
      result <- results[[i]]
      results[i] <- list(if (is.list(result)) {
         for (w in result$warnings) {warning(w)}
         result$value
      } else {
         FUN(X[[i]], ...)
      })
   }
   results
}
