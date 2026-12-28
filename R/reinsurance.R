#' Helper function to create a matrix with indices per claim stemming from reinsurance treaty clause
#'
#' @description
#' This helper function converts the dataframes `reinsurance` and `indices` into a matrix with
#' one row per claim and one column for each past year from `first_orig_year` to `last_orig_year` and
#' for 250 future calendar years. \cr
#' This matrix will be used to properly calculate the reinsurance payments.
#'
#'
#' @param claims_list dataframe of claims generated with [generate_claims_list()].
#' @param reinsurance dataframe of reinsurance structures, see details of [xl_cashflow()].
#' @param indices dataframe for indexation, see details of [prepare_data()].
#' @param first_orig_year integer value for the first origin year, will be treated as the first observed calendar year.
#' @param last_orig_year integer value for the last origin year which will also be treated as the last calendar year,
#' usually the calendar year that just ended.
#'
#' @return numeric matrix with one row per claim and one column for each past and 250 future calendar years. Entries
#' for years before the claim origin year are set to 1. The other entries are indexation factors.
#'
#' @export
#'
#' @examples
#' # this example uses data provided with this package
#' # Create large claims list
#' extended_claims_data <- prepare_data(claims_data = minimal_claims_data_xmpl,
#'                                      indices = indices_xmpl,
#'                                      threshold = 400000,
#'                                      first_orig_year = 1989,
#'                                      last_orig_year = 2023,
#'                                      expected_year_of_growing_large = 3,
#'                                      reserve_classes = c(1, 200001, 400001, 700001, 1400001),
#'                                      pool_of_annuities = minimal_pool_of_annuities_xmpl)
#'
#' large_claims_list <- generate_claims_list(extended_claims_data = extended_claims_data,
#'                                           first_orig_year = 1989,
#'                                           last_orig_year = 2023)
#'
#' print(reinsurance_xmpl)
#'
#' # show only first 20 columns
#' generate_xl_indices_per_claim(claims_list = large_claims_list,
#'                               reinsurance = reinsurance_xmpl,
#'                               indices = indices_xmpl,
#'                               first_orig_year = 1989,
#'                               last_orig_year = 2023)[,1:20]
#'
generate_xl_indices_per_claim <- function(claims_list,
                                          reinsurance,
                                          indices,
                                          first_orig_year,
                                          last_orig_year){
   # if reinsurance contains rows for younger origin years that last_orig_year, these rows must be deleted
   reinsurance <- reinsurance[reinsurance$Origin_year <= last_orig_year,]

   number_of_rows <- last_orig_year - first_orig_year + 1
   number_of_calendar_years <- NROW(indices)
   xl_indices_matrix <- matrix(nrow = number_of_rows,
                               ncol = number_of_calendar_years)
   for (current_row in 1:number_of_rows) {
      origin_year <- first_orig_year + current_row - 1
      row_in_reinsurance_df <- which(reinsurance$Origin_year == origin_year)
      # throw error if there is not exactly one row for that origin year in reinsurance
      if (length(row_in_reinsurance_df) == 0) {
         stop(paste("No row in dataframe reinsurance for origin year", origin_year))
      }
      if (length(row_in_reinsurance_df) > 1) {
         stop(paste("More than one row in dataframe reinsurance for origin year", origin_year))
      }
      indexation_year <- reinsurance$Base_year[row_in_reinsurance_df]
      margin_type <- as.character(reinsurance$Margin_type[row_in_reinsurance_df])
      margin <- reinsurance$Margin[row_in_reinsurance_df]
      if (!margin_type %in% c("FIC", "APK", "SIC", "none")) {
         stop(paste("Margin_type in dataframe reinsurance must be one of FIC, APK, SIC and none, not",
                    margin_type, "for origin year", origin_year))
      }
      if (margin_type == "FIC") {
         margin_type <- "APK"
         margin <- 0
      }

      if (indexation_year == 0 | margin_type == "none") {
         xl_indices_matrix[current_row,] <- rep(1, number_of_calendar_years)
      } else {
         start_position <- which(indices$Calendar_year == indexation_year)
         if (length(start_position) != 1 || start_position != indexation_year - indices$Calendar_year[1] + 1) {
            stop(paste("Base_year", indexation_year, "of origin year", origin_year,
                       "must be a calendar year in dataframe indices"))
         }
         cum_indices <- cumprod((1 + indices$Index_re)[start_position:NROW(indices)])
         if (margin_type == "APK") {
            xl_indices_matrix[current_row,] <- c(rep(1, indexation_year - indices$Calendar_year[1]),
                                                 ifelse(cum_indices >= (1 + margin),
                                                        cum_indices,
                                                        1))
         }

         if (margin_type == "SIC") {
            xl_indices_matrix[current_row,] <- c(rep(1, indexation_year - indices$Calendar_year[1]),
                                                 ifelse(cum_indices >= (1 + margin),
                                                        cum_indices/(1 + margin),
                                                        1))
         }
      }
   }

   rownames(xl_indices_matrix) <- first_orig_year:last_orig_year
   colnames(xl_indices_matrix) <- indices$Calendar_year

   # In some cases the needed origin years are older than first_orig_year. Those years have been used to generate
   # the xl_indices_matrix, but must now be deleted.
   xl_indices_per_claim <- xl_indices_matrix[c(as.character(claims_list$Origin_year)),
                                             colnames(xl_indices_matrix) >= first_orig_year,
                                             drop = FALSE]

   rownames(xl_indices_per_claim) <- claims_list$Claim_id
   return(xl_indices_per_claim)
}


