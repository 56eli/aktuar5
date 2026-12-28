# one row per top-level function: version, name, file, loc, cc, body md5, called names, first and last source line
args <- commandArgs(TRUE)
out <- list()
for (i in seq(1, length(args) - 1, 2)) {
  ver <- args[i]; d <- args[i + 1]
  for (f in sort(list.files(d, "\\.R$", full.names = TRUE), method = "radix")) {
    ex <- tryCatch(parse(f, keep.source = FALSE), error = function(e) NULL)
    # a second parse keeps the source lines; the first stays source-free so the body fingerprint ignores comments
    sr <- attr(parse(f, keep.source = TRUE), "srcref")
    for (k in seq_along(ex)) if (is.call(e <- ex[[k]]) && as.character(e[[1]]) %in% c("<-", "=") &&
                      is.call(e[[3]]) && identical(e[[3]][[1]], as.name("function"))) {
      dp <- deparse(e[[3]], width.cutoff = 500L)
      pd <- getParseData(parse(text = dp, keep.source = TRUE))
      cc <- 1 + sum(pd$token %in% c("IF", "FOR", "WHILE", "REPEAT", "AND2", "OR2")) +
        sum(pd$text %in% c("ifelse", "switch"))
      tf <- tempfile(); writeLines(dp, tf)
      out[[length(out) + 1]] <- data.frame(
        ver = ver, fn = as.character(e[[2]]), file = basename(f),
        loc = length(deparse(e[[3]])), cc = cc, md5 = unname(tools::md5sum(tf)),
        calls = paste(unique(all.names(e[[3]])), collapse = " "),
        l0 = sr[[k]][1], l1 = sr[[k]][3])
      unlink(tf)
    }
  }
}
r <- do.call(rbind, out)
write.table(r, stdout(), row.names = FALSE, sep = "\t", quote = FALSE)
