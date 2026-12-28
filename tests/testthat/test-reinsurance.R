library(dplyr)

### prepare data
# Create large claims list
extended_claims_data <- prepare_data(claims_data = minimal_claims_data_xmpl,
                                     indices = indices_xmpl,
                                     threshold = 400000,
                                     first_orig_year = 1989,
                                     last_orig_year = 2023,
                                     expected_year_of_growing_large = 3,
                                     reserve_classes = c(1, 200001, 400001, 700001, 1400001),
                                     pool_of_annuities = minimal_pool_of_annuities_xmpl)

large_claims_list <- generate_claims_list(extended_claims_data = extended_claims_data,
                                          first_orig_year = 1989,
                                          last_orig_year = 2023)

# generate history
history <- generate_history_per_claim(extended_claims_data, "Cl_payment_cal", 1989, 2023)

# generate future payments with fictive constant payments
# of 1.000.000 for 10 years for claim in row 10
future_payments <- matrix(0, nrow = NROW(history), ncol = 250)
future_payments[10, 1:10] <- 1e6

# output "history"
result_history <- xl_cashflow(future_payments = future_payments,
                              claims_list = large_claims_list,
                              history = history,
                              reinsurance = reinsurance_xmpl,
                              indices = indices_xmpl,
                              output = "history")
# output "future"
result_future <- xl_cashflow(future_payments = future_payments,
                             claims_list = large_claims_list,
                             history = history,
                             reinsurance = reinsurance_xmpl,
                             indices = indices_xmpl,
                             output = "future")

result_total <- xl_cashflow(future_payments = future_payments,
                            claims_list = large_claims_list,
                            history = history,
                            reinsurance = reinsurance_xmpl,
                            indices = indices_xmpl,
                            output = "total")

test_that("dimensions are correct", {
   expect_length(result_history[1,], 2023 - 1989 + 1)
   expect_length(result_future[1,], 250)
   expect_length(result_total[1,], 250 + 2023 - 1989 + 1)
   expect_length(result_total[,1], NROW(large_claims_list))
   })





# simple example to test for correct calculation
future_payments <- rbind(c(rep(5e5, 5), rep(0, 245)))
history <- rbind(rep(1e6, 4))
colnames(history) <- 2020:2023
claims_list <- data.frame(Claim_id = "Test1",
                          Origin_year = 2020,
                          Exit_reserve_class = 1,
                          Dev_year_since_large = 4,
                          Dev_year_of_growing_large = 1,
                          Large_since = 2020,
                          Cl_reserve = 5000000)
reinsurance <- reinsurance_xmpl[reinsurance_xmpl$Origin_year > 2019,]
reinsurance$Margin_type[1] <- "none"
reinsurance$Quota_share[1] <- 0

test_that("calculation is correct for this simple example", {
   expect_equal(sum(xl_cashflow(future_payments = future_payments,
                            claims_list = claims_list,
                            history = history,
                            reinsurance = reinsurance,
                            indices = indices_xmpl,
                            output = "total")[1,1:10]),
                35e5)
})


reinsurance$Margin_type[1] <- "APK"
test_that("calculation is correct for APK", {
   expect_equal(sum(xl_cashflow(future_payments = future_payments,
                                claims_list = claims_list,
                                history = history,
                                reinsurance = reinsurance,
                                indices = indices_xmpl,
                                output = "total")),
                3799380.39)
})

reinsurance$Margin_type[1] <- "SIC"
test_that("calculation is correct for SIC", {
   expect_equal(sum(xl_cashflow(future_payments = future_payments,
                                claims_list = claims_list,
                                history = history,
                                reinsurance = reinsurance,
                                indices = indices_xmpl,
                                output = "total")),
                3562825.1)
})

reinsurance$Margin_type[1] <- "FIC"
test_that("calculation is correct for FIC", {
   expect_equal(sum(xl_cashflow(future_payments = future_payments,
                                claims_list = claims_list,
                                history = history,
                                reinsurance = reinsurance,
                                indices = indices_xmpl,
                                output = "total")),
                4016409.6)
})

# with quota share of 20% and APK
reinsurance$Quota_share[1] <- 0.2
reinsurance$Margin_type[1] <- "APK"
test_that("calculation is correct for quota share of 20% and APK (so then for SIC and FIC)", {
   expect_equal(sum(xl_cashflow(future_payments = future_payments,
                                claims_list = claims_list,
                                history = history,
                                reinsurance = reinsurance,
                                indices = indices_xmpl,
                                output = "total")),
                3571694.1)
})