#' Calculate reinsurer's payments for xl-treaty
#'
#' @description
#' Future and historic payments are binded per claim to calculate the reinsurer's payments. \cr
#' The marketwide very common indexation clause makes this slightly complicated, so
#' read the details section for further information.
#'
#' @param future_payments numeric matrix with one row per claim and 250 columns for future payments.
#' @param claims_list dataframe of claims generated with [generate_claims_list()].
#' @param history numeric matrix with one row per claim with historic payments, generated by [generate_history_per_claim()]. \cr
#' If generated in other ways, note that colnames must be the origin years. \cr
#' Rows are matched to `claims_list` by the claim ids in the rownames; without claim ids there they must have the same order.
#' @param reinsurance dataframe of reinsurance structures, see details.
#' @param indices dataframe for indexation, default NULL. See details of [prepare_data()].
#' Only one of `indices` and `xl_indices_per_claim` may be NULL.
#' @param xl_indices_per_claim numeric indexation matrix, default NULL. See details of [generate_xl_indices_per_claim()].
#' Only one of `indices` and `xl_indices_per_claim` may be NULL.
#' @param output desired output as character, one of `history`, `future` and `total`.
#'
#' @details
#'
#' This function uses historic and future payments per claim to derive the reinsurer's payments for the xl-treaty. \cr
#' The calculation becomes rather complicated as there are several common indexation clauses (also referred to as
#' Stability Clause or Inflation Clause), all of them with the idea of sharing the increase of claims payments due
#' to inflation during the long settlement of the claims between cedent and reinsurer. \cr
#' The basic types of clauses can be divided into European Index Clauses (EIC) and London Market Indexation Clause
#' (LMIC). This package does **not** support LMIC, but the most important EIC clauses! \cr \cr
#' For a layer C xs D and a large claim with payments \eqn{p_{i}} for development year i = 1,..., T and
#' reserves \eqn{r_{i}} at the end of development year i we define \eqn{a_{i} = z_{1} + … + z_{i} + r_{i}} as the
#' claims incurred at the end of development year i. For a given index series we call \eqn{I_{B}} the index for
#' base year B and \eqn{I_{i}} the index for development year i. The indexation clauses that are supported by this
#' package define the correction factors as follows: \cr \cr
#' 1. __APK__ (for german `Anpassungsklausel`) with margin \eqn{\alpha} (with \eqn{\alpha = 10%} in many cases):
#' \deqn{
#' f_{i} :=
#' \left\{
#'    \begin{array}{r}
#'       1 \qquad if \quad \frac{I_{i}}{I_{B}} < 1 + \alpha \\
#'       \frac{I_{B}}{I_{i}} \qquad if \quad  \frac{I_{i}}{I_{B}} \ge 1 + \alpha
#'    \end{array}
#' \right.
#' }
#' 2. __SIC__ (for `Severe Inflation Clause`) with margin \eqn{\alpha} (with \eqn{\alpha = 30%} in many cases):
#' \deqn{
#' f_{i} :=
#' \left\{
#'    \begin{array}{r}
#'       1 \qquad if \quad \frac{I_{i}}{I_{B}} < 1 + \alpha \\
#'       \frac{I_{B} \cdot (1+\alpha)}{I_{i}} \qquad if \quad  \frac{I_{i}}{I_{B}} \ge 1 + \alpha
#'    \end{array}
#' \right.
#' }

