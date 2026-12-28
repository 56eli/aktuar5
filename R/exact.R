##### ---------- EXACT EXPECTED VALUES: sicr(exact = TRUE) ---------- #####
# Without the xl share every layer is linear in the draws, so its expected value needs no random numbers: the
# reserve class of a claim is a Markov chain over the pools, an annuity is paid with its survival probability and
# an ibnr claim copies each claim of its pool with the same probability. The xl share depends on the whole payment
# history of a claim. It is still simulated, but corrected with the known expected value of the gross payments.


# Expected payments of all layers but the xl share, in the format of the means in .sicr_simulate()
.exact_means <- function(prepared) {
   if (!all(is.finite(prepared$pool_table$payment))) {
      stop("payments in pools must be finite for exact = TRUE")
   }
   means <- .exact_known(prepared)
   means$gross <- means$claim
   if (prepared$include_active_annuities) {
      means$active <- .exact_active(prepared)
      means$gross <- means$gross + means$active
   }
   if (prepared$include_future_annuities) {means$gross <- means$gross + means$future}
   if (prepared$include_ibnr) {means$ibnr <- .exact_ibnr(prepared, means$gross)}
   means
}


# Probability that an annuity is paid in each year. The years up to the survival year are those with a random
# number above the probability of death; roll_out_annuity() pays nothing if no year reaches the random number.
.payment_probability <- function(probs) probs[, ncol(probs)] - probs


# claim payments and future annuities of the known claims
.exact_known <- function(prepared) {
   claims_count <- prepared$claims_count
   used_columns <- prepared$used_columns
   classes <- prepared$number_of_reserve_classes
   steps <- prepared$known_steps
   pools <- prepared$pool_table
   pools_count <- length(pools$size)

   # mean payment and probability of each reserve class per pool
   pool <- rep.int(seq_len(pools_count), pools$size)
   payment <- rowsum(pools$payment, pool)[, 1] / pools$size
   transition <- matrix(0, nrow = pools_count, ncol = classes)
   counts <- table(factor(pool, seq_len(pools_count)), factor(pools$reserve_class, seq_len(classes) - 1))
   transition[] <- counts / pools$size

   # mean annuity payments per pool, for 130 years from the draw on
   annuity <- NULL
   hits <- which(pools$annuity_indices > 0)
   if (prepared$include_future_annuities && length(hits) > 0L) {
      expected <- prepared$future_annuities_payments *
         .payment_probability(prepared$future_annuities_probabilities)
      hit_pools <- pool[(hits - 1L) %% length(pool) + 1L]
      annuity <- matrix(0, nrow = pools_count, ncol = 130)
      annuity[unique(hit_pools), ] <-
         rowsum(expected[pools$annuity_indices[hits], , drop = FALSE], hit_pools, reorder = FALSE)
      annuity <- annuity / pools$size
      has_annuity <- seq_len(pools_count) %in% hit_pools
   }

   claim <- matrix(0, nrow = claims_count, ncol = used_columns)
   future <- if (prepared$include_future_annuities) claim
   # probability of each reserve class per claim, year by year
   probability <- matrix(0, nrow = claims_count, ncol = classes)
   probability[cbind(seq_len(claims_count), prepared$initial_reserve_class + 1)] <- 1
   for (year in seq_len(prepared$end_of_tail)) {
      cells <- (year - 1L) * claims_count + seq_len(claims_count)
      drawn <- which(steps$last_draw >= year)
      next_probability <- matrix(0, nrow = claims_count, ncol = classes)
      # claims of the same development year draw from the same pools
      for (rows in split(drawn, steps$class_0_pool[cells[drawn]])) {
         year_pools <- steps$class_0_pool[cells[rows[1]]] - 1L + seq_len(classes)
         reduction <- steps$tail_factor[cells[rows]]
         claim[rows, year] <- probability[rows, , drop = FALSE] %*% payment[year_pools] * reduction *
            prepared$future_transition_factors[year]
         next_probability[rows, ] <- probability[rows, , drop = FALSE] %*% transition[year_pools, , drop = FALSE]
         if (!is.null(annuity) && any(has_annuity[year_pools])) {
            if (year + 129L > used_columns) {
               stop("a future annuity runs for 130 years and must end within 250 years: end_of_tail is too large")
            }
            columns <- year + 0:129
            future[rows, columns] <- future[rows, columns] +
               probability[rows, , drop = FALSE] %*% annuity[year_pools, , drop = FALSE] *
               (reduction * prepared$annuity_index_ratio[year])
         }
      }
      probability <- next_probability
   }
   if (anyNA(future)) {
      stop("Each calendar year of a future annuity must appear in indices")
   }
   list(claim = claim, future = future)
}


