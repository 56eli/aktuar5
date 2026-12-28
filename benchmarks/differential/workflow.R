# Ablauf der Vignette und Eingabevarianten mit einer Bibliothek rechnen.
# Rscript benchmarks/differential/workflow.R --lib=<lib> --out=<datei.rds> [--only=vignette,varianten]
# Die Ausgabedatei hat das Format von run.R und wird mit compare.R verglichen.
args <- commandArgs(trailingOnly = TRUE)
arg <- function(name, default = "") {
   hit <- grep(paste0("^--", name, "="), args, value = TRUE)
   if (length(hit)) sub("^--[^=]+=", "", hit[1]) else default
}
script_path <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
root <- normalizePath(file.path(dirname(script_path), "..", ".."), mustWork = TRUE)
lib <- arg("lib")
out_file <- arg("out")
if (!nzchar(lib) || !nzchar(out_file)) {
   stop("Usage: workflow.R --lib=<lib> --out=<file.rds> [--only=vignette,varianten]")
}
parts <- strsplit(arg("only", "vignette,varianten"), ",", fixed = TRUE)[[1]]
.libPaths(c(normalizePath(lib, mustWork = TRUE), .libPaths()))
suppressPackageStartupMessages({
   library(sicr)
   library(dplyr)
})
pdf(NULL)

results <- list()
# Einen Eintrag rechnen: Ergebnis, Warnungen und Zufallszahlenstand festhalten.
record <- function(name, expr, seed = NULL) {
   warned <- character()
   if (!is.null(seed)) set.seed(seed)
   value <- tryCatch(
      withCallingHandlers({
         capture.output(x <- expr)
         comparable(x)
      }, warning = function(w) {
         warned <<- c(warned, conditionMessage(w))
         invokeRestart("muffleWarning")
      }),
      error = function(e) e)
   failed <- inherits(value, "error")
   results[[name]] <<- list(seed_1 = list(
      status = if (failed) "error" else "ok",
      error = if (failed) conditionMessage(value),
      result = if (!failed) list(value = value, warnings = warned),
      seed = get0(".Random.seed", globalenv(), ifnotfound = NULL)))
   cat(sprintf("%-50s %s\n", name,
               if (failed) paste("error:", conditionMessage(value)) else "ok"))
   invisible(NULL)
}

# Diagramme und Arbeitsmappen in vergleichbare Daten umwandeln.
comparable <- function(x) {
   if (inherits(x, "ggplot")) {
      return(lapply(seq_along(x$layers),
                    function(i) as.data.frame(ggplot2::layer_data(x, i))))
   }
   if (inherits(x, "wbWorkbook")) {
      file <- tempfile(fileext = ".xlsx")
      on.exit(unlink(file))
      openxlsx2::wb_save(x, file)
      book <- openxlsx2::wb_load(file)
      sheets <- unname(openxlsx2::wb_get_sheet_names(book))
      return(lapply(stats::setNames(sheets, sheets), function(sheet) {
         cells <- tryCatch(openxlsx2::wb_to_df(book, sheet = sheet, col_names = FALSE,
                                               show_formula = TRUE),
                           error = function(e) NULL)
         if (is.null(cells)) return("leer")
         # gemischte Spalten sind Text: Zahlen als Zahlen vergleichen, den Rest exakt
         lapply(cells, function(column) {
            text <- as.character(column)
            number <- suppressWarnings(as.numeric(text))
            list(number = number, text = text[is.na(number)])
         })
      }))
   }
   if (is.list(x) && !is.data.frame(x) && length(x) &&
       all(vapply(x, inherits, NA, what = "ggplot"))) return(lapply(x, comparable))
   if (is.function(x)) return(NULL)
   x
}

# --- Vignette ---------------------------------------------------------------

# sicr 1.1.1 läuft bei langen %>%-Ketten in die Stapelgrenze; deshalb die
# Schritte der Excel-Kette einzeln ausführen.
run_pipe <- function(expr, env) {
   steps <- list()
   while (is.call(expr) && identical(expr[[1]], as.name("%>%"))) {
      steps <- c(list(expr[[3]]), steps)
      expr <- expr[[2]]
   }
   value <- eval(expr, env)
   for (step in steps) {
      assign(".value", value, env)
      value <- eval(as.call(append(as.list(step), quote(.value), 1)), env)
   }
   value
}

