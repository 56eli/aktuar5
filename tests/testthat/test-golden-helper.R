# golden_hash() must accept what differs only between platforms (last-bit
# rounding, NaN sign bits) and reject real changes, for arrays and data frames.
test_that("golden skeletons ignore NaN bit patterns but not NA versus NaN", {
   x <- array(c(1.5, NaN, NA, Inf, -Inf, 2.25), c(2, 3))
   flipped <- x
   flipped[is.nan(x)] <- -x[is.nan(x)]
   expect_false(identical(.golden_md5(flipped), .golden_md5(x)))
   expect_identical(golden_skeleton(flipped), golden_skeleton(x))
   swapped <- x
   swapped[2] <- NA_real_
   expect_false(identical(golden_skeleton(swapped), golden_skeleton(x)))
   expect_false(identical(golden_skeleton(-x), golden_skeleton(x)))
})

test_that("golden fingerprints cover data frames within golden_tolerance", {
   df <- data.frame(id = c("a", "b", "c"), n = 1:3, v = c(1 / 3, 2 / 7, NaN))
   attr(df, "note") <- 0.1
   fp <- golden_fingerprint(df)
   near <- df
   near$v <- df$v * (1 + 2 * .Machine$double.eps)
   attributes(near) <- attributes(df)
   expect_identical(golden_skeleton(near), fp$skeleton)
   far <- golden_fingerprint(transform(df, v = v * (1 + 1e-6)))
   limit <- golden_tolerance * fp$scale
   expect_true(all(abs(golden_fingerprint(near)$sums - fp$sums) <= limit))
   expect_false(all(abs(far$sums - fp$sums) <= limit))
   renamed <- df
   renamed$id[2] <- "x"
   attributes(renamed) <- attributes(df)
   expect_false(identical(golden_skeleton(renamed), fp$skeleton))
})

test_that("golden skeletons ignore what depends on the R version, but not the content", {
   history <- structure(matrix(c(1, 2, 3, 4), 2, dimnames = list(id = c("a", "b"), year = c("1", "2"))),
                        class = "table")
   newer <- structure(history, class = c("xtabs", "table"))
   expect_identical(golden_skeleton(newer), golden_skeleton(history))
   expect_false(identical(golden_skeleton(unclass(history)), golden_skeleton(history)))

   nested <- data.frame(id = c("a", "b"), n = 1:2)
   reordered <- nested
   attributes(reordered) <- attributes(nested)[c("row.names", "class", "names")]
   expect_false(identical(names(attributes(reordered)), names(attributes(nested))))
   result <- structure(matrix(0, 1, 1), claims = nested)
   expect_identical(golden_skeleton(structure(matrix(0, 1, 1), claims = reordered)), golden_skeleton(result))
   nested$n[2] <- 3L
   expect_false(identical(golden_skeleton(structure(matrix(0, 1, 1), claims = nested)), golden_skeleton(result)))

   grown <- list()
   for (i in 1:3) grown[[i]] <- i
   expect_identical(golden_skeleton(grown), golden_skeleton(list(1L, 2L, 3L)))
   integers <- structure(1:4, dim = c(2L, 2L))
   expect_false(identical(golden_skeleton(integers), golden_skeleton(integers + 1L)))
})