# active annuities of the known claims
.exact_active <- function(prepared) {
   annuities <- prepared$active_annuities
   expected <- prepared$active_annuities_payments *
      .payment_probability(prepared$active_annuities_probabilities)
   rows <- match(annuities$Claim_id, prepared$large_claims_list$Claim_id)
   known <- which(!is.na(rows))
   active <- matrix(0, nrow = prepared$claims_count, ncol = prepared$used_columns)
   if (length(known) > 0L) {
      active[unique(rows[known]), 1:130] <- rowsum(expected[known, , drop = FALSE], rows[known], reorder = FALSE)
   }
   active
}


# ibnr claims: mean over the claims of the pool, each moved to the origin year of the ibnr claim and indexed
.exact_ibnr <- function(prepared, gross) {
   meta <- .sicr_ibnr_meta(prepared)
   history_columns <- ncol(prepared$history)
   ibnr <- matrix(0, nrow = meta$n_ibnr, ncol = 250)
   # payments without indexation
   total <- cbind(prepared$history, gross)
   total <- total / rep(meta$factors[seq_len(ncol(total))], each = nrow(total))
   for (i in seq_len(meta$n_ibnr)) {
      pool <- meta$pools[[i]]
      shifts <- meta$orig_year_ibnr[i] - prepared$large_claims_list$Origin_year[pool]
      if (!all(is.finite(shifts)) || any(shifts < 0 | shifts != floor(shifts))) {
         stop("an ibnr claim can only copy a historic claim of the same or an earlier whole origin year")
      }
      for (shift in unique(shifts)) {
         # columns of the copy that lie in the 250 future years
         to <- (max(history_columns, shift) + 1):min(ncol(total) + shift, history_columns + 250)
         ibnr[i, to - history_columns] <- ibnr[i, to - history_columns] +
            colSums(total[pool[shifts == shift], to - shift, drop = FALSE])
      }
      ibnr[i, ] <- ibnr[i, ] / length(pool) * meta$factors[history_columns + 1:250]
   }
   # setting all payments as small claim to 0
   if (!is.null(meta$lzf_mask)) {
      ibnr[meta$lzf_mask] <- 0
   }
   ibnr
}


# ----- correction of the simulated xl share -----
# Gross payments and xl share of a claim move together: if the simulated gross payments of a claim are above their
# known expected value, its xl share is too high as well, by the regression coefficient times the difference
# (control variate). With a coefficient from the same realisations the result would be biased for small n. So the
# realisations are dealt into 10 groups and each group is corrected with the coefficient of the other nine.
.control_groups <- 10L

# Factor per claim for the mean xl share, from the sums control (one row per claim, four columns per group: gross,
# xl, gross * xl and gross^2) and the number of realisations per group; and the standard error of the total.
.xl_correction <- function(control, group_sizes, expected_gross) {
   n <- sum(group_sizes)
   groups <- which(group_sizes > 0)
   part <- function(k) control[, (seq_len(.control_groups) - 1L) * 4L + k, drop = FALSE]
   gross <- part(1L)
   xl <- part(2L)
   products <- part(3L)
   squares <- part(4L)

   corrected <- matrix(0, nrow = nrow(control), ncol = .control_groups)
   for (group in groups) {
      others <- n - group_sizes[group]
      coefficient <- numeric(nrow(control))
      if (others > 1) {
         other_gross <- rowSums(gross[, -group, drop = FALSE])
         other_squares <- rowSums(squares[, -group, drop = FALSE])
         variance <- other_squares - other_gross^2 / others
         covariance <- rowSums(products[, -group, drop = FALSE]) -
            other_gross * rowSums(xl[, -group, drop = FALSE]) / others
         # a claim with always the same payments needs no correction
         varies <- which(variance > 1e-10 * other_squares)
         coefficient[varies] <- covariance[varies] / variance[varies]
      }
      corrected[, group] <- xl[, group] - coefficient * (gross[, group] - group_sizes[group] * expected_gross)
   }

   # the xl share of a claim cannot become negative by the correction
   simulated <- rowSums(xl)
   factor <- rep(1, nrow(control))
   positive <- which(simulated > 0)
   factor[positive] <- pmax(0, rowSums(corrected)[positive] / simulated[positive])

   group_means <- colSums(corrected)[groups] / group_sizes[groups]
   list(factor = factor,
        standard_error = if (n >= 2 * .control_groups) {
           sqrt(sum(group_sizes[groups] * (group_means - sum(corrected) / n)^2) / (length(groups) - 1) / n)
        } else NA_real_)
}