#' 3. __FIC__ (for `Full` or `Franchise Inflation Clause`):
#' \deqn{f_{i} := \frac{I_{B}}{I_{i}}}
#' In some cases FIC is also defined with a margin. But unlike in APK and SIC as soon as the cumulated index exceeds
#' the margin the index is applied to the former payments as well. As this happens in most claims in longtail lines of
#' business, only FIC without margin is implemented in this package which should be a reasonable simplification.
#'
#' With the payments and the latest reserve a stabilization factor per claim and per development year can be calculated by:
#' \deqn{F_{i} = \frac{z_{1} + \cdots + z_{i} + r_{i}}{f_{1}z_{1} + \cdots + f_{i}z_{i} + f_{i}r_{i}}}
#' and this leads to a stabilized prioririty and limit per claim and development year:
#' \deqn{C_{i}^{stab} \ xs \ D_{i}^{stab} \quad with \quad C_{i}^{stab} = F_{i}
#' \cdot C \ and \ D_{i}^{stab} = F_{i} \cdot D.}
#' __Note that this package does not forecast reserves (only reserve classes) and therefore reserves are not considered
#' in the application of the indexation clause.__ This leads to slight deviations from the real reinsurance cashflow during
#' the claim development but the effect should be not be significant. \cr \cr
#'
#' Considering these information the structure of the parameter dataframe `reinsurance` should be as follows: \cr
#' `reinsurance` must contain one row for each origin year that shall be considered even though no reinsurance may
#' have existed in some years and must consist of the following columns:
#'    + `Origin_year` \cr type: integer or numeric. Origin year of the reinsurance structure.
#'    + `Priority` \cr type: numeric. Unindexed priority (or retention) of the xl treaty.
#'    `Inf` means no xl cover for the origin year.
#'    + `Limit` \cr type: numeric. Unindexed limit of the xl treaty.
#'    + `Base_year` \cr type: integer or numeric. Base_year for the application of the indexation margin.
#'    Set this column to 0 if no indexation shall be considered or set Margin_type to "none".
#'    + `Margin_type` \cr type: character. Either "FIC", "SIC", "APK" or "none" for no indexation.
#'    + `Margin` \cr type: numeric. Margin \eqn{\alpha}, e.g. 0.1 for a margin of 10%. If Margin_type equals `FIC`, this
#'    column will be set to 0. If Margin_type equals `none`, this column will be ignored.
#'    + `Quota_share` \cr type: numeric. If a quota share reinsurance is to be considered, this must be the reinsurance share,
#'    e.g. 0.2 if the reinsurance pays 20% of each claim.
#'
#'
#' @return numeric matrix with one row per claim containing reinsurer's payments.
#' The number of columns depends on the `output` parameter.
#' @export
#'
#' @examples
#' # this example uses data provided with this package
#' # Create large claims list
#' extended_claims_data <- prepare_data(claims_data = minimal_claims_data_xmpl,
#'                                      indices = indices_xmpl,
#'                                      threshold = 400000,
#'                                      first_orig_year = 1989,
#'                                      last_orig_year = 2023,
#'                                      expected_year_of_growing_large = 3,
#'                                      reserve_classes = c(1, 200001, 400001, 700001, 1400001),
#'                                      pool_of_annuities = minimal_pool_of_annuities_xmpl)
#'
#' large_claims_list <- generate_claims_list(extended_claims_data = extended_claims_data,
#'                                           first_orig_year = 1989,
#'                                           last_orig_year = 2023)
#' # generate history
#' history <- generate_history_per_claim(extended_claims_data, "Cl_payment_cal", 1989, 2023)
#'
#' # generate future payments with fictive constant payments
#' # of 1.000.000 for 10 years for claim in row 10
#' future_payments <- matrix(0, nrow = NROW(history), ncol = 250)
#' future_payments[10, 1:10] <- 1e6
#'
#' # output "history"
#' xl_cashflow(future_payments = future_payments,
#'             claims_list = large_claims_list,
#'             history = history,
#'             reinsurance = reinsurance_xmpl,
#'             indices = indices_xmpl,
#'             output = "history")[10,]
#'
#' # output "future"
#' xl_cashflow(future_payments = future_payments,
#'             claims_list = large_claims_list,
#'             history = history,
#'             reinsurance = reinsurance_xmpl,
#'             indices = indices_xmpl,
#'             output = "future")[10,]
#'
#' # simple example, only one claim from origin year 2020
#' future_payments <- rbind(c(rep(5e5, 5), rep(0, 245)))
#' history <- rbind(rep(1e6, 4))
#' colnames(history) <- 2020:2023
#' claims_list <- data.frame(Claim_id = "Test1",
#'                           Origin_year = 2020,
#'                           Exit_reserve_class = 1,
#'                           Dev_year_since_large = 4,
#'                           Dev_year_of_growing_large = 1,
#'                           Large_since = 2020,
#'                           Cl_reserve = 5000000)
#' reinsurance <- reinsurance_xmpl[reinsurance_xmpl$Origin_year > 2019,]
#' reinsurance$Margin_type[1] <- "none"
#' reinsurance$Quota_share[1] <- 0
#'
#' xl_cashflow(future_payments = future_payments,
#'             claims_list = claims_list,
#'             history = history,
#'             reinsurance = reinsurance,
#'             indices = indices_xmpl,
#'             output = "total")[1,1:10]
#'


