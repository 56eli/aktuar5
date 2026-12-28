history <- matrix(1:4, 2, dimnames = list(c("B", "A"), c("2022", "2023")))
history
history[match(c("A", "B"), rownames(history)), , drop = FALSE]