if ("vignette" %in% parts) {
   rmd <- readLines(file.path(root, "vignettes", "sicr.Rmd"), warn = FALSE)
   starts <- grep("^```\\{r", rmd)
   ends <- vapply(starts, function(s) s + which(grepl("^```\\s*$", rmd[-seq_len(s)]))[1], 0)
   env <- new.env(parent = globalenv())
   env$out <- identity
   set.seed(77)
   for (k in seq_along(starts)) {
      code <- rmd[seq(starts[k] + 1, length.out = ends[k] - starts[k] - 1)]
      # nur Darstellung, nicht ausgeführte Blöcke
      if (grepl("eval = FALSE", rmd[starts[k]]) ||
          any(grepl("DT::|include_graphics|gridExtra", code))) next
      for (expr in as.list(parse(text = code, keep.source = FALSE))) {
         target <- NULL
         body <- expr
         if (is.call(expr) && identical(expr[[1]], as.name("<-"))) {
            target <- expr[[2]]
            body <- expr[[3]]
         }
         excel <- any(grepl("add_sicr_worksheet", all.names(body)))
         name <- sprintf("vignette Zeile %d: %s", starts[k],
                         substr(deparse(if (is.null(target)) expr else target)[1], 1, 30))
         while (name %in% names(results)) name <- paste0(name, "'")
         record(name, {
            value <- if (excel) run_pipe(body, env) else eval(body, env)
            if (!is.null(target)) {
               assign(".result", value, env)
               eval(call("<-", target, quote(.result)), env)
            }
            value
         })
      }
   }
}

# --- Eingabevarianten -------------------------------------------------------

reserve_classes <- c(1, 200001, 400001, 700001, 1400001)
prepare <- function(claims = claims_data_xmpl, indices = indices_xmpl,
                    pool = pool_of_annuities_xmpl, threshold = 4e5, growing = 3) {
   prepare_data(claims, indices, threshold, 1989, 2023, growing, reserve_classes, pool)
}
# Vorbereitung, Pools und Simulation mit einzelnen geänderten Eingaben
pipeline <- function(claims = claims_data_xmpl, reinsurance = reinsurance_xmpl,
                     annuities = active_annuities_xmpl, pool = pool_of_annuities_xmpl,
                     mortality = mortality_xmpl, age_shift = age_shift_xmpl,
                     exposure = exposure_xmpl, indices = indices_xmpl,
                     tail = c(17, 50), limits = c(-Inf, Inf), threshold = 4e5,
                     growing = 3, fun = sicr, n = 5, ...) {
   prepared <- prepare(claims, indices, pool, threshold, growing)
   pools <- generate_pools(prepared, reserve_classes, 2014:2023, tail[1], tail[2],
                           limits[1], limits[2], pool)
   large <- generate_claims_list(prepared, 1989, 2023)
   history <- generate_history_per_claim(prepared, "Cl_payment_cal", 1989, 2023) +
      generate_history_per_claim(prepared, "An_payment_cal", 1989, 2023)
   sim <- fun(n = n, large_claims_list = large, first_orig_year = 1989,
              last_orig_year = 2023, pools = pools, indices = indices, history = history,
              exposure = exposure, years_for_ibnr_pools = 2014:2023,
              active_annuities = annuities, age_shift = age_shift, mortality = mortality,
              reinsurance = reinsurance, progress = FALSE, ...)
   list(prepared = prepared, pools = pools, large = large, history = history, sim = sim)
}
aggregated <- function(p, reinsurance) {
   aggregate_large_claims_results(
      sim_result = p$sim, large_claims_list = p$large,
      large_extended_claims_data = p$prepared, history = p$history,
      reinsurance = reinsurance, indices = indices_xmpl,
      first_orig_year = 1989, last_orig_year = 2023)
}
special <- function(claims, prepared, reinsurance = reinsurance_xmpl) {
   compute_special_claims(claims, prepared, 1989, 2023, 50, NULL, active_annuities_xmpl,
                          age_shift_xmpl, mortality_xmpl, reinsurance, indices_xmpl)
}
small <- function(p, special_claims = NULL, reinsurance = reinsurance_xmpl,
                  annuities = TRUE, ...) {
   compute_small_claims(
      first_orig_year = 1989, last_orig_year = 2023, indices = indices_xmpl,
      all_claims_paid = all_claims_paid_xmpl, all_claims_reserved = all_claims_reserved_xmpl,
      all_annuities_paid = if (annuities) all_annuities_paid_xmpl,
      all_annuities_reserved = if (annuities) all_annuities_reserved_xmpl,
      large_claims_list = p$large, large_claims_results = aggregated(p, reinsurance),
      special_claims = special_claims, special_claims_results = special(special_claims, p$prepared, reinsurance),
      active_annuities = if (annuities) active_annuities_xmpl,
      mortality = if (annuities) mortality_xmpl,
      age_shift = if (annuities) age_shift_xmpl,
      pool_of_annuities = if (annuities) pool_of_annuities_xmpl,
      reinsurance = reinsurance, ...)
}