# Quota share of every origin year from first_orig_year to last_orig_year, in this order, whatever the order
# of the rows in reinsurance.
.quota_share_per_origin_year <- function(reinsurance, first_orig_year, last_orig_year) {
   orig_years <- first_orig_year:last_orig_year
   rows <- match(orig_years, reinsurance$Origin_year)
   if (anyNA(rows)) {
      stop(paste("No row in dataframe reinsurance for origin year", orig_years[is.na(rows)][1]))
   }
   reinsurance$Quota_share[rows]
}


# Brings the rows of history into the order of claims_list. The rows are matched by Claim_id if the rownames
# of history are claim ids, as from generate_history_per_claim(); otherwise they must already be in this order.
.align_history <- function(history, claims_list) {
   if (is.null(dim(history))) return(history) # NULL, or a vector for a single claim
   history_ids <- rownames(history)
   claim_ids <- as.character(claims_list$Claim_id)
   if (identical(history_ids, claim_ids)) return(history)

   rows <- match(claim_ids, history_ids, nomatch = 0L)
   if (all(rows == 0L)) { # no rownames, or rownames that are no claim ids
      if (nrow(history) != NROW(claims_list)) {
         stop("claims_list and history must have one row per claim")
      }
      return(history)
   }
   if (any(rows == 0L)) {
      stop(paste("No row in history for claim", claim_ids[rows == 0L][1]))
   }
   if (anyDuplicated(history_ids[history_ids %in% claim_ids]) > 0L) {
      stop("At least one claim is included more than once in history")
   }
   history[rows, , drop = FALSE]
}


# Yearly payments of the xl layer, cumulated, from the cumulative payments and the cumulative payments
# divided by their index. Priority and limit are indexed with the ratio of the two.
.xl_layer <- function(cum_gross, cum_indexed, priority, limit, quota_factor) {
   if (length(cum_gross) > 0L && min(cum_gross, cum_indexed) > 0) {
      adj_factor <- cum_gross / cum_indexed
   } else {
      cum_gross <- pmax(cum_gross, 0)
      cum_indexed <- pmax(cum_indexed, 0)
      idx <- which(cum_gross > 0)
      adj_factor <- rep(1, length(cum_gross))
      adj_factor[idx] <- cum_gross[idx] / cum_indexed[idx]
   }
   # pmin.int() and pmax.int() drop the dimensions, but save the time that pmin() and pmax() need to keep them
   layer <- pmax.int(pmin.int(cum_gross * quota_factor - priority * adj_factor, limit * adj_factor), 0)
   attributes(layer) <- attributes(cum_gross)
   layer
}


