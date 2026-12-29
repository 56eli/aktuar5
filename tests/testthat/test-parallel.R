# the core count is lowered on small machines and for small n; these tests need the worker processes
options(sicr.safeguards = FALSE)

reserve_classes <- c(1, 200001, 400001, 700001, 1400001)
extended_claims_data <- prepare_data(claims_data = claims_data_xmpl,
                                     indices = indices_xmpl,
                                     threshold = 400000,
                                     first_orig_year = 1989,
                                     last_orig_year = 2023,
                                     expected_year_of_growing_large = 3,
                                     reserve_classes = reserve_classes,
                                     pool_of_annuities = pool_of_annuities_xmpl)

pools <- generate_pools(extended_claims_data = extended_claims_data,
                        reserve_classes = reserve_classes,
                        years_for_pools = 2014:2023,
                        start_of_tail = 17,
                        end_of_tail = 50,
                        lower_outlier_limit = -Inf,
                        upper_outlier_limit = Inf,
                        pool_of_annuities = pool_of_annuities_xmpl)

full_args <- list(large_claims_list = generate_claims_list(extended_claims_data, 1989, 2023),
                  first_orig_year = 1989,
                  last_orig_year = 2023,
                  pools = pools,
                  indices = indices_xmpl,
                  history = generate_history_per_claim(extended_claims_data, "Cl_payment_cal", 1989, 2023),
                  exposure = exposure_xmpl,
                  years_for_ibnr_pools = 2014:2023,
                  active_annuities = active_annuities_xmpl,
                  age_shift = age_shift_xmpl,
                  mortality = mortality_xmpl,
                  reinsurance = reinsurance_xmpl)

run_sicr <- function(n, ...) {
   do.call(sicr, c(list(n = n, progress = FALSE, summary = FALSE), full_args, list(...)))
}
run_series <- function(n, ...) {
   do.call(sicr_series, c(list(n = n, progress = FALSE,
                               columns = c("Gross_sum", "Reinsurance_xl", "Reserve_class")),
                          full_args, list(...)))
}
with_options <- function(new, expr) {
   old <- options(new)
   on.exit(options(old))
   expr
}
with_random_seed <- function(expr) {
   value <- expr
   list(value = value, seed = get(".Random.seed", envir = globalenv()))
}

test_that("sicr with default cores equals cores = 1", {
   set.seed(1)
   default <- with_random_seed(run_sicr(20))
   set.seed(1)
   one_core <- with_random_seed(run_sicr(20, cores = 1))
   expect_identical(one_core, default)
})

test_that("sicr depends on seed and n only, not on cores or parallel type", {
   two <- run_sicr(40, cores = 2)
   three <- run_sicr(40, cores = 3)
   expect_identical(three, two)
   with_options(list(sicr.parallel_type = "PSOCK"), {
      expect_identical(run_sicr(40, cores = 2), two)
   })
   # the option sets the default
   expect_identical(with_options(list(sicr.cores = 2), run_sicr(40)), two)
   # the blocks simulated in this process (as after a failed cluster start) give the same result
   in_process <- .parallel_lapply(1:3, function(x, y) x * y, cores = 1, y = 2)
   expect_identical(in_process, .parallel_lapply(1:3, function(x, y) x * y, cores = 2, y = 2))
   expect_false(identical(run_sicr(40, cores = 2, seed = 1), two))
   expect_identical(RNGkind()[1], "Mersenne-Twister")
})

test_that("sicr gives the same result and seed for any number of cores", {
   set.seed(11)
   one_core <- with_random_seed(run_sicr(200, cores = 1))
   set.seed(11)
   two_cores <- with_random_seed(run_sicr(200, cores = 2))
   expect_identical(two_cores, one_core)
   with_options(list(sicr.parallel_type = "PSOCK"), {
      set.seed(11)
      expect_identical(with_random_seed(run_sicr(200, cores = 3)), one_core)
   })
})

test_that("sicr() is the mean of its n = 1 realisations", {
   n <- 5
   whole <- run_sicr(n, seed = 12345)
   single <- lapply(seq_len(n), function(r) run_sicr(1, seed = 12344 + r))
   mean_single <- Reduce(`+`, single) / n
   expect_equal(as.vector(whole), as.vector(mean_single), tolerance = 1e-12)
   # the seed is left where the last realisation leaves it
   set.seed(1)
   run_sicr(n, seed = 12345)
   seed_whole <- .Random.seed
   set.seed(1)
   run_sicr(1, seed = 12344 + n)
   expect_identical(seed_whole, .Random.seed)
})

