# Gemeinsame Beispieldaten und Szenarien fuer die Messskripte in exact/ und multicore/.
# Wird per source() geladen, nachdem library(sicr) aus der gewuenschten Bibliothek geladen wurde.
reserve_classes <- c(1, 200001, 400001, 700001, 1400001)
make_prepared <- function(claims_data, annuities) {
   prepare_data(claims_data = claims_data,
                indices = indices_xmpl,
                threshold = 400000,
                first_orig_year = 1989,
                last_orig_year = 2023,
                expected_year_of_growing_large = 3,
                reserve_classes = reserve_classes,
                pool_of_annuities = annuities)
}
make_pools <- function(extended_claims_data, annuities) {
   generate_pools(extended_claims_data = extended_claims_data,
                  reserve_classes = reserve_classes,
                  years_for_pools = 2014:2023,
                  start_of_tail = 17,
                  end_of_tail = 50,
                  lower_outlier_limit = -Inf,
                  upper_outlier_limit = Inf,
                  pool_of_annuities = annuities)
}
make_indexed <- function(claims_data) {
   add_indexed_columns(
      add_columns(add_missing_years(
         reduce_data(claims_data, indices_xmpl, 400000), 2023)),
      indices_xmpl)
}

extended_claims_data <- make_prepared(claims_data_xmpl,
                                      pool_of_annuities_xmpl)
extended_minimal_data <- make_prepared(minimal_claims_data_xmpl,
                                       minimal_pool_of_annuities_xmpl)
pools <- make_pools(extended_claims_data, pool_of_annuities_xmpl)
pools_minimal <- make_pools(extended_minimal_data,
                            minimal_pool_of_annuities_xmpl)
large_claims_list <- generate_claims_list(extended_claims_data, 1989, 2023)
large_claims_list_minimal <- generate_claims_list(extended_minimal_data,
                                                  1989, 2023)
history <- generate_history_per_claim(extended_claims_data,
                                      "Cl_payment_cal", 1989, 2023)
indexed_full <- make_indexed(claims_data_xmpl)
indexed_minimal <- make_indexed(minimal_claims_data_xmpl)
filtered_full <- filter_large_claims(indexed_full, 400000, 1989, 3)
filtered_minimal <- filter_large_claims(indexed_minimal, 400000, 1989, 3)
classified_full <- add_classes(filtered_full, reserve_classes)
classified_minimal <- add_classes(filtered_minimal, reserve_classes)

full_args <- list(
   large_claims_list = large_claims_list, first_orig_year = 1989,
   last_orig_year = 2023, pools = pools, indices = indices_xmpl,
   history = history, exposure = exposure_xmpl,
   years_for_ibnr_pools = 2014:2023,
   active_annuities = active_annuities_xmpl, age_shift = age_shift_xmpl,
   mortality = mortality_xmpl, reinsurance = reinsurance_xmpl)
minimal_args <- list(
   large_claims_list = large_claims_list, first_orig_year = 1989,
   last_orig_year = 2023, pools = pools, indices = indices_xmpl,
   history = history)
noann_args <- full_args
noann_args$active_annuities <- NULL
noann_args$age_shift <- NULL
noann_args$mortality <- NULL

payments_active <- generate_annuity_payments(active_annuities_xmpl, 2023)
payments_pool_future <- generate_annuity_payments(pool_of_annuities_xmpl,
                                                  2023,
                                                  indices = indices_xmpl,
                                                  future_annuities = TRUE)
probs_active <- generate_annuity_probabilities(active_annuities_xmpl,
                                               mortality_xmpl,
                                               age_shift_xmpl)
set.seed(12345)
rolled_random <- roll_out_annuity(payments_active, probs_active,
                                  stop.at = "random_death_year")
future_payments <- matrix(0, nrow = NROW(history), ncol = 250)
future_payments[10, 1:10] <- 1e6
detail_columns <- c("Claim_payments", "Reserve_class", "Dev_year",
                    "Future_annuities_index1", "Future_annuities_index2",
                    "Future_annuities_index3", "Future_annuities_index4",
                    "Future_annuities_index5", "Random_sampling_index")

call_sicr <- function(args, n, seed, detailed = FALSE) {
   sicr(n = n,
        large_claims_list = args$large_claims_list,
        first_orig_year = args$first_orig_year,
        last_orig_year = args$last_orig_year,
        pools = args$pools,
        indices = args$indices,
        history = args$history,
        exposure = args$exposure,
        years_for_ibnr_pools = args$years_for_ibnr_pools,
        active_annuities = args$active_annuities,
        age_shift = args$age_shift,
        mortality = args$mortality,
        reinsurance = args$reinsurance,
        seed = seed, progress = isTRUE(getOption("bench.progress")), summary = FALSE,
        detailed_export = detailed)
}
call_series <- function(args, n, seed, columns = c("Claim_payments")) {
   sicr_series(n = n,
               columns = columns,
               large_claims_list = args$large_claims_list,
               first_orig_year = args$first_orig_year,
               last_orig_year = args$last_orig_year,
               pools = args$pools,
               indices = args$indices,
               history = args$history,
               exposure = args$exposure,
               years_for_ibnr_pools = args$years_for_ibnr_pools,
               active_annuities = args$active_annuities,
               age_shift = args$age_shift,
               mortality = args$mortality,
               reinsurance = args$reinsurance,
               seed = seed, progress = isTRUE(getOption("bench.progress")))
}

# Szenarien bei n = 200 (Issue #18); Detail- und Serienfaelle kleiner,
# weil sie je Realisierung mehr Arbeit oder einen eigenen Aufruf kosten.
minimal_small_args <- minimal_args
minimal_small_args$large_claims_list <- large_claims_list_minimal
minimal_small_args$pools <- pools_minimal
# history of the same claims, sicr() stops if a claim is missing in it
minimal_small_args$history <- generate_history_per_claim(extended_minimal_data,
                                                         "Cl_payment_cal", 1989, 2023)
scenarios <- list(
   sicr_full_n200 = function() call_sicr(full_args, 200, 12345),
   sicr_full_n200_seed42 = function() call_sicr(full_args, 200, 42),
   sicr_noann_n200 = function() call_sicr(noann_args, 200, 12345),
   sicr_minimal_n200 = function() call_sicr(minimal_args, 200, 12345),
   sicr_minimaldata_n200 = function() call_sicr(minimal_small_args, 200, 12345),
   sicr_full_n50_detailed = function() call_sicr(full_args, 50, 12345, detailed = TRUE),
   sicr_series_full_n50 = function() call_series(full_args, 50, 12345),
   sicr_series_full_n20_detail = function() call_series(full_args, 20, 12345, columns = detail_columns)
)
