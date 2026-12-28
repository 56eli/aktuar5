# The expected values are built from the inputs with rowsum(), not with the functions of the package.

years <- 1989:2023
reserve_classes <- c(1, 200001, 400001, 700001, 1400001)
extended <- prepare_data(claims_data_xmpl, indices_xmpl, 400000, 1989, 2023, 3, reserve_classes,
                         pool_of_annuities_xmpl)
claims_list <- generate_claims_list(extended, 1989, 2023)
pools <- generate_pools(extended, reserve_classes, 2014:2023, 17, 50,
                        pool_of_annuities = pool_of_annuities_xmpl)
history <- generate_history_per_claim(extended, "Cl_payment_cal", 1989, 2023) +
   generate_history_per_claim(extended, "An_payment_cal", 1989, 2023)
sim <- sicr(n = 3, large_claims_list = claims_list, first_orig_year = 1989, last_orig_year = 2023,
            pools = pools, indices = indices_xmpl, history = history, exposure = exposure_xmpl,
            years_for_ibnr_pools = 2014:2023, active_annuities = active_annuities_xmpl,
            age_shift = age_shift_xmpl, mortality = mortality_xmpl, reinsurance = reinsurance_xmpl,
            progress = FALSE, summary = FALSE)
known <- seq_len(nrow(claims_list))
ibnr_years <- attr(sim, "ibnr_list")$Origin_year

aggregate <- function(sim_result = sim, large = claims_list, hist = history, reinsurance = reinsurance_xmpl) {
   aggregate_large_claims_results(sim_result, large, extended, hist, reinsurance, indices_xmpl, 1989, 2023)
}
# sums the rows of a matrix per origin year, years without a row are 0
per_origin_year <- function(values, origin_years) {
   result <- matrix(0, length(years), ncol(values))
   sums <- rowsum(unname(values), origin_years)
   result[match(rownames(sums), years), ] <- sums
   result
}
# historic triangle of one column, only years in which the claim was large
triangle <- function(column) {
   data <- extended[extended$Dev_year_since_large >= 1 & extended$Origin_year %in% years &
                       extended$Calendar_year %in% years, ]
   unname(unclass(tapply(data[[column]], list(factor(data$Origin_year, years), factor(data$Calendar_year, years)),
                         sum, default = 0)))
}
values_of <- function(x) matrix(as.vector(x), nrow(x)) # without names and table class
past <- function(x) values_of(x[, seq_along(years)])
future <- function(x) values_of(x[, -seq_along(years)])
result <- aggregate()

test_that("all results have one row per origin year and one column per calendar year", {
   expect_named(result, c("large_claims_payments", "large_claims_reserved", "large_known_annuities_payments",
                          "large_annuities_reserved", "large_future_annuities_payments", "large_ibnr_payments",
                          "large_ceded_xl_payments", "large_ceded_quota_payments"))
   for (name in names(result)) {
      calendar_years <- if (endsWith(name, "reserved")) years else 1989:2273
      expect_identical(unname(dimnames(result[[name]])), list(as.character(years), as.character(calendar_years)), info = name)
   }
})

test_that("the historic part is the sum of the claims data", {
   expect_equal(past(result$large_claims_payments), triangle("Cl_payment_cal"))
   expect_equal(past(result$large_known_annuities_payments), triangle("An_payment_cal"))
   expect_equal(values_of(result$large_claims_reserved), triangle("Cl_reserve"))
   expect_equal(values_of(result$large_annuities_reserved), triangle("An_reserve"))
   expect_true(all(past(result$large_future_annuities_payments) == 0))
   expect_true(all(past(result$large_ibnr_payments) == 0))
})

test_that("each predicted part is the sum of its simulation layer", {
   layers <- c(large_claims_payments = "Claim_payments",
               large_known_annuities_payments = "Active_annuities_payments",
               large_future_annuities_payments = "Future_annuities_payments",
               large_ceded_xl_payments = "Reinsurance_xl")
   for (name in names(layers)) {
      values <- sim[known, , layers[[name]]]
      expect_gt(sum(abs(values)), 0) # otherwise the comparison would show nothing
      expect_equal(future(result[[name]]), per_origin_year(values, claims_list$Origin_year), info = name)
   }
   expect_gt(length(ibnr_years), 0)
   expect_equal(future(result$large_ibnr_payments), per_origin_year(sim[-known, , "Gross_sum"], ibnr_years))
})

test_that("the ceded parts agree with xl_cashflow and the quota share layer", {
   xl_history <- xl_cashflow(matrix(0, nrow(claims_list), 250), claims_list, history, reinsurance_xmpl,
                             indices_xmpl, output = "history")
   expect_gt(sum(abs(xl_history)), 0)
   expect_equal(past(result$large_ceded_xl_payments), per_origin_year(xl_history, claims_list$Origin_year))
   expect_equal(future(result$large_ceded_quota_payments),
                per_origin_year(sim[, , "Reinsurance_quota_share"], c(claims_list$Origin_year, ibnr_years)))
})

test_that("without reinsurance the ceded parts are 0 and the others unchanged", {
   net <- aggregate(reinsurance = NULL)
   ceded <- c("large_ceded_xl_payments", "large_ceded_quota_payments")
   for (name in ceded) {
      expect_identical(dimnames(net[[name]]), dimnames(result[[name]]))
      expect_true(all(net[[name]] == 0))
   }
   expect_identical(net[setdiff(names(net), ceded)], result[setdiff(names(result), ceded)])
})

test_that("a simulation without ibnr claims gives ibnr payments of 0", {
   no_ibnr <- sim[known, , ]
   attr(no_ibnr, "ibnr_list") <- attr(sim, "ibnr_list")[0, ]
   without <- aggregate(no_ibnr)
   expect_identical(dimnames(without$large_ibnr_payments), dimnames(result$large_ibnr_payments))
   expect_true(all(without$large_ibnr_payments == 0))
   expect_identical(without$large_claims_payments, result$large_claims_payments)
})

test_that("a single known claim and a single ibnr claim work", {
   claim <- which(sim[known, 1, "Claim_payments"] > 0)[1]
   single <- sim[c(claim, nrow(claims_list) + 1), , ]
   attr(single, "ibnr_list") <- attr(sim, "ibnr_list")[1, ]
   one <- aggregate(single, claims_list[claim, ], history[claim, , drop = FALSE])
   expect_equal(future(one$large_claims_payments),
                per_origin_year(rbind(single[1, , "Claim_payments"]), claims_list$Origin_year[claim]))
   expect_equal(future(one$large_ibnr_payments), per_origin_year(rbind(single[2, , "Gross_sum"]), ibnr_years[1]))
})
