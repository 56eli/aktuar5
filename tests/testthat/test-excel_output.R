test_that("worksheet data preparation matches the 1.1.1 baseline", {
   payments <- cbind(all_claims_paid_xmpl,
                     matrix(0, nrow = nrow(all_claims_paid_xmpl), ncol = 250))
   expect_identical(
      golden_hash(sicr:::.sicr_sheet_data(payments, all_claims_reserved_xmpl)),
      "0351da739d264912163d79193bcea971")
   expect_identical(
      golden_hash(sicr:::.sicr_sheet_data(payments, NULL)),
      "f970594cb319a14088d51a28299076bb")

   small_payments <- matrix(seq_len(4 * 254) / 7, nrow = 4, ncol = 254)
   rownames(small_payments) <- 2001:2004
   colnames(small_payments) <- 2001:2254
   small_reserved <- matrix(seq_len(16) / 3, nrow = 4, ncol = 4)
   expect_identical(
      golden_hash(sicr:::.sicr_sheet_data(small_payments, small_reserved)),
      "35121d1afb3e97d41fb91c1c4992a8a9")
   expect_identical(
      golden_hash(sicr:::.sicr_sheet_data(small_payments, NULL)),
      "988aa0d0818172d6b816b6cc63739acb")
})

test_that("add_sicr_worksheet still writes the prepared data", {
   small_payments <- matrix(seq_len(4 * 254) / 7, nrow = 4, ncol = 254)
   rownames(small_payments) <- 2001:2004
   colnames(small_payments) <- 2001:2254
   small_reserved <- matrix(seq_len(16) / 3, nrow = 4, ncol = 4)
   expected <- sicr:::.sicr_sheet_data(small_payments, small_reserved)
   workbook <- openxlsx2::wb_workbook()
   workbook <- add_sicr_worksheet(workbook = workbook,
                                  sheetname = "sheet",
                                  payments = small_payments,
                                  reserved = small_reserved)
   expect_true("sheet" %in% openxlsx2::wb_get_sheet_names(workbook))
   sheet <- openxlsx2::wb_to_df(workbook, sheet = "sheet",
                                rows = 3:8, cols = 4:9,
                                col_names = FALSE, row_names = FALSE,
                                keep_attributes = FALSE)
   # Header row, row names and the first four data columns/cells.
   expect_identical(unname(unlist(sheet[1, 2:5])),
                    colnames(expected)[1:4])
   expect_identical(unname(unlist(sheet[2:6, 1])),
                    rownames(expected))
   expect_equal(as.numeric(unlist(sheet[2, 2:5])),
                as.numeric(expected[1, 1:4]))
   expect_equal(as.numeric(unlist(sheet[5, 2:5])),
                as.numeric(expected[4, 1:4]))
})

test_that("a long pipe of worksheets evaluates every step before the next one", {
   payments <- matrix(seq_len(4 * 254) / 7, nrow = 4, ncol = 254)
   rownames(payments) <- 2001:2004
   colnames(payments) <- 2001:2254
   # sheet functions see an evaluated workbook: the number of calls on the stack when the innermost step
   # runs must not grow by the openxlsx2 calls of the outer steps
   depth <- 0L
   start <- function() {
      depth <<- sys.nframe()
      openxlsx2::wb_workbook()
   }
   base_depth <- sys.nframe()
   workbook <- start() %>%
      add_sicr_worksheet("a", payments) %>%
      add_sicr_worksheet("b", payments)
   expect_lt(depth - base_depth, 15L)
   workbook <- {start() %>%
         add_sicr_worksheet("a", payments) %>%
         add_sicr_worksheet("b", payments)} %>%
      add_sicr_aggr_worksheet("sum", sheets_to_add = c("a", "b"))
   expect_lt(depth - base_depth, 15L)
   expect_identical(unname(openxlsx2::wb_get_sheet_names(workbook)), c("a", "b", "sum"))
})

test_that("add_sicr_worksheet leaves the openxlsx2 options as they were", {
   small_payments <- matrix(1, nrow = 4, ncol = 254, dimnames = list(2001:2004, 2001:2254))
   for (value in list(NULL, FALSE)) {
      old_options <- options("openxlsx2.string_nums" = value)
      add_sicr_worksheet(openxlsx2::wb_workbook(), "sheet", small_payments)
      after <- getOption("openxlsx2.string_nums")
      options(old_options)
      expect_identical(after, value)
   }
})
