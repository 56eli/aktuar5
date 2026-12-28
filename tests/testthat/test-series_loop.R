# The old sicr_series() loop, kept inline so the single-call series mode is
# checked against the per-realisation implementation it replaces.
old_series_layer_sum <- function(x, max_index, columns) {
   d <- dim(x)
   dn <- dimnames(x)
   layer <- if (is.character(columns) && length(columns) == 1L) match(columns, dn[[3]]) else NA
   if (length(d) != 3L || is.na(layer) || !is.double(x) || max_index > d[1] || max_index < 1) {
      return(rowSums(x[1:max_index, , columns, drop = FALSE], dims = 2))
   }
   cells <- d[1] * d[2]
   acc <- x[(layer - 1) * cells + seq_len(cells)] + 0
   dim(acc) <- d[1:2]
   if (max_index < d[1]) acc <- acc[seq_len(max_index), , drop = FALSE]
   dimnames(acc) <- if (is.null(dn)) NULL else list(dn[[1]][seq_len(max_index)], dn[[2]])
   acc
}

old_sicr_series <- function(n,
                            columns = c("Claim_payments"),
                            drop_ibnr_claims = TRUE,
                            large_claims_list,
                            first_orig_year,
                            last_orig_year,
                            pools,
                            indices,
                            history,
                            exposure = NULL,
                            years_for_ibnr_pools = NULL,
                            active_annuities = NULL,
                            age_shift = NULL,
                            mortality = NULL,
                            reinsurance = NULL,
                            seed = 12345,
                            progress = TRUE) {
   valid_column_names <- c("Gross_sum",
                           "Reinsurance_sum",
                           "Claim_payments",
                           "Active_annuities_payments",
                           "Future_annuities_payments",
                           "Reinsurance_xl",
                           "Reinsurance_quota_share",
                           "Reserve_class",
                           "Dev_year",
                           "Future_annuities_index1",
                           "Future_annuities_index2",
                           "Future_annuities_index3",
                           "Future_annuities_index4",
                           "Future_annuities_index5",
                           "Random_sampling_index")
   if (!all(columns %in% valid_column_names)) {
      stop("Invalid entry in columns, see sicr function help to find the names of the output matrices")
   }
   detailed_column_names <- c("Reserve_class",
                              "Dev_year",
                              "Future_annuities_index1",
                              "Future_annuities_index2",
                              "Future_annuities_index3",
                              "Future_annuities_index4",
                              "Future_annuities_index5",
                              "Random_sampling_index")
   needs_detailed_export <- any(columns %in% detailed_column_names)
   series_condition_call <- quote(
      sicr(n = 1,
           large_claims_list = large_claims_list,
           first_orig_year = first_orig_year,
           last_orig_year = last_orig_year,
           pools = pools,
           indices = indices,
           history = history,
           exposure = exposure,
           years_for_ibnr_pools = years_for_ibnr_pools,
           active_annuities = active_annuities,
           age_shift = age_shift,
           mortality = mortality,
           reinsurance = reinsurance,
           seed = seed - 1 + realisation,
           progress = FALSE,
           summary = FALSE,
           detailed_export = TRUE)
   )
   prepared <- sicr:::.sicr_prepare(
      large_claims_list = large_claims_list,
      first_orig_year = first_orig_year,
      last_orig_year = last_orig_year,
      pools = pools,
      indices = indices,
      history = history,
      exposure = exposure,
      years_for_ibnr_pools = years_for_ibnr_pools,
      active_annuities = active_annuities,
      age_shift = age_shift,
      mortality = mortality,
      reinsurance = reinsurance,
      condition_call = series_condition_call
   )
   result <- NULL
   start_time <- Sys.time()
   progress_shown_at <- -Inf
   iteration <- 0L
   for (realisation in 1:n) {
      iteration <- iteration + 1L
      if (iteration > 1L && length(prepared$warning_conditions) > 0L) {
         for (warning_condition in prepared$warning_conditions) {
            warning(warning_condition)
         }
      }
      if (progress && .progress_due(realisation, n, progress_shown_at)) {
         progress_shown_at <- as.numeric(Sys.time())
         duration <- Sys.time() - start_time
         cat("\r", " ", realisation, " of ", n, " (", realisation/n * 100, "%", ")",
             " --- remaining time approx. ",
             sicr::nice_format(duration/(realisation - 1) * (n - realisation + 1)),
             "          ", sep = "")
      }
      sim_result <-
         sicr:::.sicr_simulate(prepared = prepared,
                               n = 1,
                               seed = seed - 1 + realisation,
                               progress = FALSE,
                               summary = FALSE,
                               detailed_export = needs_detailed_export,
                               series_layers = columns)
      max_index <- ifelse(drop_ibnr_claims,
                          NROW(large_claims_list),
                          NROW(sim_result))
      sim_result <- old_series_layer_sum(sim_result, max_index, columns)
      if (realisation == 1L) {
         result <- array(0, dim = c(dim(sim_result), n),
                         dimnames = c(dimnames(sim_result), list(NULL)))
      }
      result[, , realisation] <- sim_result
   }
   attr(result, "last_orig_year") <- last_orig_year
   attr(result, "columns") <- columns
   attr(result, "large_claims_list") <- large_claims_list
   dimnames(result)[[3]] <- seed:(seed + n - 1)
   return(result)
}

test_that("sicr_series single-call loop matches the old per-realisation loop", {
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
   noann_args <- full_args
   noann_args$active_annuities <- NULL
   noann_args$age_shift <- NULL
   noann_args$mortality <- NULL
   datasets <- list(full = full_args, noann = noann_args)
   column_sets <- list(
      claims = "Claim_payments",
      reinsurance = c("Reinsurance_xl", "Reinsurance_sum", "Gross_sum"),
      detail = "Reserve_class",
      claims_detail = c("Claim_payments", "Reserve_class")
   )

   for (data_name in names(datasets)) {
      args <- datasets[[data_name]]
      for (columns_name in names(column_sets)) {
         columns <- column_sets[[columns_name]]
         for (drop_ibnr_claims in c(TRUE, FALSE)) {
            for (n in c(1L, 3L)) {
               label <- paste(data_name, columns_name,
                              paste0("drop=", drop_ibnr_claims), paste0("n=", n))
               set.seed(999)
               new_result <- do.call(sicr_series,
                                     c(args, list(n = n, columns = columns,
                                                  drop_ibnr_claims = drop_ibnr_claims,
                                                  seed = 12345, progress = FALSE)))
               new_seed <- .Random.seed
               set.seed(999)
               old_result <- do.call(old_sicr_series,
                                     c(args, list(n = n, columns = columns,
                                                  drop_ibnr_claims = drop_ibnr_claims,
                                                  seed = 12345, progress = FALSE)))
               old_seed <- .Random.seed
               # the order in which layers are added may differ in the last digit
               expect_equal(new_result, old_result, tolerance = 1e-14, info = label)
               expect_true(identical(new_seed, old_seed), info = label)
            }
         }
      }
   }
})
