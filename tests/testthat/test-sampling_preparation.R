test_that(".pool_table writes all pools one after another", {
   new_data <- prepare_data(claims_data = minimal_claims_data_xmpl,
                            indices = indices_xmpl,
                            threshold = 400000,
                            first_orig_year = 1989,
                            last_orig_year = 2023,
                            expected_year_of_growing_large = 3,
                            reserve_classes = c(1, 200001, 400001, 700001, 1400001),
                            pool_of_annuities = minimal_pool_of_annuities_xmpl)
   pools <- generate_pools(extended_claims_data = new_data,
                           reserve_classes = c(1, 200001, 400001, 700001, 1400001),
                           years_for_pools = 2014:2023,
                           start_of_tail = 17,
                           end_of_tail = 50,
                           lower_outlier_limit = -Inf,
                           upper_outlier_limit = Inf,
                           pool_of_annuities = minimal_pool_of_annuities_xmpl)
   table <- .pool_table(pools, 17, 6)

   # 6 reserve classes and the development years 2 to 16 plus tail
   expect_length(table$size, 6 * 16)
   expect_identical(table$start, cumsum(table$size) - table$size)
   expect_length(table$payment, sum(table$size))
   for (dev_year in c(2, 3, 16, 17)) {
      for (reserve_class in 0:5) {
         pool <- if (dev_year < 17) pools[[1]][[reserve_class + 1]][[dev_year - 1]] else
            pools[[2]][[reserve_class + 1]]
         number <- (dev_year - 2) * 6 + reserve_class + 1
         expect_identical(table$size[number], NROW(pool))
         rows <- table$start[number] + seq_len(NROW(pool))
         expect_equal(table$payment[rows], pool$Ind_cl_payment_cal)
         expect_equal(table$reserve_class[rows], pool$Exit_reserve_class)
         expect_equal(table$annuity_indices[rows, , drop = FALSE], unname(as.matrix(pool[, 3:7])),
                      ignore_attr = TRUE)
         # the pool of the next year; claims stay in the tail pools
         next_number <- (min(dev_year + 1, 17) - 2) * 6 + pool$Exit_reserve_class + 1
         expect_equal(table$next_pool[rows], next_number)
         expect_equal(table$next_pool_open[rows], ifelse(pool$Exit_reserve_class == 0, 0, next_number))
      }
   }
   expect_identical(table$has_payment, table$payment != 0)
   expect_identical(table$has_annuity, rowSums(table$annuity_indices) > 0)
   expect_identical(table$has_event, table$has_payment | table$has_annuity | table$reserve_class > 0)
})

test_that(".pool_table stops on invalid pools and keeps missing payments", {
   new_data <- prepare_data(claims_data = minimal_claims_data_xmpl,
                            indices = indices_xmpl,
                            threshold = 400000,
                            first_orig_year = 1989,
                            last_orig_year = 2023,
                            expected_year_of_growing_large = 3,
                            reserve_classes = c(1, 200001, 400001, 700001, 1400001),
                            pool_of_annuities = minimal_pool_of_annuities_xmpl)
   pools <- generate_pools(extended_claims_data = new_data,
                           reserve_classes = c(1, 200001, 400001, 700001, 1400001),
                           years_for_pools = 2014:2023,
                           start_of_tail = 17,
                           end_of_tail = 50,
                           lower_outlier_limit = -Inf,
                           upper_outlier_limit = Inf,
                           pool_of_annuities = minimal_pool_of_annuities_xmpl)
   table <- .pool_table(pools, 17, 6)
   invalid <- "each pool must have at least one row and seven numeric columns"

   # 1.1.1 turned all pools into character for a character, factor or date column; now that stops
   p <- pools
   p[[1]][[1]][[1]]$Ind_cl_payment_cal <- as.character(p[[1]][[1]][[1]]$Ind_cl_payment_cal)
   expect_error(.pool_table(p, 17, 6), invalid, fixed = TRUE)
   p <- pools
   p[[1]][[1]][[2]]$Exit_reserve_class <- factor(p[[1]][[1]][[2]]$Exit_reserve_class)
   expect_error(.pool_table(p, 17, 6), invalid, fixed = TRUE)
   p <- pools
   p[[1]][[1]][[1]]$Exit_reserve_class <- as.Date("2020-01-01") + seq_len(nrow(p[[1]][[1]][[1]]))
   expect_error(.pool_table(p, 17, 6), invalid, fixed = TRUE)
   # an empty pool (generate_pools() never returns one)
   p <- pools
   p[[1]][[1]][[4]] <- p[[1]][[1]][[4]][0, , drop = FALSE]
   expect_error(.pool_table(p, 17, 6), invalid, fixed = TRUE)
   # a reserve class that does not exist
   for (reserve_class in c(6, -1, 0.5, NA)) {
      p <- pools
      p[[1]][[1]][[1]]$Exit_reserve_class[1] <- reserve_class
      expect_error(.pool_table(p, 17, 6), "Exit_reserve_class in pools must be a whole number", fixed = TRUE)
   }
   # attributes that do not fit the pools
   expect_error(.pool_table(pools, 16, 6), "pools must have one pool per reserve class")
   expect_error(.pool_table(pools, 17, 5), "pools must have one pool per reserve class")

   # a missing or infinite payment is an event, so it shows up in the result
   for (payment in c(NA, Inf)) {
      p <- pools
      p[[2]][[1]]$Ind_cl_payment_cal[1] <- payment
      odd <- .pool_table(p, 17, 6)
      row <- odd$start[15 * 6 + 1] + 1
      expect_identical(odd$payment[row], as.double(payment))
      expect_true(odd$has_payment[row] && odd$has_event[row])
   }

   # columns after 1:7 are ignored, integer columns give the same table
   p <- pools
   p[[1]][[1]][[5]]$extra_text <- rep("x", nrow(p[[1]][[1]][[5]]))
   for (j in 1:7) p[[1]][[1]][[6]][[j]] <- as.integer(round(p[[1]][[1]][[6]][[j]]))
   expect_equal(.pool_table(p, 17, 6), table)
})
