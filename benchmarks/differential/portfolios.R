# Szenarien fuer das Differentialgeschirr: nur Basis-R und die Beispieldaten
# von sicr, damit beide Paketstaende exakt dieselben Rohdaten erhalten.
default_reserve_classes <- c(1, 200001, 400001, 700001, 1400001)

base_inputs <- function(seed = 1L) {
   list(
      claims_data = claims_data_xmpl,
      pool_of_annuities = pool_of_annuities_xmpl,
      active_annuities = active_annuities_xmpl,
      age_shift = age_shift_xmpl,
      mortality = mortality_xmpl,
      exposure = exposure_xmpl,
      reinsurance = reinsurance_xmpl,
      indices = indices_xmpl,
      first_orig_year = 1989L,
      last_orig_year = 2023L,
      threshold = 400000,
      reserve_classes = default_reserve_classes,
      years_for_pools = 2014:2023,
      start_of_tail = 17L,
      end_of_tail = 50L,
      years_for_ibnr_pools = 2014:2023,
      expected_year_of_growing_large = 3L,
      n = 10L,
      seed = seed,
      detailed_export = FALSE
   )
}

# Hilfsfunktionen veraendern immer eine Kopie, damit sich Szenarien nicht
# gegenseitig ueber die Beispieldaten beeinflussen.
subset_claims <- function(claims_data, ids) {
   claims_data[claims_data$Claim_id %in% ids, , drop = FALSE]
}

subset_claims_random <- function(claims_data, fraction, seed) {
   ids <- sort(unique(claims_data$Claim_id))
   set.seed(seed)
   keep <- sample(ids, max(1L, round(length(ids) * fraction)))
   subset_claims(claims_data, keep)
}

resample_claims <- function(claims_data, count, seed) {
   by_id <- split(claims_data, claims_data$Claim_id)
   ids <- sort(unique(claims_data$Claim_id))
   set.seed(seed)
   picked <- sample(ids, count, replace = TRUE)
   pieces <- lapply(seq_along(picked), function(i) {
      piece <- by_id[[picked[i]]]
      piece$Claim_id <- sprintf("R%05d", i)
      piece
   })
   result <- do.call(rbind, pieces)
   rownames(result) <- NULL
   result
}

scale_claim_amounts <- function(claims_data, factor) {
   claims_data$Cl_payment_cal <- claims_data$Cl_payment_cal * factor
   claims_data$Cl_reserve <- claims_data$Cl_reserve * factor
   claims_data$An_payment_cal <- claims_data$An_payment_cal * factor
   claims_data$An_reserve <- claims_data$An_reserve * factor
   claims_data
}

# Kuerzere Beobachtungsfenster brauchen konsistente Jahre in Exposure,
# Rueckversicherung und Renten; Indizes decken 1960 bis 2273 ab.
shift_years <- function(inputs, first_orig_year, last_orig_year) {
   inputs$first_orig_year <- as.integer(first_orig_year)
   inputs$last_orig_year <- as.integer(last_orig_year)
   inputs$claims_data <- inputs$claims_data[
      inputs$claims_data$Calendar_year >= first_orig_year &
         inputs$claims_data$Calendar_year <= last_orig_year, , drop = FALSE]
   inputs$exposure <- inputs$exposure[
      inputs$exposure$Origin_year >= first_orig_year &
         inputs$exposure$Origin_year <= last_orig_year, , drop = FALSE]
   if (!is.null(inputs$reinsurance)) {
      inputs$reinsurance <- inputs$reinsurance[
         inputs$reinsurance$Origin_year >= first_orig_year &
            inputs$reinsurance$Origin_year <= last_orig_year, , drop = FALSE]
      # Ein Base_year nach dem neuen Ende waere ungueltig.
      inputs$reinsurance$Base_year[inputs$reinsurance$Base_year > last_orig_year] <- 0L
   }
   if (!is.null(inputs$active_annuities)) {
      active <- inputs$active_annuities
      active <- active[(active$Annuity_end == 0 | active$Annuity_end > last_orig_year) &
                          active$Entering_year <= last_orig_year, , drop = FALSE]
      active$Calendar_year <- as.integer(last_orig_year)
      inputs$active_annuities <- active
   }
   if (!is.null(inputs$pool_of_annuities)) {
      inputs$pool_of_annuities <- inputs$pool_of_annuities[
         inputs$pool_of_annuities$Entering_year <= last_orig_year, , drop = FALSE]
   }
   inputs$years_for_pools <- inputs$years_for_pools[
      inputs$years_for_pools >= first_orig_year & inputs$years_for_pools <= last_orig_year]
   inputs$years_for_ibnr_pools <- inputs$years_for_ibnr_pools[
      inputs$years_for_ibnr_pools >= first_orig_year &
         inputs$years_for_ibnr_pools <= last_orig_year]
   # Genau first..last+250, sonst passen die XL-Indizes nicht zu Historie + Zukunft.
   inputs$indices <- inputs$indices[
      inputs$indices$Calendar_year <= last_orig_year + 250, , drop = FALSE]
   inputs
}

