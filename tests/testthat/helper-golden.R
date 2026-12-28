# Stable, exact hash of an R object (including attributes) for golden tests.
# Reference hashes in the tests were captured from sicr 1.1.1 (commit 07870997)
# on R 4.3.3 with serialize(..., version = 2L). serialize() writes the running
# R version into bytes 7 to 10; they are set to 4.3.3, so the hashes hold for
# every R version.
#
# Tolerance for changes that only round differently (issue 18) and for
# platforms that differ in the last bits (sum() and cumsum() accumulate in long
# double: 80-bit on x86, 128-bit on aarch64) or in NaN sign bits: for each
# golden whose bits differ, golden-fingerprints.rds holds a compact fingerprint
# of the 1.1.1 object (written by benchmarks/golden-fingerprints.R).
# When the exact hash is unknown, golden_hash() returns the 1.1.1 hash whose
# fingerprint matches within golden_tolerance, so the expectations keep naming
# 1.1.1 hashes. Fingerprints cover double arrays and lists of columns (data
# frames); everything else, including every .Random.seed, stays bit-exact.
# Fingerprints also cover what R 4.6 stores differently for the same content,
# see .golden_canonical().
golden_tolerance <- 1e-8

.golden_md5 <- function(x) {
   path <- tempfile()
   on.exit(unlink(path), add = TRUE)
   bytes <- serialize(x, NULL, version = 2L)
   bytes[7:10] <- as.raw(c(0, 4, 3, 3))
   writeBin(bytes, path)
   unname(tools::md5sum(path))
}

# The content of an object without what depends on the R version: the order of
# the attributes, the class "xtabs" that `[` keeps since R 4.6, and the flag of
# vectors that were grown by assignment (x[seq_along(x)] is a new vector).
.golden_canonical <- function(x) {
   if (!is.atomic(x) && !is.list(x)) return(x)
   att <- attributes(x)
   if (inherits(x, "table")) att$class <- setdiff(att$class, "xtabs")
   x <- unclass(x)
   attributes(x) <- NULL
   list(if (is.list(x)) lapply(x, .golden_canonical) else x[seq_along(x)],
        lapply(att[order(as.character(names(att)))], .golden_canonical))
}

# Structure (class, dims, names, attributes, every non-double column, and the
# positions of NA, NaN and +-Inf) exactly, finite values as 16 fixed weighted
# sums plus sum(abs(x)): a value change of relative size d moves the sums by
# about d * sum(abs(x)), as sensitive as all.equal(). NA and NaN are coded as 1
# and 2, so their platform-specific bit patterns do not enter the hash.
.golden_blank <- function(v) {
   if (!is.double(v)) return(v)
   nan <- is.nan(v)
   na <- is.na(v) & !nan
   v[is.finite(v)] <- 0
   v[na] <- 1
   v[nan] <- 2
   v
}

.golden_doubles <- function(x) {
   if (is.double(x)) return(as.vector(x))
   if (!is.list(x)) return(numeric(0))
   # Top-level double columns only, matching golden_skeleton().
   c(numeric(0), unlist(lapply(unname(x), function(v) if (is.double(v)) as.vector(v)),
                        use.names = FALSE))
}

golden_skeleton <- function(x) {
   skeleton <- if (is.list(x)) {
      out <- lapply(x, .golden_blank)
      attributes(out) <- attributes(x)
      out
   } else .golden_blank(x)
   .golden_md5(.golden_canonical(skeleton))
}

golden_fingerprint <- function(x, skeleton = golden_skeleton(x)) {
   v <- .golden_doubles(x)
   v[!is.finite(v)] <- 0
   i <- seq_along(v)
   weights <- sqrt(c(2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37, 41, 43, 47, 53))
   list(skeleton = skeleton,
        scale = sum(abs(v)),
        sums = vapply(weights, function(a) sum(v * ((i * a) %% 1 - 0.5)), numeric(1)))
}

.golden_fingerprints <- local({
   cache <- NULL
   function() {
      if (is.null(cache)) {
         path <- testthat::test_path("golden-fingerprints.rds")
         cache <<- if (file.exists(path)) readRDS(path) else list()
      }
      cache
   }
})

golden_hash <- function(x) {
   h <- .golden_md5(x)
   refs <- .golden_fingerprints()
   if (length(refs) == 0L || h %in% names(refs)) return(h)
   # The skeleton is cheap; the sums are only worth computing on a match.
   skeleton <- golden_skeleton(x)
   candidates <- Filter(function(ref) identical(ref$skeleton, skeleton), refs)
   if (length(candidates) == 0L) return(h)
   fp <- golden_fingerprint(x, skeleton)
   for (ref_hash in names(candidates)) {
      ref <- candidates[[ref_hash]]
      limit <- golden_tolerance * max(ref$scale, .Machine$double.xmin)
      if (abs(fp$scale - ref$scale) <= limit &&
          all(abs(fp$sums - ref$sums) <= limit)) {
         return(ref_hash)
      }
   }
   h
}