# history is shortened to see if it works if limit is not entirely used
history[1,1:3] <- 0
test_that("calculation is correct for not entirely used limit", {
   expect_equal(sum(xl_cashflow(future_payments = future_payments,
                                claims_list = claims_list,
                                history = history,
                                reinsurance = reinsurance,
                                indices = indices_xmpl,
                                output = "total")),
                1042865.122)
})

test_that("xl_cashflow matches the 1.1.1 baseline for all output modes", {
   history_golden <- generate_history_per_claim(extended_claims_data, "Cl_payment_cal", 1989, 2023)
   future <- matrix(0, nrow = NROW(history_golden), ncol = 250)
   future[10, 1:10] <- 1e6
   expected <- c(future = "af6b0de957db4383496db4035caa5d51",
                 history = "e27e48e1cfac2ff633d6508b76211d7c",
                 total = "1fa6fa0c92f5615f6004289d603feb9a")
   for (out in names(expected)) {
      result <- xl_cashflow(future, large_claims_list, history_golden,
                            reinsurance_xmpl, indices = indices_xmpl, output = out)
      expect_identical(golden_hash(result), expected[[out]], info = out)
   }

   future_sparse <- matrix(0, nrow = NROW(history_golden), ncol = 250)
   future_sparse[1, 1:5] <- c(1e6, -2e5, 3e5, 0, 1e5)
   future_sparse[3, 1:10] <- 5e5
   future_sparse[2, 7] <- 1e6
   xl_idx <- generate_xl_indices_per_claim(large_claims_list, reinsurance_xmpl,
                                           indices_xmpl, 1989, 2023)
   expected_sparse <- c(future = "334690e19314eea7916d2837951a47ca",
                        history = "e27e48e1cfac2ff633d6508b76211d7c",
                        total = "5183c3c8b501acfdd65cf3c1124e1e28")
   for (out in names(expected_sparse)) {
      result <- xl_cashflow(future_sparse, large_claims_list, history_golden,
                            reinsurance_xmpl, indices = indices_xmpl, output = out)
      expect_identical(golden_hash(result), expected_sparse[[out]], info = out)
      result_idx <- xl_cashflow(future_sparse, large_claims_list, history_golden,
                                reinsurance_xmpl, xl_indices_per_claim = xl_idx,
                                output = out)
      expect_identical(result_idx, result, info = out)
   }

   future_zero <- matrix(0, nrow = NROW(history_golden), ncol = 250)
   expect_identical(
      golden_hash(xl_cashflow(future_zero, large_claims_list, history_golden,
                              reinsurance_xmpl, indices = indices_xmpl, output = "future")),
      "bd2bd5a4130baa6d055dabb7290ea2c2")
   expect_identical(
      golden_hash(xl_cashflow(future_zero, large_claims_list, history_golden,
                              reinsurance_xmpl, indices = indices_xmpl, output = "total")),
      "defdc22b7ad91d14c944a1aa6a826bac")

   history_nz <- history_golden
   history_nz[1, 30:35] <- 1e6
   history_nz[3, 32] <- -2e5
   history_nz[4, 25:28] <- 3e5
   future_nz <- matrix(0, nrow = NROW(history_nz), ncol = 250)
   future_nz[2, 1:6] <- c(5e5, 2e5, 0, 1e5, 0, 4e5)
   future_nz[4, 3:12] <- 3e5
   expected_nz <- c(future = "bd2bd5a4130baa6d055dabb7290ea2c2",
                    history = "0703850e189e2c7b10cd9dfa5535a392",
                    total = "ce3b78c42f0cdfe49c29a9ef7932643b")
   for (out in names(expected_nz)) {
      result <- xl_cashflow(future_nz, large_claims_list, history_nz,
                            reinsurance_xmpl, indices = indices_xmpl, output = out)
      expect_identical(golden_hash(result), expected_nz[[out]], info = out)
      result_idx <- xl_cashflow(future_nz, large_claims_list, history_nz,
                                reinsurance_xmpl, xl_indices_per_claim = xl_idx,
                                output = out)
      expect_identical(result_idx, result, info = out)
   }

   future_col1 <- matrix(0, nrow = NROW(history_golden), ncol = 250)
   future_col1[2, 1] <- 1e6
   future_col1[4, 1] <- 5e5
   reinsurance_low <- reinsurance_xmpl
   reinsurance_low$Priority <- 0
   reinsurance_low$Limit <- 5e6
   reinsurance_low$Quota_share <- 0.1
   reinsurance_low$Margin_type <- "none"
   reinsurance_low$Base_year <- 0
   reinsurance_low$Margin <- 0
   expect_identical(
      golden_hash(xl_cashflow(future_col1, large_claims_list, history_golden,
                              reinsurance_low, indices = indices_xmpl,
                              output = "future")),
      "8db4d8153a889007964b6ef84d4d120d")
   expect_identical(
      golden_hash(xl_cashflow(future_col1, large_claims_list, history_golden,
                              reinsurance_low, indices = indices_xmpl,
                              output = "total")),
      "6ff2d89b08e21d0e0e0533ba508aebb8")

   future_one_row <- rbind(c(rep(5e5, 5), rep(0, 245)))
   history_one_row <- rbind(rep(1e6, 4))
   colnames(history_one_row) <- 2020:2023
   claims_one_row <- data.frame(Claim_id = "Test1", Origin_year = 2020,
                                Exit_reserve_class = 1, Dev_year_since_large = 4,
                                Dev_year_of_growing_large = 1, Large_since = 2020,
                                Cl_reserve = 5000000)
   reinsurance_one_row <- reinsurance_xmpl[reinsurance_xmpl$Origin_year > 2019, ]
   reinsurance_one_row$Margin_type[1] <- "none"
   reinsurance_one_row$Quota_share[1] <- 0
   # same values as 1.1.1; the row name follows history as for several rows (1.1.1 named the
   # single row by its origin year "2020")
   expect_identical(
      golden_hash(xl_cashflow(future_one_row, claims_one_row, history_one_row,
                              reinsurance_one_row, indices_xmpl, output = "future")),
      "68c568f71b4ffd4e42720a7a5971b677")
   expect_identical(
      golden_hash(xl_cashflow(future_one_row, claims_one_row, history_one_row,
                              reinsurance_one_row, indices_xmpl, output = "total")),
      "f84e08c31b6295e7c2fde0ae5e0cd496")

   future_cn <- future_sparse
   colnames(future_cn) <- paste0("F", 1:250)
   expect_identical(
      golden_hash(xl_cashflow(future_cn, large_claims_list, history_golden,
                              reinsurance_xmpl, indices = indices_xmpl, output = "future")),
      "4ab56e7e500988439a4b23fd43bd864e")
   expect_identical(
      golden_hash(xl_cashflow(future_cn, large_claims_list, history_golden,
                              reinsurance_xmpl, indices = indices_xmpl, output = "total")),
      "979f1a4b61452a7c03bcaa6cdce78d41")

   # 1.1.1 carried an NA forward to every later year of the claim
   future_na <- future_sparse
   future_na[2, 7] <- NA
   expect_error(xl_cashflow(future_na, large_claims_list, history_golden, reinsurance_xmpl,
                            indices = indices_xmpl, output = "future"),
                "future_payments must contain finite values", fixed = TRUE)

   warning_text <- NULL
   invalid_result <- withCallingHandlers(
      xl_cashflow(future_sparse, large_claims_list, history_golden,
                  reinsurance_xmpl, indices = indices_xmpl, output = "bogus"),
      warning = function(cnd) {
         warning_text <<- conditionMessage(cnd)
         invokeRestart("muffleWarning")
      })
   # 1.1.1 warned but returned the total
   expect_identical(golden_hash(invalid_result), expected_sparse[["future"]])
   expect_identical(warning_text,
                    "Parameter 'output' not valid and set to 'future'")
})


