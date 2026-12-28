x <- matrix(c(10, 5, 30, 5, 60, 25), nrow = 2)
x
cbind(x[, 1], x[, -1, drop = FALSE] - x[, -ncol(x), drop = FALSE])