# The part of the xl calculation that depends only on the claims' origin years and the treaty, one value
# per claim. min_index is the smallest index, for the bound in .xl_rows().
.xl_treaty <- function(claims_list, reinsurance, xl_indices_per_claim) {
   if (!all(is.finite(xl_indices_per_claim)) || any(xl_indices_per_claim <= 0)) {
      stop("xl_indices_per_claim must contain positive finite values")
   }

   origin_years <- match(claims_list$Origin_year, reinsurance$Origin_year)
   if (anyNA(origin_years)) {
      stop(paste("No row in dataframe reinsurance for origin year",
                 claims_list$Origin_year[is.na(origin_years)][1]))
   }
   priority <- reinsurance$Priority[origin_years]
   limit <- reinsurance$Limit[origin_years]
   quota_share <- reinsurance$Quota_share[origin_years]
   # an unlimited layer has Limit Inf, a year without xl cover may have Priority Inf
   if (anyNA(priority) || any(priority == -Inf) || anyNA(limit) || !all(is.finite(quota_share))) {
      stop("Priority in dataframe reinsurance must not be NA or -Inf, Limit must not be NA, Quota_share must be finite")
   }

   list(priority = priority,
        limit = limit,
        quota_factor = 1 - quota_share,
        min_index = do.call(pmin, lapply(seq_len(ncol(xl_indices_per_claim)),
                                         function(year) xl_indices_per_claim[, year])))
}


# What the future xl share needs from the history: the unclamped cumulative sums and the xl layer at its
# end. rowSums() gives the last value of inc2cum() without the cumulation.
.xl_history_end <- function(history, xl_indices_history, treaty) {
   cum_gross_end <- rowSums(history)
   cum_indexed_end <- rowSums(history / xl_indices_history)
   list(cum_gross_end = cum_gross_end,
        cum_indexed_end = cum_indexed_end,
        y_history_end = .xl_layer(cum_gross_end, cum_indexed_end,
                                  treaty$priority, treaty$limit, treaty$quota_factor))
}


# Prepare the constant history part of the XL calculation once per run: the history is the same in every
# realisation.
.xl_prepare_state <- function(history,
                              claims_list,
                              reinsurance,
                              xl_indices_per_claim) {
   if (!is.matrix(history) || !is.numeric(history) || !all(is.finite(history))) {
      stop("history must be a numeric matrix with finite values")
   }
   if (NROW(claims_list) != nrow(history)) {
      stop("claims_list and history must have one row per claim")
   }
   if (!is.matrix(xl_indices_per_claim) || nrow(xl_indices_per_claim) != nrow(history) ||
       ncol(xl_indices_per_claim) < ncol(history)) {
      stop("xl_indices_per_claim must have one row per claim and a column for every calendar year of history")
   }
   treaty <- .xl_treaty(claims_list, reinsurance, xl_indices_per_claim)

   xl_indices_history <- xl_indices_per_claim[, seq_len(ncol(history)), drop = FALSE]
   y_history <- .xl_layer(inc2cum(history), inc2cum(history / xl_indices_history),
                          treaty$priority, treaty$limit, treaty$quota_factor)

   # the future starts from the sums at the end of the history, instead of cumulating history plus future
   # row by row again in every realisation
   c(treaty,
     .xl_history_end(history, xl_indices_history, treaty),
     list(xl_history = cum2inc(y_history)))
}


# Cumulates a matrix column by column, starting at start (one value per row).
.cumulate_from <- function(start, increments) {
   out <- matrix(0, nrow = nrow(increments), ncol = ncol(increments))
   acc <- start
   for (j in seq_len(ncol(increments))) {
      acc <- acc + increments[, j]
      out[, j] <- acc
   }
   out
}


# Claims whose future payments can reach the xl layer; all others have no future xl share. The layer pays once the
# indexed cumulative payments after quota share exceed the priority. They stay below a bound that counts every
# payment as positive (absolute: one sum per claim) and divides by the smallest index. In the full example data
# about 100 of 788 claims are left; a claim with an xl share from the history is always one of them. The margin
# covers rounding.
.xl_rows <- function(absolute, xl_state, payments) {
   # the sums are finite only if every payment is, but they can also overflow
   if (!all(is.finite(absolute)) && !all(is.finite(payments))) {
      stop("future_payments must contain finite values")
   }
   reach <- (abs(xl_state$cum_indexed_end) + absolute / xl_state$min_index) * abs(xl_state$quota_factor)
   which(absolute > 0 & reach >= xl_state$priority * (1 - 1e-9))
}