test_that("generate_xl_indices_per_claim matches the 1.1.1 baseline", {
   idx <- generate_xl_indices_per_claim(large_claims_list, reinsurance_xmpl,
                                        indices_xmpl, 1989, 2023)
   expect_identical(golden_hash(idx),
                    "1043cd5083fa877fe6681515ab4b0578")

   reinsurance_missing <- reinsurance_xmpl[reinsurance_xmpl$Origin_year != 2000, ]
   expect_error(
      generate_xl_indices_per_claim(large_claims_list, reinsurance_missing,
                                    indices_xmpl, 1989, 2023),
      "No row in dataframe reinsurance for origin year 2000",
      fixed = TRUE)
})

test_that("invalid reinsurance input stops with a clear error", {
   reinsurance_double <- rbind(reinsurance_xmpl, reinsurance_xmpl[reinsurance_xmpl$Origin_year == 2000, ])
   expect_error(generate_xl_indices_per_claim(large_claims_list, reinsurance_double, indices_xmpl, 1989, 2023),
                "More than one row in dataframe reinsurance for origin year 2000", fixed = TRUE)
   reinsurance_margin <- reinsurance_xmpl
   reinsurance_margin$Margin_type[reinsurance_margin$Origin_year == 2000] <- "XYZ"
   expect_error(generate_xl_indices_per_claim(large_claims_list, reinsurance_margin, indices_xmpl, 1989, 2023),
                "Margin_type in dataframe reinsurance must be one of FIC, APK, SIC and none, not XYZ for origin year 2000",
                fixed = TRUE)
   reinsurance_base <- reinsurance_xmpl
   reinsurance_base$Margin_type[reinsurance_base$Origin_year == 2000] <- "SIC"
   reinsurance_base$Base_year[reinsurance_base$Origin_year == 2000] <- 1800
   expect_error(generate_xl_indices_per_claim(large_claims_list, reinsurance_base, indices_xmpl, 1989, 2023),
                "Base_year 1800 of origin year 2000 must be a calendar year in dataframe indices", fixed = TRUE)

   history <- generate_history_per_claim(extended_claims_data, "Cl_payment_cal", 1989, 2023)
   future_payments <- matrix(0, nrow = NROW(history), ncol = 250)
   future_payments[10, 1:10] <- 1e6
   history_inf <- history
   history_inf[1, 1] <- Inf
   expect_error(xl_cashflow(future_payments, large_claims_list, history_inf, reinsurance_xmpl,
                            indices = indices_xmpl, output = "future"),
                "history must be a numeric matrix with finite values", fixed = TRUE)
   for (priority in c(NA, NaN, -Inf)) {
      reinsurance_na <- reinsurance_xmpl
      reinsurance_na$Priority[1] <- priority
      expect_error(xl_cashflow(future_payments, large_claims_list, history, reinsurance_na,
                               indices = indices_xmpl, output = "future"),
                   "Priority in dataframe reinsurance must not be NA or -Inf",
                   fixed = TRUE)
   }

   # Priority Inf means no xl cover: 0 for these origin years, the others keep their xl
   reinsurance_low <- transform(reinsurance_xmpl, Priority = 0, Limit = 5e6, Margin_type = "none",
                                Base_year = 0, Margin = 0)
   xl_base <- xl_cashflow(future_payments, large_claims_list, history, reinsurance_low,
                          indices = indices_xmpl, output = "total")
   no_cover <- large_claims_list$Origin_year == large_claims_list$Origin_year[10]
   expect_true(any(xl_base[no_cover, ] != 0) && any(xl_base[!no_cover, ] != 0))
   expected <- xl_base
   expected[no_cover, ] <- 0
   for (limit in c(NA, Inf)) {
      reinsurance_none <- reinsurance_low
      none <- reinsurance_none$Origin_year == large_claims_list$Origin_year[10]
      reinsurance_none$Priority[none] <- Inf
      if (!is.na(limit)) reinsurance_none$Limit[none] <- limit
      expect_identical(xl_cashflow(future_payments, large_claims_list, history, reinsurance_none,
                                   indices = indices_xmpl, output = "total"),
                       expected)
   }

   # an unlimited layer is valid: each year cedes everything above the priority
   reinsurance_inf <- reinsurance_xmpl
   reinsurance_inf$Limit <- Inf
   reinsurance_big <- reinsurance_xmpl
   reinsurance_big$Limit <- 1e12
   expect_identical(
      xl_cashflow(future_payments, large_claims_list, history, reinsurance_inf,
                  indices = indices_xmpl, output = "total"),
      xl_cashflow(future_payments, large_claims_list, history, reinsurance_big,
                  indices = indices_xmpl, output = "total"))
})