test_that("sicr_series gives the same realisations and seed for any number of cores", {
   for (drop_ibnr_claims in c(TRUE, FALSE)) {
      set.seed(11)
      one_core <- with_random_seed(run_series(7, drop_ibnr_claims = drop_ibnr_claims))
      set.seed(11)
      two_cores <- with_random_seed(run_series(7, cores = 2,
                                               drop_ibnr_claims = drop_ibnr_claims))
      expect_identical(two_cores, one_core)
      with_options(list(sicr.parallel_type = "PSOCK"), {
         set.seed(11)
         expect_identical(with_random_seed(run_series(7, cores = 3,
                                                      drop_ibnr_claims = drop_ibnr_claims)),
                          one_core)
      })
   }
})

test_that("invalid cores stop", {
   for (cores in list(0, 1.5, NA, Inf, "a", c(1, 2))) {
      expect_error(run_sicr(2, cores = cores), "cores must be one whole number")
      expect_error(run_series(2, cores = cores), "cores must be one whole number")
   }
})

test_that("invalid seeds stop", {
   for (seed in list(NULL, 1.5, NA, Inf, "a", c(1, 2))) {
      expect_error(run_sicr(2, seed = seed), "seed must be one whole number")
      expect_error(run_series(2, seed = seed), "seed must be one whole number")
   }
   expect_error(run_sicr(2, seed = .Machine$integer.max), "seed must be between")
   expect_error(run_series(2, seed = .Machine$integer.max), "seed must be between")
   expect_error(run_sicr(1, seed = .Machine$integer.max + 1), "seed must be between")
   expect_error(run_sicr(1, seed = -.Machine$integer.max - 1), "seed must be between")
   expect_silent(run_sicr(1, seed = .Machine$integer.max))
})

test_that("the block sums do not depend on how the blocks are split", {
   block <- function(i) list(gross = matrix(sqrt(i) / 3), claim = NULL, gross_results = i)
   for (count in c(1L, 2L, 7L, 32L)) {
      whole <- .tree_sums(1L, count, c(1L, count), block)[[1]]
      expect_equal(whole$gross[1], sum(sqrt(seq_len(count)) / 3))
      expect_equal(whole$gross_results, seq_len(count))
      for (workers in 1:5) {
         parts <- lapply(.split_ranges(count, workers), function(range) .tree_sums(1L, count, range, block))
         expect_identical(.tree_total(1L, count, do.call(c, unname(parts))), whole)
      }
   }
   for (n in c(2, 5, 31, 127, 128, 1000)) {
      sizes <- .block_sizes(n, .parallel_block_count(n))
      expect_equal(sum(sizes), n)
      expect_true(all(sizes > 0))
   }
})

test_that("a lost worker is replaced by this process", {
   skip_on_os("windows")
   main <- Sys.getpid()
   for (type in c("FORK", "PSOCK")) {
      with_options(list(sicr.parallel_type = type), {
         kill <- function(x, main) if (x == 2 && Sys.getpid() != main) tools::pskill(Sys.getpid(), 9) else x
         expect_message(result <- .parallel_lapply(1:3, kill, cores = 3, main = main), "ended early")
         expect_identical(result, as.list(1:3))
         # an error only in the worker, and an error of the task itself
         worker_only <- function(x, main) if (x == 2 && Sys.getpid() != main) stop("memory") else x
         expect_identical(.parallel_lapply(1:3, worker_only, cores = 3, main = main), as.list(1:3))
         expect_error(.parallel_lapply(1:3, function(x) if (x == 2) stop("boom") else x, cores = 3), "boom")
      })
   }
})

