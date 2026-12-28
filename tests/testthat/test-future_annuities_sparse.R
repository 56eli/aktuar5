test_that("sparse future annuities match the detailed full-matrix path", {
   extended_claims_data <- prepare_data(claims_data = claims_data_xmpl,
                                        indices = indices_xmpl,
                                        threshold = 400000,
                                        first_orig_year = 1989,
                                        last_orig_year = 2023,
                                        expected_year_of_growing_large = 3,
                                        reserve_classes = c(1, 200001, 400001, 700001, 1400001),
                                        pool_of_annuities = pool_of_annuities_xmpl)
   pools <- generate_pools(extended_claims_data = extended_claims_data,
                           reserve_classes = c(1, 200001, 400001, 700001, 1400001),
                           years_for_pools = 2014:2023,
                           start_of_tail = 17,
                           end_of_tail = 50,
                           lower_outlier_limit = -Inf,
                           upper_outlier_limit = Inf,
                           pool_of_annuities = pool_of_annuities_xmpl)
   large_claims_list <- generate_claims_list(extended_claims_data = extended_claims_data,
                                             first_orig_year = 1989,
                                             last_orig_year = 2023)
   history <- generate_history_per_claim(data = extended_claims_data,
                                         column = "Cl_payment_cal",
                                         first_orig_year = 1989,
                                         last_orig_year = 2023)
   full_args <- list(
      large_claims_list = large_claims_list,
      first_orig_year = 1989,
      last_orig_year = 2023,
      pools = pools,
      indices = indices_xmpl,
      history = history,
      exposure = exposure_xmpl,
      years_for_ibnr_pools = 2014:2023,
      active_annuities = active_annuities_xmpl,
      age_shift = age_shift_xmpl,
      mortality = mortality_xmpl,
      reinsurance = reinsurance_xmpl
   )
   no_reinsurance_args <- full_args
   no_reinsurance_args$reinsurance <- NULL

   call_sicr <- function(args, n, seed, detailed) {
      set.seed(999)
      value <- do.call(sicr, c(args, list(n = n, seed = seed,
                                          progress = FALSE, summary = FALSE,
                                          detailed_export = detailed)))
      list(value = value, seed = .Random.seed)
   }

   for (args in list(full_args, no_reinsurance_args)) {
      for (n in c(1L, 3L)) {
         sparse <- call_sicr(args, n, 12345, FALSE)
         detailed <- call_sicr(args, n, 12345, TRUE)
         label <- paste("reinsurance =", !is.null(args$reinsurance), "n =", n)
         expect_identical(sparse$value[,,1:7, drop = FALSE],
                          detailed$value[,,1:7, drop = FALSE],
                          info = label)
         expect_identical(sparse$seed, detailed$seed, info = label)
         expect_identical(attr(sparse$value, "ibnr_list"),
                          attr(detailed$value, "ibnr_list"),
                          info = label)
      }
   }

   set.seed(999)
   series <- do.call(sicr_series,
                     c(full_args, list(n = 3L,
                                       columns = "Future_annuities_payments",
                                       seed = 12345, progress = FALSE)))
   series_seed <- .Random.seed
   reference_seed <- NULL
   for (r in 1:3) {
      detailed <- call_sicr(full_args, 1L, 12344L + r, TRUE)
      expect_identical(series[, , r],
                       detailed$value[seq_len(nrow(series)), , 5],
                       info = paste("series realisation", r))
      reference_seed <- detailed$seed
   }
   expect_identical(series_seed, reference_seed)

   # an annuity that starts after year 121 does not fit into the 250 years
   long_tail <- full_args
   long_tail$pools <- generate_pools(extended_claims_data = extended_claims_data,
                                     reserve_classes = c(1, 200001, 400001, 700001, 1400001),
                                     years_for_pools = 2014:2023,
                                     start_of_tail = 17,
                                     end_of_tail = 200,
                                     lower_outlier_limit = -Inf,
                                     upper_outlier_limit = Inf,
                                     pool_of_annuities = pool_of_annuities_xmpl)
   for (detailed in c(FALSE, TRUE)) {
      expect_error(call_sicr(long_tail, 1L, 12345, detailed), "must end within 250 years")
   }
})
