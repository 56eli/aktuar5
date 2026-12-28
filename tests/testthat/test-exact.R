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

test_that("exact expected values agree with the simulation", {
   prepared <- do.call(.sicr_prepare, full_args)
   exact <- .exact_means(prepared)
   plan <- list(needs_xl = FALSE, detailed_export = FALSE, setup = .sicr_block_setup(prepared))
   set.seed(1)
   runs <- replicate(40, {
      block <- .sicr_sample_block(prepared, 20, plan, FALSE, NULL)
      vapply(block[c("claim", "active", "future", "ibnr")], function(x) sum(x) / 20, numeric(1))
   })
   for (layer in rownames(runs)) {
      expect_lt(abs(mean(runs[layer, ]) - sum(exact[[layer]])), 4 * sd(runs[layer, ]) / sqrt(40))
   }
   expect_equal(exact$gross, exact$claim + exact$active + exact$future)
   expect_identical(dim(exact$ibnr), c(prepared$ibnr_count, 250L))
})

test_that("exact values equal the simulation if nothing is random", {
   # one row per pool: every draw has the same result
   one_row <- pools
   one_row[[1]] <- lapply(pools[[1]], function(class) lapply(class, function(pool) pool[1, ]))
   one_row[[2]] <- lapply(pools[[2]], function(pool) pool[1, ])
   attributes(one_row) <- attributes(pools)
   args <- full_args
   args$pools <- one_row
   args[c("active_annuities", "age_shift", "mortality")] <- NULL
   simulated <- do.call(sicr, c(args, list(n = 1, progress = FALSE, summary = FALSE)))
   exact <- do.call(sicr, c(args, list(n = 1, progress = FALSE, summary = FALSE, exact = TRUE)))
   known <- seq_len(nrow(args$large_claims_list))
   expect_equal(exact[known, , ], simulated[known, , ], tolerance = 1e-12)
})

test_that("sicr(exact = TRUE) has the format of sicr() and does not depend on seed or n except for xl", {
   simulated <- run_sicr(20)
   exact <- run_sicr(20, exact = TRUE)
   expect_identical(attributes(exact), attributes(simulated))
   other <- run_sicr(3, exact = TRUE, seed = 7)
   layers <- setdiff(dimnames(exact)[[3]], c("Reinsurance_sum", "Reinsurance_xl"))
   expect_identical(other[, , layers], exact[, , layers])
   expect_false(identical(other[, , "Reinsurance_xl"], exact[, , "Reinsurance_xl"]))
   expect_equal(exact[, , "Reinsurance_sum"], exact[, , "Reinsurance_xl"] + exact[, , "Reinsurance_quota_share"])
   expect_true(all(is.finite(exact)))

   # the xl share is that of the simulation, times one factor per claim
   xl <- rowSums(simulated[, , "Reinsurance_xl"])
   factor <- rowSums(exact[, , "Reinsurance_xl"]) / xl
   paid <- which(xl > 0)
   expect_equal(exact[paid, , "Reinsurance_xl"], simulated[paid, , "Reinsurance_xl"] * factor[paid])

   # detailed layers are still simulated
   expect_identical(run_sicr(3, exact = TRUE, detailed_export = TRUE)[, , 8:15],
                    run_sicr(3, detailed_export = TRUE)[, , 8:15])
   expect_error(run_sicr(3, exact = NA), "exact must be TRUE or FALSE")
})

test_that("sicr(exact = TRUE) does not depend on the number of cores", {
   # 40 realisations are 32 blocks of one or two, which must fill all groups of the correction
   two <- run_sicr(40, exact = TRUE, cores = 2)
   expect_identical(run_sicr(40, exact = TRUE, cores = 3), two)
   expect_false(identical(two[, , "Reinsurance_xl"], run_sicr(40, cores = 2)[, , "Reinsurance_xl"]))
})

test_that("sicr(exact = TRUE) simulates nothing without xl reinsurance", {
   args <- full_args
   args$reinsurance <- NULL
   local_mocked_bindings(.sicr_sample_block = function(...) stop("simulated"))
   result <- do.call(sicr, c(args, list(n = 1000, progress = FALSE, summary = FALSE, exact = TRUE)))
   means <- .exact_means(do.call(.sicr_prepare, args))
   expect_equal(sum(result[, , "Gross_sum"]), sum(means$gross) + sum(means$ibnr))
   expect_output(do.call(sicr, c(args, list(n = 1, progress = FALSE, exact = TRUE))), "(exact)", fixed = TRUE)
})

test_that(".xl_correction is unbiased and gives a fitting standard error", {
   # xl = excess over 1.5 of an exponential payment with mean 1, expected value exp(-1.5)
   one_run <- function(n) {
      gross <- rexp(n)
      xl <- pmax(gross - 1.5, 0)
      group <- (seq_len(n) - 1) %% 10 + 1
      sums <- rowsum(cbind(gross, xl, gross * xl, gross^2), group)
      result <- .xl_correction(matrix(as.vector(t(sums)), nrow = 1), tabulate(group, 10), 1)
      c(corrected = mean(xl) * result$factor, simulated = mean(xl), error = result$standard_error)
   }
   set.seed(1)
   runs <- replicate(2000, one_run(50))
   spread <- apply(runs, 1, sd)
   expect_lt(abs(mean(runs["corrected", ]) - exp(-1.5)), 3.5 * spread["corrected"] / sqrt(2000))
   expect_lt(spread["corrected"], 0.75 * spread["simulated"])
   expect_equal(sqrt(mean(runs["error", ]^2)), unname(spread["corrected"]), tolerance = 0.1)

   # no correction without a second realisation or without random gross payments
   expect_identical(.xl_correction(matrix(c(3, 1, 3, 9, rep(0, 36)), 1), c(1, rep(0, 9)), 2)$factor, 1)
   constant <- .xl_correction(matrix(rep(c(2, 1, 2, 4), 10), 1), rep(1, 10), 2)
   expect_identical(constant$factor, 1)
})