# Einheitliche Rueckversicherung je Ursprungsjahr setzen.
make_reinsurance <- function(template, priority, limit, base_year,
                             margin_type, margin, quota_share) {
   reinsurance <- template
   reinsurance$Priority <- priority
   reinsurance$Limit <- limit
   reinsurance$Base_year <- as.integer(base_year)
   reinsurance$Margin_type <- margin_type
   reinsurance$Margin <- margin
   reinsurance$Quota_share <- quota_share
   reinsurance
}

portfolio_specs <- list(
   claims_full = function(seed) {
      base_inputs(seed)
   },
   claim_one = function(seed) {
      inputs <- base_inputs(seed)
      inputs$claims_data <- subset_claims(claims_data_xmpl, "Claim#607")
      inputs$active_annuities <- NULL
      inputs$detailed_export <- TRUE
      inputs
   },
   claims_handful = function(seed) {
      inputs <- base_inputs(seed)
      ids <- c("Claim#535", "Claim#556", "Claim#557", "Claim#561", "Claim#607",
               "Claim#619", "Claim#641", "Claim#646", "Claim#654", "Claim#658")
      inputs$claims_data <- subset_claims(claims_data_xmpl, ids)
      inputs$detailed_export <- TRUE
      inputs
   },
   claims_subset_50 = function(seed) {
      inputs <- base_inputs(seed)
      inputs$claims_data <- subset_claims_random(claims_data_xmpl, 0.50, seed)
      inputs
   },
   claims_resampled = function(seed) {
      inputs <- base_inputs(seed)
      inputs$claims_data <- resample_claims(claims_data_xmpl, 5500L, seed)
      inputs$pool_of_annuities <- NULL
      inputs$active_annuities <- NULL
      inputs$age_shift <- NULL
      inputs$mortality <- NULL
      inputs
   },
   amount_scale_0.5 = function(seed) {
      inputs <- base_inputs(seed)
      inputs$claims_data <- scale_claim_amounts(claims_data_xmpl, 0.5)
      inputs
   },
   amount_scale_3 = function(seed) {
      inputs <- base_inputs(seed)
      inputs$claims_data <- scale_claim_amounts(claims_data_xmpl, 3)
      inputs
   },
   threshold_200000 = function(seed) {
      inputs <- base_inputs(seed)
      inputs$threshold <- 200000
      inputs
   },
   threshold_1000000 = function(seed) {
      inputs <- base_inputs(seed)
      inputs$threshold <- 1000000
      inputs
   },
   reserve_classes_2 = function(seed) {
      inputs <- base_inputs(seed)
      inputs$reserve_classes <- c(1, 400001)
      inputs
   },
   reserve_classes_8 = function(seed) {
      inputs <- base_inputs(seed)
      inputs$reserve_classes <- c(1, 100001, 200001, 400001, 700001, 1400001,
                                   2500001, 4000001)
      inputs
   },
   last_year_2018 = function(seed) {
      shift_years(base_inputs(seed), 1989L, 2018L)
   },
   first_year_1995 = function(seed) {
      shift_years(base_inputs(seed), 1995L, 2023L)
   },
   pools_years_short = function(seed) {
      inputs <- base_inputs(seed)
      inputs$years_for_pools <- 2018:2023
      inputs
   },
   ibnr_years_short = function(seed) {
      inputs <- base_inputs(seed)
      inputs$years_for_ibnr_pools <- 2018:2023
      inputs
   },
   tail_10_30 = function(seed) {
      inputs <- base_inputs(seed)
      inputs$start_of_tail <- 10L
      inputs$end_of_tail <- 30L
      inputs
   },
   tail_20_60 = function(seed) {
      inputs <- base_inputs(seed)
      inputs$start_of_tail <- 20L
      inputs$end_of_tail <- 60L
      inputs
   },
   no_active_annuities = function(seed) {
      inputs <- base_inputs(seed)
      inputs$active_annuities <- NULL
      inputs
   },
   no_future_annuities = function(seed) {
      inputs <- base_inputs(seed)
      inputs$pool_of_annuities <- NULL
      inputs
   },
   no_annuities = function(seed) {
      inputs <- base_inputs(seed)
      inputs$active_annuities <- NULL
      inputs$pool_of_annuities <- NULL
      inputs$age_shift <- NULL
      inputs$mortality <- NULL
      inputs
   },
   # Nur kuenftige Renten (Pool), keine aktiven; ohne aktive Renten werden
   # age_shift und mortality nicht gebraucht.
   future_annuities_only = function(seed) {
      inputs <- base_inputs(seed)
      inputs$active_annuities <- NULL
      inputs$age_shift <- NULL
      inputs$mortality <- NULL
      inputs
   },
   no_mortality = function(seed) {
      inputs <- base_inputs(seed)
      inputs$mortality <- NULL
      inputs
   },
   ibnr_no_exposure = function(seed) {
      inputs <- base_inputs(seed)
      inputs$exposure <- NULL
      inputs
   },
   ibnr_no_years = function(seed) {
      inputs <- base_inputs(seed)
      inputs$years_for_ibnr_pools <- NULL
      inputs
   },
   ibnr_exposure_scaled = function(seed) {
      inputs <- base_inputs(seed)
      inputs$exposure$Exposure <- inputs$exposure$Exposure * 1.7
      inputs
   },
   reinsurance_none = function(seed) {
      inputs <- base_inputs(seed)
      inputs$reinsurance <- NULL
      inputs
   },
   reinsurance_other_priority_limit = function(seed) {
      inputs <- base_inputs(seed)
      inputs$reinsurance$Priority <- 300000
      inputs$reinsurance$Limit <- 800000
      inputs
   },
   reinsurance_quota_0 = function(seed) {
      inputs <- base_inputs(seed)
      inputs$reinsurance$Quota_share <- 0
      inputs
   },
   reinsurance_quota_1 = function(seed) {
      inputs <- base_inputs(seed)
      inputs$reinsurance$Quota_share <- 1
      inputs
   },
   reinsurance_apk_margin = function(seed) {
      inputs <- base_inputs(seed)
      inputs$reinsurance <- make_reinsurance(
         reinsurance_xmpl, 500000, 1500000, 1988, "APK", 0.15, 0.2)
      inputs
   },
   reinsurance_sic_margin = function(seed) {
      inputs <- base_inputs(seed)
      inputs$reinsurance <- make_reinsurance(
         reinsurance_xmpl, 500000, 1500000, 1988, "SIC", 0.25, 0.2)
      inputs
   },
   reinsurance_fic_margin = function(seed) {
      inputs <- base_inputs(seed)
      inputs$reinsurance <- make_reinsurance(
         reinsurance_xmpl, 500000, 1500000, 1988, "FIC", 0.2, 0.2)
      inputs
   },
   reinsurance_limit_unreached = function(seed) {
      inputs <- base_inputs(seed)
      inputs$reinsurance <- make_reinsurance(
         reinsurance_xmpl, 0, 1e12, 0, "none", 0, 0.5)
      inputs
   },
   reinsurance_priority_above_all = function(seed) {
      inputs <- base_inputs(seed)
      inputs$reinsurance <- make_reinsurance(
         reinsurance_xmpl, 1e12, 1e9, 0, "none", 0, 0)
      inputs
   },
   all_claims_paid = function(seed) {
      inputs <- base_inputs(seed)
      inputs$claims_data$Cl_reserve <- 0
      inputs$claims_data$An_reserve <- 0
      inputs
   },
   combo_minimal_full = function(seed) {
      inputs <- base_inputs(seed)
      inputs$claims_data <- minimal_claims_data_xmpl
      inputs$pool_of_annuities <- minimal_pool_of_annuities_xmpl
      inputs$active_annuities <- minimal_active_annuities_xmpl
      inputs$detailed_export <- TRUE
      inputs
   },
   combo_tail_no_annuities = function(seed) {
      inputs <- base_inputs(seed)
      inputs$active_annuities <- NULL
      inputs$pool_of_annuities <- NULL
      inputs$age_shift <- NULL
      inputs$mortality <- NULL
      inputs$start_of_tail <- 10L
      inputs$end_of_tail <- 30L
      inputs
   },
   combo_threshold_classes_reinsurance = function(seed) {
      inputs <- base_inputs(seed)
      inputs$threshold <- 200000
      inputs$reserve_classes <- c(1, 100001, 200001, 400001, 700001,
                                  1400001, 2500001, 4000001)
      inputs$exposure$Exposure <- inputs$exposure$Exposure * 1.7
      inputs$years_for_ibnr_pools <- 2018:2023
      inputs$reinsurance$Priority <- 300000
      inputs$reinsurance$Limit <- 800000
      inputs
   },
   # Absichtlich ungueltige Eingaben: muessen in run.R als "invalid" mit
   # Begruendung aus den *_ok-Funktionen landen, nicht als Absturz.
   invalid_claims_calendar_year = function(seed) {
      inputs <- base_inputs(seed)
      inputs$claims_data$Calendar_year[1] <- inputs$last_orig_year + 1L
      inputs
   },
   invalid_reinsurance_margin_type = function(seed) {
      inputs <- base_inputs(seed)
      inputs$reinsurance$Margin_type[1] <- "XYZ"
      inputs
   }
)
