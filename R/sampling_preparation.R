# The pools of generate_pools() as vectors to sample from. The lists of pools per reserve class and development
# year are easy to read, but do not allow vectorised sampling. Hence all pools are written one after another,
# ordered by development year 2, 3, ..., start_of_tail (the tail pools) and within a year by reserve class 0, 1,
# .... So the pool of a claim has the number (development year - 2) * number of reserve classes + reserve
# class + 1.
#
# Returns a list with one entry per pool:
#   start    number of rows before the pool
#   size     number of rows of the pool
# and one entry per row of the pools (annuity_indices: matrix with five columns):
#   payment, reserve_class, annuity_indices
#   next_pool        number of the pool a claim is in one year after it has drawn this row
#   next_pool_open   the same, but 0 if the claim is closed then
#   has_payment, has_annuity     does the row have a payment, a new annuity?
#   has_event        does it have any of them or a reserve class over 0? Most rows of the pools of class 0 do not.
# A missing payment counts as payment, so that it shows up in the result.
.pool_table <- function(pools, start_of_tail, number_of_reserve_classes) {
   pretail_years <- seq_len(start_of_tail - 2)
   if (length(pools[[1]]) != number_of_reserve_classes || length(pools[[2]]) != number_of_reserve_classes ||
       any(lengths(pools[[1]]) != start_of_tail - 2)) {
      stop("pools must have one pool per reserve class and development year before start_of_tail, and one tail pool per reserve class")
   }
   all_pools <- c(unlist(lapply(pretail_years, function(year) lapply(unname(pools[[1]]), `[[`, year)),
                         recursive = FALSE),
                  unname(pools[[2]]))

   # (generate_pools() never returns an empty pool, it adds a dummy row instead)
   columns <- lapply(all_pools, function(pool) {
      pool_columns <- unclass(pool)[1:7]
      if (NROW(pool) < 1 || length(pool) < 7 || !all(vapply(pool_columns, is.numeric, logical(1)))) {
         stop("each pool must have at least one row and seven numeric columns")
      }
      pool_columns
   })
   column <- function(k) as.double(unlist(lapply(columns, `[[`, k), use.names = FALSE))
   size <- vapply(all_pools, NROW, integer(1))

   payment <- column(1)
   reserve_class <- column(2)
   if (!all(reserve_class %in% (seq_len(number_of_reserve_classes) - 1))) {
      stop("Exit_reserve_class in pools must be a whole number from 0 to the number of reserve classes")
   }
   annuity_indices <- vapply(3:7, column, payment)
   dim(annuity_indices) <- c(length(payment), 5L)
   has_payment <- is.na(payment) | payment != 0
   has_annuity <- rowSums(annuity_indices > 0, na.rm = TRUE) > 0
   # number of the next year's class 0 pool; claims stay in the tail pools
   next_year <- pmin((seq_along(size) - 1) %/% number_of_reserve_classes + 1, start_of_tail - 2)
   next_pool <- as.integer(rep.int(next_year, size) * number_of_reserve_classes + reserve_class + 1)
   list(start = cumsum(size) - size,
        size = size,
        payment = payment,
        reserve_class = reserve_class,
        annuity_indices = annuity_indices,
        next_pool = next_pool,
        next_pool_open = ifelse(reserve_class != 0, next_pool, 0L),
        has_payment = has_payment,
        has_annuity = has_annuity,
        has_event = has_payment | has_annuity | reserve_class != 0)
}