test_that("xl_cashflow keeps the 1.1.1 dimnames when names are NULL", {
   history_nc <- matrix(c(0, 0, 100, 0), nrow = 2, ncol = 2)
   future_nc <- matrix(c(100, 50, 0, 0), nrow = 2, ncol = 2)
   future_zero_nc <- matrix(0, nrow = 2, ncol = 2)
   indices_nc <- matrix(1, nrow = 2, ncol = 4)
   claims_nc <- data.frame(Claim_id = c("a", "b"),
                           Origin_year = c(2020, 2020),
                           Exit_reserve_class = 1,
                           Dev_year_since_large = 1,
                           Dev_year_of_growing_large = 1,
                           Large_since = 2020,
                           Cl_reserve = 1)
   reinsurance_nc <- data.frame(Origin_year = 2020, Priority = 0, Limit = 1e9,
                                Base_year = 0, Margin_type = "none", Margin = 0,
                                Quota_share = 0)
   rows <- c("r1", "r2")
   # hashes of the 1.1.1 results
   expected <- c(`both_null future` = "4f9502ec65ec6b1b20ad5ea1253ebff8", `both_null history` = "3e8d9f1970747829d60d413a56535bd4", 
      `both_null total` = "0737635f81f41ae36ff8801f44e01055", `zero_both_null future` = "b2d3386af043a4c35ccb32c94b1a1ce6", 
      `zero_both_null history` = "3e8d9f1970747829d60d413a56535bd4", 
      `zero_both_null total` = "630f9dbeb1abc369260323ad4c759365", 
      `rownames_both future` = "ff829dad9991b3efd1c1d33f7e52bbbd", 
      `rownames_both history` = "86f7041f2e78630b6d402d984852d0c4", 
      `rownames_both total` = "78f5694df61a4885732ba45ba5231d16", `rownames_history future` = "ff829dad9991b3efd1c1d33f7e52bbbd", 
      `rownames_history history` = "86f7041f2e78630b6d402d984852d0c4", 
      `rownames_history total` = "78f5694df61a4885732ba45ba5231d16", 
      `rownames_future future` = "ff829dad9991b3efd1c1d33f7e52bbbd", 
      `rownames_future history` = "86f7041f2e78630b6d402d984852d0c4", 
      `rownames_future total` = "78f5694df61a4885732ba45ba5231d16")
   cases <- list(
      both_null = list(history_nc, future_nc),
      zero_both_null = list(history_nc, future_zero_nc),
      rownames_both = list(
         structure(history_nc, dimnames = list(rows, NULL)),
         structure(future_nc, dimnames = list(rows, NULL))),
      rownames_history = list(
         structure(history_nc, dimnames = list(rows, NULL)), future_nc),
      rownames_future = list(
         history_nc, structure(future_nc, dimnames = list(rows, NULL)))
   )
   for (case_name in names(cases)) {
      history_case <- cases[[case_name]][[1]]
      future_case <- cases[[case_name]][[2]]
      for (out in c("future", "history", "total")) {
         result <- suppressWarnings(
            xl_cashflow(future_case, claims_nc, history_case, reinsurance_nc,
                        xl_indices_per_claim = indices_nc, output = out))
         expect_identical(golden_hash(result), expected[[paste(case_name, out)]],
                          info = paste(case_name, out))
      }
   }
   expect_null(dimnames(suppressWarnings(
      xl_cashflow(future_nc, claims_nc, history_nc, reinsurance_nc,
                  xl_indices_per_claim = indices_nc, output = "future"))))
   expect_identical(
      dimnames(suppressWarnings(
         xl_cashflow(future_nc, claims_nc,
                     structure(history_nc, dimnames = list(rows, NULL)),
                     reinsurance_nc, xl_indices_per_claim = indices_nc,
                     output = "future"))),
      list(rows, NULL))
})

