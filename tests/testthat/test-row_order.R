# Rows are matched by origin year or claim id: the order of the rows must not change any result.

reserve_classes <- c(1, 200001, 400001, 700001, 1400001)
extended <- prepare_data(claims_data_xmpl, indices_xmpl, 400000, 1989, 2023, 3, reserve_classes,
                         pool_of_annuities_xmpl)
claims_list <- generate_claims_list(extended, 1989, 2023)
pools <- generate_pools(extended, reserve_classes, 2014:2023, 17, 50,
                        pool_of_annuities = pool_of_annuities_xmpl)
history <- generate_history_per_claim(extended, "Cl_payment_cal", 1989, 2023)

run <- function(n = 2, hist = history, exposure = exposure_xmpl, reinsurance = reinsurance_xmpl, fun = sicr, ...) {
   fun(n = n, large_claims_list = claims_list, first_orig_year = 1989, last_orig_year = 2023, pools = pools,
       indices = indices_xmpl, history = hist, exposure = exposure, years_for_ibnr_pools = 2014:2023,
       reinsurance = reinsurance, progress = FALSE, ...)
}
reversed <- function(x) x[nrow(x):1, , drop = FALSE]
base <- run(summary = FALSE)

test_that("the quota share is applied per origin year in the aggregation of large claims", {
   aggregate <- function(reinsurance, hist = history) {
      aggregate_large_claims_results(base, claims_list, extended, hist, reinsurance, indices_xmpl, 1989, 2023)
   }
   expected <- aggregate(reinsurance_xmpl)
   gross <- expected$large_claims_payments + expected$large_known_annuities_payments +
      expected$large_future_annuities_payments + expected$large_ibnr_payments
   expect_equal(rowSums(expected$large_ceded_quota_payments),
                rowSums(gross) * reinsurance_xmpl$Quota_share[match(1989:2023, reinsurance_xmpl$Origin_year)])
   expect_identical(aggregate(reversed(reinsurance_xmpl)), expected)
   expect_identical(aggregate(reinsurance_xmpl, reversed(history)), expected)
   expect_error(aggregate(reinsurance_xmpl[-3, ]), "No row in dataframe reinsurance for origin year 1991")
})

test_that("the order of exposure and additional years do not change the ibnr claims", {
   ibnr <- function(exposure) prepare_ibnr(claims_list, 1989, 2023, exposure, 2014:2023)
   expected <- ibnr(exposure_xmpl)
   more_years <- rbind(data.frame(Origin_year = c(2024, 1988), Exposure = 1e6),
                       exposure_xmpl[, c("Origin_year", "Exposure")])
   expect_identical(ibnr(reversed(exposure_xmpl)), expected)
   expect_identical(ibnr(more_years), expected)
   expect_error(ibnr(exposure_xmpl[-2, ]), "No row in dataframe exposure for origin year 1990")

   model <- get_additive_ibnr_model(claims_list, 1989, 2023, exposure_xmpl, 2014:2023)
   expect_identical(get_expected_ibnr_numbers(model, reversed(exposure_xmpl)),
                    get_expected_ibnr_numbers(model, exposure_xmpl))
})

test_that("sicr and sicr_series do not depend on the row order of their inputs", {
   for (inputs in list(list(hist = reversed(history)),
                       list(exposure = reversed(exposure_xmpl)),
                       list(reinsurance = reversed(reinsurance_xmpl)))) {
      result <- do.call(run, c(inputs, summary = FALSE))
      expect_identical(result, base)
   }
   series <- function(hist) run(hist = hist, fun = sicr_series, columns = "Reinsurance_sum", drop_ibnr_claims = FALSE)
   expect_identical(series(reversed(history)), series(history))
})

test_that("history is matched by claim id, or by position without rownames", {
   align <- sicr:::.align_history
   ids <- data.frame(Claim_id = c("a", "b"))
   hist <- matrix(1:6, 3, dimnames = list(c("c", "b", "a"), 2022:2023))
   expect_identical(align(hist, ids), hist[c("a", "b"), ])
   expect_identical(align(unname(hist[2:3, ]), ids), unname(hist[2:3, ]))
   labelled <- matrix(1:4, 2, dimnames = list(c("r1", "r2"), 2022:2023))
   expect_identical(align(labelled, ids), labelled)
   expect_null(align(NULL, ids))
   expect_error(align(hist[1:2, ], ids), "No row in history for claim a")
   expect_error(align(hist[c(2, 3, 3), ], ids), "more than once in history")
   expect_error(align(unname(hist), ids), "one row per claim")
})

test_that("sicr and sicr_series reject n that is no whole number from 1 on", {
   for (n in list(0, 2.5, -1, NA_real_, Inf, "2", c(1, 2))) {
      expect_error(run(n = n), "n must be a whole number of at least 1")
      expect_error(run(n = n, fun = sicr_series), "n must be a whole number of at least 1")
   }
})

test_that("sicr reports an invalid exposure as such", {
   capture.output({
      expect_error(run(exposure = data.frame(Origin_year = 1989:2023)), "Dataframe exposure is not valid")
      expect_error(run(exposure = data.frame(Origin_year = 1989:2023, Exposure = "a")),
                   "Dataframe exposure is not valid")
   })
})
