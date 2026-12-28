# Zwei Ergebnisdateien aus run.R rekursiv vergleichen.
# Rscript benchmarks/differential/compare.R <ref.rds> <cand.rds> [--tol=1e-4]
args <- commandArgs(trailingOnly = TRUE)
tol_arg <- grep("^--tol=", args, value = TRUE)
tol <- if (length(tol_arg)) as.numeric(sub("^--tol=", "", tol_arg[1])) else 1e-4
files <- args[!grepl("^--", args)]
if (length(files) != 2L) {
   stop("Usage: compare.R <ref.rds> <cand.rds> [--tol=1e-4]")
}
ref_file <- files[1]
cand_file <- files[2]
# Beide Dateien nacheinander in Einzeleintraege in tempdir() auslagern;
# so liegt nie der gesamte entpackte Inhalt beider Dateien gleichzeitig im RAM.
split_result_file <- function(path) {
   obj <- readRDS(path)
   if (is.null(obj$results)) {
      stop("Both input files must be run.R result files with a results list")
   }
   dir <- tempfile("differential-compare-")
   dir.create(dir)
   files <- list()
   seeds <- list()
   counter <- 0L
   for (nm in names(obj$results)) {
      port <- obj$results[[nm]]
      files[[nm]] <- list()
      seeds[[nm]] <- names(port)
      for (key in names(port)) {
         counter <- counter + 1L
         filename <- file.path(dir, sprintf("%06d.rds", counter))
         saveRDS(port[[key]], filename, compress = TRUE)
         files[[nm]][[key]] <- filename
      }
   }
   list(dir = dir, files = files, seeds = seeds, names = names(obj$results))
}
ref_split <- split_result_file(ref_file)
invisible(gc())
cand_split <- split_result_file(cand_file)
invisible(gc())

err_text <- function(x) {
   if (is.null(x) || !length(x)) "<none>" else paste(as.character(x), collapse = " ")
}

combine_result <- function(r1, r2) {
   list(max_rel = max(r1$max_rel, r2$max_rel),
        mismatches = c(r1$mismatches, r2$mismatches))
}

# Vergleicht Struktur (Attribute, Namen, Laengen, Klassen) und Werte;
# Doubles duerfen relativ um höchstens tol abweichen, alles andere exakt.
compare_obj <- function(a, b, path, tol) {
   max_rel <- 0
   mismatches <- character()
   add_mismatch <- function(message) {
      mismatches <<- c(mismatches, paste0(path, ": ", message))
   }
   add_rel <- function(value) {
      max_rel <<- max(max_rel, value)
   }
   result <- function() list(max_rel = max_rel, mismatches = mismatches)

   if (identical(a, b)) return(list(max_rel = 0, mismatches = character()))
   if (is.null(a) || is.null(b)) {
      add_mismatch(paste0("NULL vs ", if (is.null(a)) class(b)[1] else class(a)[1]))
      add_rel(Inf)
      return(result())
   }
   if (!identical(class(a), class(b))) {
      add_mismatch(paste0("class differs: ",
                          paste(class(a), collapse = ","), " vs ",
                          paste(class(b), collapse = ",")))
      add_rel(Inf)
   }
   if (!identical(typeof(a), typeof(b))) {
      add_mismatch(paste0("typeof differs: ", typeof(a), " vs ", typeof(b)))
      add_rel(Inf)
      return(result())
   }
   if (is.environment(a) || is.function(a) || is.language(a)) {
      add_mismatch("non-data object differs")
      add_rel(Inf)
      return(result())
   }

   attrs_a <- attributes(a)
   attrs_b <- attributes(b)
   names_a <- if (is.null(attrs_a)) character() else names(attrs_a)
   names_b <- if (is.null(attrs_b)) character() else names(attrs_b)
   if (!setequal(names_a, names_b)) {
      add_mismatch(paste0("attribute names differ: [",
                          paste(names_a, collapse = ","), "] vs [",
                          paste(names_b, collapse = ","), "]"))
      add_rel(Inf)
   }
   for (attr_name in intersect(names_a, names_b)) {
      sub <- compare_obj(attrs_a[[attr_name]], attrs_b[[attr_name]],
                         paste0(path, "@", attr_name), tol)
      max_rel <- max(max_rel, sub$max_rel)
      mismatches <- c(mismatches, sub$mismatches)
   }

   if (is.list(a)) {
      if (!is.list(b)) {
         add_mismatch("list vs non-list")
         add_rel(Inf)
         return(result())
      }
      if (length(a) != length(b)) {
         add_mismatch(paste0("length differs: ", length(a), " vs ", length(b)))
         add_rel(Inf)
      }
      names_list_a <- names(a)
      names_list_b <- names(b)
      if (!identical(names_list_a, names_list_b)) {
         add_mismatch("list names differ")
         add_rel(Inf)
      }
      common_len <- min(length(a), length(b))
      if (common_len > 0L) {
         labels <- if (!is.null(names_list_a)) {
            names_list_a[seq_len(common_len)]
         } else {
            as.character(seq_len(common_len))
         }
         labels[is.na(labels) | !nzchar(labels)] <-
            as.character(which(is.na(labels) | !nzchar(labels)))
         for (i in seq_len(common_len)) {
            sub <- compare_obj(a[[i]], b[[i]],
                               paste0(path, "$", labels[i]), tol)
            max_rel <- max(max_rel, sub$max_rel)
            mismatches <- c(mismatches, sub$mismatches)
         }
      }
      return(result())
   }

   if (is.atomic(a)) {
      if (!is.atomic(b)) {
         add_mismatch("atomic vs non-atomic")
         add_rel(Inf)
         return(result())
      }
      if (length(a) != length(b)) {
         add_mismatch(paste0("length differs: ", length(a), " vs ", length(b)))
         add_rel(Inf)
         return(result())
      }
      if (identical(typeof(a), "double")) {
         na_a <- is.na(a)
         na_b <- is.na(b)
         nan_a <- is.nan(a)
         nan_b <- is.nan(b)
         inf_a <- is.infinite(a)
         inf_b <- is.infinite(b)
         if (!identical(na_a, na_b) || !identical(nan_a, nan_b) ||
             !identical(inf_a, inf_b)) {
            add_mismatch("NA/NaN/Inf positions differ")
            add_rel(Inf)
            return(result())
         }
         if (any(inf_a) && !identical(a[inf_a], b[inf_b])) {
            add_mismatch("Inf sign differs")
            add_rel(Inf)
            return(result())
         }
         finite <- !na_a & !inf_a
         if (any(finite)) {
            av <- a[finite]
            bv <- b[finite]
            zero <- av == 0 & bv == 0
            diff <- abs(av - bv)
            denom <- pmax(abs(av), abs(bv))
            rel <- numeric(length(av))
            rel[zero] <- 0
            nonzero <- !zero
            rel[nonzero] <- diff[nonzero] / denom[nonzero]
            add_rel(max(rel))
         }
      } else {
         values_a <- a
         values_b <- b
         attributes(values_a) <- NULL
         attributes(values_b) <- NULL
         if (!identical(values_a, values_b)) {
            add_mismatch("non-double values differ")
            add_rel(Inf)
         }
      }
      return(result())
   }

   add_mismatch(paste0("unsupported object type: ", typeof(a)))
   add_rel(Inf)
   result()
}

