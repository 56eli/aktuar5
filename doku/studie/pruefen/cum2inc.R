library(sicr)

alt <- function(x) cbind(x[, 1], t(diff(t(x))))
neu <- function(x) cbind(x[, 1], x[, -1, drop = FALSE] - x[, -ncol(x), drop = FALSE])

# so groß wie in einer Realisierung: 788 Schäden, 285 Jahre
kumuliert <- inc2cum(matrix(rexp(788 * 285), nrow = 788))
system.time(for (i in 1:100) alt(kumuliert))
system.time(for (i in 1:100) neu(kumuliert))
identical(alt(kumuliert), neu(kumuliert))