test_that("xl_cashflow handles late, missing and invalid future payments", {
   history_tiny <- matrix(c(100, 0, 0, 100), nrow = 2, byrow = TRUE)
   colnames(history_tiny) <- c(2020, 2021)
   claims_tiny <- data.frame(Claim_id = c("a", "b"), Origin_year = c(2020, 2020),
                             Exit_reserve_class = 1, Dev_year_since_large = 1,
                             Dev_year_of_growing_large = 1, Large_since = 2020,
                             Cl_reserve = 1)
   reinsurance_tiny <- data.frame(Origin_year = 2020, Priority = 0, Limit = 1e9,
                                  Base_year = 0, Margin_type = "none", Margin = 0,
                                  Quota_share = 0)
   xl_indices_tiny <- matrix(1, nrow = 2, ncol = 2 + 4)
   call_tiny <- function(future) {
      xl_cashflow(future, claims_tiny, history_tiny, reinsurance_tiny,
                  xl_indices_per_claim = xl_indices_tiny, output = "future")
   }
   future_tiny <- matrix(c(100, 50, 200, 0, 0, 0, 0, 0), nrow = 2)
   expected_full <- structure(c(100, 50, 200, 0, 0, 0, 0, 0), dim = c(2L, 4L),
                              dimnames = list(NULL, rep("", 4)))
   # layer without priority and quota share: the reinsurer pays everything
   expect_identical(call_tiny(future_tiny), expected_full)
   # payments in the first or only in the last year
   for (year in c(1, 4)) {
      future_one <- expected_one <- matrix(0, nrow = 2, ncol = 4)
      future_one[, year] <- expected_one[, year] <- c(100, 50)
      dimnames(expected_one) <- list(NULL, rep("", 4))
      expect_identical(call_tiny(future_one), expected_one)
   }
   expect_identical(call_tiny(matrix(0, nrow = 2, ncol = 4)),
                    matrix(0, nrow = 2, ncol = 4, dimnames = list(NULL, rep("", 4))))

   future_inf <- future_tiny
   future_inf[1, 1] <- Inf
   future_na <- future_tiny
   future_na[2, 1] <- NA
   future_inf2 <- future_tiny
   future_inf2[1, 2] <- Inf
   future_na2 <- future_tiny
   future_na2[2, 2] <- NA
   for (bad in list(future_inf, future_na, future_inf2, future_na2)) {
      expect_error(call_tiny(bad), "future_payments must contain finite values", fixed = TRUE)
   }
})


