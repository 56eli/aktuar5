# Golden hashes (.golden_md5, helper-golden.R) come from main 09b8a7c with the same calls. The series hash
# is taken from .golden_canonical() of the same result, because R 4.6 orders the attributes differently.
test_that("restricted layer sums keep results and seeds bit-identical", {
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
   no_active_args <- full_args
   no_active_args$active_annuities <- NULL

   call_sicr <- function(args, n) {
      set.seed(999)
      output <- do.call(sicr, c(args, list(n = n, seed = 12345,
                                           progress = FALSE, summary = FALSE)))
      list(output = golden_hash(output), seed = .golden_md5(.Random.seed))
   }

   golden <- list(
      full_n1 = c("662416d64b9bb7c95d3acfe166d8c5c3",
                  "a511dd5df188a5c124ff634d09ec1c83"),
      full_n3 = c("6c03ba217cf5e4c00f673723a4c46ecb",
                  "63c432570f4fc30fd8f005972e906ad3"),
      no_reinsurance_n1 = c("dee2fdd5fbef629daf583c97c4553d78",
                            "a511dd5df188a5c124ff634d09ec1c83"),
      no_reinsurance_n3 = c("efe3faad002f9511b331890a8b6df98b",
                            "63c432570f4fc30fd8f005972e906ad3"),
      no_active_n1 = c("3089bd1fe2c01140c90198ade403927b",
                       "4b30cddcd894357e6b9d11304fb060c0")
   )
   cases <- list(
      full_n1 = call_sicr(full_args, 1L),
      full_n3 = call_sicr(full_args, 3L),
      no_reinsurance_n1 = call_sicr(no_reinsurance_args, 1L),
      no_reinsurance_n3 = call_sicr(no_reinsurance_args, 3L),
      no_active_n1 = call_sicr(no_active_args, 1L)
   )
   for (label in names(cases)) {
      expect_identical(cases[[label]]$output, golden[[label]][[1]],
                       info = paste(label, "output"))
      expect_identical(cases[[label]]$seed, golden[[label]][[2]],
                       info = paste(label, "seed"))
   }

   set.seed(999)
   series <- do.call(sicr_series,
                     c(full_args, list(n = 3L,
                                       columns = c("Gross_sum",
                                                   "Active_annuities_payments",
                                                   "Future_annuities_payments"),
                                       seed = 12345, progress = FALSE)))
   expect_identical(golden_hash(.golden_canonical(series)[[1]]), "c1ebb14e7ca584584f3573a1c18b2c8e",
                    info = "series_n3 output")
   expect_identical(.golden_md5(.Random.seed), "65983e54ad95cb788a2d9ef623ae8a8a",
                    info = "series_n3 seed")

   set.seed(999)
   output <- do.call(sicr, c(full_args, list(n = 1L, seed = 12345,
                                             progress = FALSE, summary = FALSE)))
   claims <- seq_len(nrow(large_claims_list))
   expect_identical(
      output[claims, , "Gross_sum"],
      output[claims, , "Claim_payments"] +
         output[claims, , "Active_annuities_payments"] +
         output[claims, , "Future_annuities_payments"],
      info = "gross = claim + active + future")
})