rows <- list()
add_row <- function(portfolio, seed, step, max_rel, status, mismatches = "") {
   rows[[length(rows) + 1L]] <<- data.frame(
      portfolio = portfolio,
      seed = seed,
      step = step,
      max_rel = max_rel,
      status = status,
      mismatches = mismatches,
      stringsAsFactors = FALSE)
}

failed <- FALSE
portfolios <- unique(c(ref_split$names, cand_split$names))
portfolios_compared <- 0L
entries_compared <- 0L
worst <- 0
worst_at <- "none"
invalid_entries <- 0L
invalid_list <- character()
mismatch_entries <- 0L

for (nm in portfolios) {
   has_ref <- nm %in% ref_split$names
   has_cand <- nm %in% cand_split$names
   if (!has_ref || !has_cand) {
      line <- sprintf("%-34s %-8s %-22s max_rel=%-10s %s",
                      nm, "-", "portfolio", "Inf",
                      if (!has_ref) "MISSING_IN_REF" else "MISSING_IN_CAND")
      cat(line, "\n", sep = "")
      add_row(nm, "-", "portfolio", Inf, "structure",
              if (!has_ref) "missing in ref" else "missing in cand")
      failed <- TRUE
      mismatch_entries <- mismatch_entries + 1L
      if (!is.infinite(worst)) {
         worst <- Inf
         worst_at <- paste(nm, "-", "portfolio", sep = "/")
      }
      next
   }
   portfolios_compared <- portfolios_compared + 1L
   seed_keys <- unique(c(ref_split$seeds[[nm]], cand_split$seeds[[nm]]))
   entries_compared <- entries_compared +
      length(intersect(ref_split$seeds[[nm]], cand_split$seeds[[nm]]))
   for (key in seed_keys) {
      ref_entry_file <- ref_split$files[[nm]][[key]]
      cand_entry_file <- cand_split$files[[nm]][[key]]
      a <- if (!is.null(ref_entry_file)) readRDS(ref_entry_file) else NULL
      b <- if (!is.null(cand_entry_file)) readRDS(cand_entry_file) else NULL
      if (is.null(a) || is.null(b)) {
         line <- sprintf("%-34s %-8s %-22s max_rel=%-10s %s",
                         nm, key, "entry", "Inf",
                         if (is.null(a)) "MISSING_IN_REF" else "MISSING_IN_CAND")
         cat(line, "\n", sep = "")
         add_row(nm, key, "entry", Inf, "structure",
                 if (is.null(a)) "missing in ref" else "missing in cand")
         failed <- TRUE
         mismatch_entries <- mismatch_entries + 1L
         worst <- Inf
         worst_at <- paste(nm, key, "entry", sep = "/")
         next
      }
      status_a <- if (is.null(a$status)) "ok" else a$status
      status_b <- if (is.null(b$status)) "ok" else b$status
      if (!identical(status_a, "ok") || !identical(status_b, "ok")) {
         same_status <- identical(status_a, status_b)
         same_error <- identical(a$error, b$error)
         # Nur gleich abgelehnte Eingaben gelten als Uebereinstimmung; ein
         # Absturz beider Staende verdeckt fehlende Abdeckung und zaehlt als Fehler.
         if (same_status && same_error && identical(status_a, "invalid")) {
            status_label <- paste0(status_a, "_AGREE")
            dev <- 0
            mismatched <- ""
            ok <- TRUE
         } else {
            both_same <- same_status && same_error
            status_label <- if (both_same) "ERROR_BOTH" else "STATUS_MISMATCH"
            dev <- Inf
            mismatched <- sprintf("status/error %s: %s/%s vs %s/%s",
                                  if (both_same) "same, not comparable" else "differ",
                                  status_a, err_text(a$error),
                                  status_b, err_text(b$error))
            ok <- FALSE
            failed <- TRUE
            mismatch_entries <- mismatch_entries + 1L
            worst <- Inf
            worst_at <- paste(nm, key, "status", sep = "/")
         }
         if (identical(status_a, "invalid") || identical(status_b, "invalid")) {
            invalid_entries <- invalid_entries + 1L
            invalid_list <- c(invalid_list,
                              sprintf("%s/%s: %s", nm, key, err_text(a$error)))
         }
         line <- sprintf("%-34s %-8s %-22s max_rel=%-10.3g %s%s",
                         nm, key, "status", dev, status_label,
                         if (length(mismatched) && nzchar(mismatched[1])) {
                            paste0(" ", mismatched)
                         } else "")
         cat(line, "\n", sep = "")
         add_row(nm, key, "status", dev, status_label, mismatched)
         next
      }

      steps_a <- c(if (!is.null(a$pipeline)) a$pipeline else list(),
                   list(result = a$result, seed = a$seed))
      steps_b <- c(if (!is.null(b$pipeline)) b$pipeline else list(),
                   list(result = b$result, seed = b$seed))
      step_names <- unique(c(names(steps_a), names(steps_b)))
      for (step in step_names) {
         in_a <- step %in% names(steps_a)
         in_b <- step %in% names(steps_b)
         if (!in_a || !in_b) {
            cmp <- list(max_rel = Inf,
                        mismatches = paste0(nm, "/", key, "/", step,
                                            ": missing in ",
                                            if (!in_a) "ref" else "cand"))
         } else {
            cmp <- compare_obj(steps_a[[step]], steps_b[[step]],
                               paste0(nm, "/", key, "/", step), tol)
         }
         step_ok <- length(cmp$mismatches) == 0L &&
            is.finite(cmp$max_rel) && cmp$max_rel <= tol
         status_label <- if (step_ok) "ok" else {
            if (length(cmp$mismatches)) "structure" else "deviation"
         }
         if (!step_ok) {
            failed <- TRUE
            mismatch_entries <- mismatch_entries + 1L
         }
         if (cmp$max_rel > worst ||
             (is.infinite(cmp$max_rel) && !is.infinite(worst))) {
            worst <- cmp$max_rel
            worst_at <- paste(nm, key, step, sep = "/")
         }
         line <- sprintf("%-34s %-8s %-22s max_rel=%-10.3g %s",
                         nm, key, step, cmp$max_rel, status_label)
         cat(line, "\n", sep = "")
         if (length(cmp$mismatches)) {
            cat("   ", paste(utils::head(cmp$mismatches, 3L), collapse = " | "), "\n")
         }
         add_row(nm, key, step, cmp$max_rel, status_label,
                 paste(utils::head(cmp$mismatches, 5L), collapse = "; "))
      }
   }
}

csv_file <- paste0(sub("\\.rds$", "", cand_file, ignore.case = TRUE),
                   "_compare.csv")
if (length(rows)) {
   rows_df <- do.call(rbind, rows)
} else {
   rows_df <- data.frame(portfolio = character(), seed = character(),
                         step = character(), max_rel = numeric(),
                         status = character(), mismatches = character(),
                         stringsAsFactors = FALSE)
}
write.csv(rows_df, csv_file, row.names = FALSE)

cat(sprintf("SUMMARY portfolios=%d entries=%d invalid=%d worst=%.3g worst_at=%s mismatches=%d csv=%s\n",
            portfolios_compared, entries_compared, invalid_entries, worst,
            worst_at, mismatch_entries, basename(csv_file)))
if (length(invalid_list)) {
   cat("INVALID:\n")
   for (line in unique(invalid_list)) cat("  ", line, "\n")
}
unlink(c(ref_split$dir, cand_split$dir), recursive = TRUE)
quit(status = if (failed) 1L else 0L)