test_that("the xl share of every claim matches a row-by-row calculation", {
   # one claim at a time and without the shortcut for claims that cannot reach the priority
   xl_by_row <- function(future, history, index, priority, limit, quota_share) {
      payments <- c(history, future)
      gross <- pmax(cumsum(payments), 0)
      indexed <- pmax(cumsum(payments / index), 0)
      adj <- ifelse(gross > 0, gross / indexed, 1)
      layer <- pmax(pmin(gross * (1 - quota_share) - priority * adj, limit * adj), 0)
      diff(c(0, layer))[-seq_along(history)]
   }

   # quota share, history (2 years), future (4 years), relative to a priority of 1000 and a limit of 500
   cases <- rbind(
      c(0,    0,    0,    0,    0,    0,    0),     # no payment
      c(0,    100,  0,    200,  0,    0,    300),   # far below
      c(0,    400,  100,  500,  0,    0,    0),     # exactly at the priority
      c(0,    400,  100,  501,  0,    0,    0),     # just above
      c(0,    400,  100,  2000, 0,    100,  0),     # above the limit
      c(0,    0,    0,    1500, 0,    -900, 0),     # falls below again
      c(0,    1400, 0,    0,    0,    0,    0),     # share from the history, no future payment
      c(0,    1400, 0,    -600, 0,    0,    10),    # share from the history is paid back
      c(0,    -800, 0,    900,  0,    0,    950),   # negative history
      c(0,    -300, 0,    200,  0,    0,    0),     # negative in total
      c(0.2,  400,  100,  700,  0,    0,    100),   # quota share: 1000 of 1250
      c(0.2,  400,  100,  800,  0,    0,    0),
      c(-0.5, 400,  0,    300,  0,    0,    0))     # quota factor above 1
   history <- cases[, 2:3]
   colnames(history) <- 2020:2021
   future <- cases[, 4:7]
   n <- nrow(cases)
   claims_list <- data.frame(Claim_id = paste0("c", seq_len(n)), Origin_year = 2000 + seq_len(n))

   # without indexation, with rising and with falling indices
   for (index in list(rep(1, 6), c(1, 1, 1.1, 1.3, 1.6, 2), c(1, 1, 0.9, 0.7, 0.6, 0.5))) {
      for (priority in c(1000, 0, Inf)) {
         for (limit in c(500, Inf)) {
            reinsurance <- data.frame(Origin_year = claims_list$Origin_year, Priority = priority,
                                      Limit = limit, Quota_share = cases[, 1])
            result <- xl_cashflow(future_payments = future,
                                  claims_list = claims_list,
                                  history = history,
                                  reinsurance = reinsurance,
                                  xl_indices_per_claim = matrix(index, n, 6, byrow = TRUE))
            expected <- t(sapply(seq_len(n), function(i) {
               xl_by_row(future[i, ], history[i, ], index, priority, limit, cases[i, 1])
            }))
            expect_equal(unname(result), unname(expected), tolerance = 1e-12,
                         info = paste("index", index[6], "priority", priority, "limit", limit))
            if (priority == 1000) expect_gt(sum(abs(expected)), 0)
         }
      }
   }
})

test_that("xl share is 0 if claim payments and annuities cancel each other", {
   state <- list(cum_gross_end = 500, cum_indexed_end = 500, priority = 100, limit = 1000,
                 quota_factor = 1, y_history_end = 400)
   xl <- .xl_future(matrix(0, 1, 3), state, matrix(1, 1, 3), 1L)
   expect_true(all(xl$block == 0))
})