# Future xl share of the claims in rows (from .xl_rows()). payments has one row for each of them, xl_state and
# xl_indices_future (one column per future year) one per claim. Returns rows and a block with one row for each of
# them; the block ends with the last year with a payment, after which the xl share is 0.
.xl_future <- function(payments, xl_state, xl_indices_future, rows) {
   if (length(rows) == 0L) {return(list(rows = rows, block = matrix(0, nrow = 0, ncol = 0)))}
   # (a claim payment and an annuity can cancel each other, then no payment is left)
   last_column <- (max(which(payments != 0), 1L) - 1L) %/% length(rows) + 1L
   used <- seq_len(last_column)
   payments <- payments[, used, drop = FALSE]

   # cumulate column by column from the end of the history. The same sums as inc2cum() over history
   # plus future, but in double instead of the long-double accumulation of cumsum(): the sums differ in
   # the last digit, the xl cell (difference at the priority) by up to about 2e-10 relative, measured
   # in archive/benchmarks/issue-18.
   block <- .xl_layer(
      .cumulate_from(xl_state$cum_gross_end[rows], payments),
      .cumulate_from(xl_state$cum_indexed_end[rows], payments / xl_indices_future[rows, used, drop = FALSE]),
      xl_state$priority[rows], xl_state$limit[rows], xl_state$quota_factor[rows])
   list(rows = rows,
        block = block - cbind(xl_state$y_history_end[rows], block[, -last_column, drop = FALSE]))
}


xl_cashflow <- function(future_payments,
                        claims_list,
                        history,
                        reinsurance,
                        indices = NULL,
                        xl_indices_per_claim = NULL,
                        output = "future"){

   # if xl_indices_per_claim is not NULL it will be used in this function
   # otherwise it must be created with claims_list, reinsurance and indices
   if (is.null(indices) & is.null(xl_indices_per_claim)) {
      stop("One of the parameters indices and xl_indices_per_claim has to be not NULL")
   }

   if (!output %in% c("future", "history", "total")) {
      output <- "future"
      warning("Parameter 'output' not valid and set to 'future'")
   }

   history <- .align_history(history, claims_list)

   first_orig_year <- min(as.integer(colnames(history)))
   last_orig_year <- max(as.integer(colnames(history)))

   if (is.null(xl_indices_per_claim)) {
      xl_indices_per_claim <- generate_xl_indices_per_claim(claims_list = claims_list,
                                                            reinsurance = reinsurance,
                                                            indices = indices,
                                                            first_orig_year = first_orig_year,
                                                            last_orig_year = last_orig_year)}

   historical_columns <- ncol(history)
   if (!is.matrix(future_payments) || !is.numeric(future_payments) || nrow(future_payments) != nrow(history) ||
       ncol(xl_indices_per_claim) != historical_columns + ncol(future_payments)) {
      stop("future_payments must have one row per claim, and xl_indices_per_claim a column for every calendar year of history and future_payments")
   }
   xl_state <- .xl_prepare_state(history = history,
                                 claims_list = claims_list,
                                 reinsurance = reinsurance,
                                 xl_indices_per_claim = xl_indices_per_claim)
   rows <- .xl_rows(rowSums(abs(future_payments)), xl_state, future_payments)
   xl <- .xl_future(future_payments[rows, , drop = FALSE], xl_state,
                    xl_indices_per_claim[, -seq_len(historical_columns), drop = FALSE], rows)

   # with the names of history and future_payments
   total <- cbind(history, future_payments)
   total[] <- 0
   total[, seq_len(historical_columns)] <- xl_state$xl_history
   total[rows, historical_columns + seq_len(ncol(xl$block))] <- xl$block

   switch(output,
          history = total[, seq_len(historical_columns), drop = FALSE],
          future = total[, -seq_len(historical_columns), drop = FALSE],
          total = total)
}
