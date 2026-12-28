# ----- backtesting -----

backtesting_input <- function() {
   claims_data_old <- dplyr::filter(claims_data_xmpl, Calendar_year <= 2020)
   historic_indices_old <- dplyr::filter(historic_indices_xmpl, Calendar_year <= 2020)
   indices_old <- expand_historic_indices(historic_indices_old,
                                          first_orig_year = 1989,
                                          last_orig_year = 2020,
                                          index_gross_future = 0.03,
                                          index_re_future = 0.02)
   indices_old <- add_transition_factor(indices_old, index_year = 2022)
   reserve_classes <- c(1, 200001, 400001, 700001, 1400001)
   extended_claims_data <- prepare_data(claims_data = claims_data_old,
                                        indices = indices_old,
                                        threshold = 400000,
                                        first_orig_year = 1989,
                                        last_orig_year = 2020,
                                        expected_year_of_growing_large = 3,
                                        reserve_classes = reserve_classes,
                                        pool_of_annuities = pool_of_annuities_xmpl)
   pools <- generate_pools(extended_claims_data = extended_claims_data,
                           reserve_classes = reserve_classes,
                           years_for_pools = 2014:2020,
                           start_of_tail = 17,
                           end_of_tail = 50,
                           lower_outlier_limit = -Inf,
                           upper_outlier_limit = Inf,
                           pool_of_annuities = pool_of_annuities_xmpl)
   large_claims_list <- generate_claims_list(extended_claims_data = extended_claims_data,
                                             first_orig_year = 1989,
                                             last_orig_year = 2020)
   history <- generate_history_per_claim(data = extended_claims_data,
                                         column = "Cl_payment_cal",
                                         first_orig_year = 1989,
                                         last_orig_year = 2020)
   capture.output(series <- sicr_series(n = 10,
                                        large_claims_list = large_claims_list,
                                        first_orig_year = 1989,
                                        last_orig_year = 2020,
                                        pools = pools,
                                        indices = indices_old,
                                        history = history,
                                        seed = 1))
   extended_claims_data_new <- prepare_data(claims_data = claims_data_xmpl,
                                            indices = indices_xmpl,
                                            threshold = 400000,
                                            first_orig_year = 1989,
                                            last_orig_year = 2023,
                                            expected_year_of_growing_large = 3,
                                            reserve_classes = reserve_classes,
                                            pool_of_annuities = pool_of_annuities_xmpl)
   list(series = series, old = extended_claims_data, new = extended_claims_data_new)
}

test_that("backtesting per reserve class and per origin year draw one bar per group", {
   input <- backtesting_input()
   large_claims_list <- attr(input$series, "large_claims_list")

   by_class <- ggplot2::ggplot_build(backtesting_1y_per_reserve_class(input$series, input$new))
   n_classes <- max(large_claims_list$Exit_reserve_class) + 1
   expect_identical(by_class$plot$labels$x, "Reserve class")
   expect_equal(nrow(by_class$data[[1]]), 6 * n_classes)
   expect_equal(nrow(by_class$data[[2]]), 2 * n_classes)

   by_year <- ggplot2::ggplot_build(backtesting_1y_per_origin_year(input$series, input$new))
   years <- range(large_claims_list$Origin_year)
   n_years <- diff(years) + 1
   expect_identical(by_year$plot$labels$x, "Origin year")
   expect_equal(nrow(by_year$data[[1]]), 6 * n_years)
   # expected and actual segments sit centred on their bars
   expect_equal(as.numeric(by_year$data[[2]]$x) + 0.25, rep(seq_len(n_years), each = 2))
   expect_identical(by_year$layout$panel_params[[1]]$x$get_labels(), as.character(years[1]:years[2]))
})

test_that("backtesting_multiyears stops without a calendar year after the reserving year", {
   # 1.1.1 drew a plot from recycled values
   input <- backtesting_input()
   expect_error(backtesting_multiyears(input$series, input$old),
                "extended_claims_data_new must contain a Calendar_year after the last_orig_year")
   expect_s3_class(backtesting_multiyears(input$series, input$new, reserve_classes = 3, dev_years = 2:16),
                   "ggplot")
})