test_that("safeguards lower the core count but not the result", {
   prepared <- do.call(.sicr_prepare, full_args)
   mock <- function(cores, memory, expr) {
      with_options(list(sicr.safeguards = TRUE, sicr.parallel_type = "FORK"),
                   with_mocked_bindings(expr, .available_cores = function() cores,
                                        .available_memory = function(swap = FALSE) memory, .package = "sicr"))
   }
   expect_identical(expect_silent(mock(8L, 1e5, .safe_workers(8L, prepared, 1000))), 8L)
   expect_message(two <- mock(2L, 1e5, .safe_workers(8L, prepared, 1000)), "2 instead of 8 cores")
   expect_identical(two, 2L)
   expect_message(few <- mock(8L, 800, .safe_workers(8L, prepared, 1000)), "800 MB memory free")
   expect_true(few > 1L && few < 8L)
   expect_message(one <- mock(8L, 100, .safe_workers(8L, prepared, 1000)), "using 1 instead of 8")
   expect_identical(one, 1L)
   expect_message(unknown <- mock(8L, NA_real_, .safe_workers(8L, prepared, 1000)), "unknown")
   expect_identical(unknown, 2L)
   # small n: no workers and no message
   expect_identical(expect_silent(mock(8L, 1e5, .safe_workers(8L, prepared, 5))), 1L)

   expect_message(low <- mock(8L, 100, run_sicr(100, cores = 4)), "the results are the same")
   expect_identical(low, run_sicr(100, cores = 2))
   expect_message(low <- mock(1L, 1e5, run_series(100, cores = 4)), "the results are the same")
   expect_identical(low, run_series(100, cores = 1))
})

test_that("sicr_series stops if its result cannot fit into memory", {
   skip_if_not(file.exists("/proc/meminfo"))
   with_options(list(sicr.safeguards = TRUE), {
      expect_error(run_series(1e7), "needs .* GB")
      expect_silent(.check_series_memory(2, 10))
   })
   expect_silent(.check_series_memory(1e9, 10))
   # memory that is only free after R has collected removed objects
   reads <- 0
   with_options(list(sicr.safeguards = TRUE), with_mocked_bindings(
      expect_silent(.check_series_memory(2000, 10)),
      .available_memory = function(swap = FALSE) {reads <<- reads + 1; if (reads == 1) 1500 else 3000},
      .package = "sicr"))
   expect_equal(reads, 2)
})

test_that("free memory in a control group includes file cache and allowed swap", {
   mb <- 1024^2
   group <- function(...) {
      dir <- tempfile()
      dir.create(dir)
      files <- list(...)
      for (name in names(files)) {writeLines(as.character(files[[name]]), file.path(dir, name))}
      dir
   }
   stat <- c(paste("inactive_file", 100 * mb), paste("active_file", 500 * mb))
   version2 <- group(memory.max = 1000 * mb, memory.current = 900 * mb, memory.stat = stat,
                     memory.swap.max = 300 * mb, memory.swap.current = 100 * mb)
   expect_equal(.group_free_memory(version2), 700)
   expect_equal(.group_free_memory(version2, swap = 1000), 900)
   expect_equal(.group_free_memory(version2, swap = 50), 750)
   version1 <- group(memory.limit_in_bytes = 1000 * mb, memory.usage_in_bytes = 900 * mb,
                     memory.memsw.limit_in_bytes = 1000 * mb, memory.memsw.usage_in_bytes = 900 * mb,
                     memory.stat = c(stat, paste("total_active_file", 600 * mb)))
   expect_equal(.group_free_memory(version1, swap = 1000), 800)
   expect_identical(.group_free_memory(group(memory.max = "max", memory.current = 1)), NA_real_)
})

test_that("limits of control groups are read", {
   root <- tempfile()
   on.exit(unlink(root, recursive = TRUE))
   self <- file.path(root, "self")
   dir.create(file.path(root, "memory", "a", "b"), recursive = TRUE)
   writeLines(c("4:memory:/a/b", "1:cpu,cpuacct:/", "0::/"), self)
   expect_identical(.cgroup_dirs("memory", root, self),
                    c(file.path(root, "memory", c("a/b", "a")), file.path(root, "memory"), root))
   writeLines("0::/missing", self)
   expect_identical(.cgroup_dirs("memory", root, self), root)
   writeLines("max 100000", file.path(root, "limit"))
   expect_identical(.read_number(file.path(root, "limit")), NA_real_)
   expect_identical(.cgroup_dirs("memory", root, file.path(root, "none")), character())
})

options(sicr.safeguards = NULL)