if ("varianten" %in% parts) {
   variant <- function(name, expr) record(paste("Variante:", name), expr, seed = 3)
   claims <- claims_data_xmpl
   contract <- reinsurance_xmpl
   base <- pipeline()
   large_id <- base$prepared$Claim_id[1]

   # Spaltentypen und Tabellenarten
   variant("Jahre ganzzahlig", pipeline(transform(claims, Origin_year = as.integer(Origin_year),
                                                  Calendar_year = as.integer(Calendar_year))))
   variant("Zusatzspalte", pipeline(transform(claims, Note = "x")))
   variant("Spalten umgekehrt", pipeline(claims[, rev(names(claims))]))
   variant("Zeilen gemischt", pipeline(claims[sample(nrow(claims)), ]))
   variant("tibble", pipeline(as_tibble(claims)))
   variant("data.table", pipeline(data.table::as.data.table(claims)))
   variant("Renten als tibble", pipeline(annuities = as_tibble(active_annuities_xmpl),
                                         pool = as_tibble(pool_of_annuities_xmpl)))

   # Rückversicherung
   variant("ohne Rückversicherung", pipeline(reinsurance = NULL))
   variant("Limit Inf", pipeline(reinsurance = transform(contract, Limit = Inf)))
   variant("Priority Inf", pipeline(reinsurance = transform(contract, Priority = Inf)))
   variant("Priority Inf in einem Jahr", pipeline(
      reinsurance = transform(contract, Priority = replace(Priority, 5, Inf))))
   variant("Rückversicherung als tibble", pipeline(reinsurance = as_tibble(contract)))
   variant("Rückversicherung mit früherem Jahr", pipeline(
      reinsurance = rbind(transform(contract[1, ], Origin_year = 1988), contract)))

   # Parameter
   variant("Tail ab 3", pipeline(tail = c(3, 50)))
   variant("Tail 17 bis 17", pipeline(tail = c(17, 17)))
   variant("Ausreißergrenzen", pipeline(limits = c(0, 1e6)))
   variant("hohe Großschadengrenze", pipeline(threshold = 6e6))
   variant("expected_year_of_growing_large 1", pipeline(growing = 1))
   variant("ohne Exposure", pipeline(exposure = NULL))
   variant("ohne Renten", pipeline(annuities = NULL, pool = NULL, mortality = NULL, age_shift = NULL))
   variant("n = 1", pipeline(n = 1))
   variant("summary", pipeline(n = 25, summary = TRUE))
   variant("sicr_series", pipeline(fun = sicr_series, n = 10))
   variant("sicr_series n = 1", pipeline(fun = sicr_series, n = 1))
   variant("sicr_series ohne Rückversicherung",
           pipeline(fun = sicr_series, n = 10, reinsurance = NULL))

   # Aggregation, Spezial- und Kleinschäden
   chosen <- data.frame(Claim_id = large_id, Reserve2BE_percentage = .8, Rollout_type = "linear")
   net <- pipeline(reinsurance = NULL)
   variant("Aggregation", aggregated(base, contract))
   variant("Aggregation ohne Rückversicherung", aggregated(net, NULL))
   variant("Spezialschäden", special(chosen, base$prepared))
   variant("Spezialschäden ohne Rückversicherung", special(chosen, base$prepared, NULL))
   variant("Spezialschäden NULL", special(NULL, base$prepared))
   variant("Kleinschäden", small(base))
   variant("Kleinschäden mit Spezialschaden", small(base, chosen))
   variant("Kleinschäden ohne Renten", small(base, annuities = FALSE))
   variant("Kleinschäden Gewicht 0,5", small(base, weight_paid = .5, weight_incurred = .5))
   variant("Kleinschäden Volumen 5",
           small(base, volume_paid_method = 5, volume_incurred_method = 5))
   # small_ceded_quota_payments ist in 1.1.1 ohne Rückversicherung leer (NEWS.md, #46)
   variant("Kleinschäden ohne Rückversicherung", {
      x <- small(net, reinsurance = NULL)
      x[setdiff(names(x), "small_ceded_quota_payments")]
   })
}

saveRDS(list(meta = list(lib = normalizePath(lib),
                         package_version = as.character(utils::packageVersion("sicr"))),
             results = results), out_file)
bad <- vapply(results, function(r) r$seed_1$status == "error", NA)
cat(sprintf("gespeichert: %s (%d Einträge, %d Fehler)\n", out_file, length(results), sum(bad)))
