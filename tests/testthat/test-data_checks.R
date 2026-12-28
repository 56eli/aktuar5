test_that("claims_data_ok akzeptiert gültige Daten und erkennt doppelte Schlüssel", {
   expect_true(claims_data_ok(minimal_claims_data_xmpl, 2023))
   expect_true(claims_data_ok(claims_data_xmpl, 2023))

   # Doppelte Kombination aus Claim_id und Calendar_year:
   # exakte alte Meldung und FALSE.
   duplicated_data <- rbind(minimal_claims_data_xmpl[1, ],
                            minimal_claims_data_xmpl)
   duplicated_output <- capture.output(
      duplicated_result <- claims_data_ok(duplicated_data, 2023))
   expect_false(duplicated_result)
   expect_identical(
      duplicated_output,
      "At least one combination of Claim_id and Calendar_year is included more than once.")

   # Gleiche Claim_id in einem anderen Jahr bzw. andere Claim_id im selben
   # Jahr ist kein Duplikat.
   same_id_next_year <- rbind(
      minimal_claims_data_xmpl[1, ],
      transform(minimal_claims_data_xmpl[1, ],
                Calendar_year = Calendar_year + 1))
   expect_true(claims_data_ok(same_id_next_year, 2023))

   other_id_same_year <- rbind(
      minimal_claims_data_xmpl[1, ],
      transform(minimal_claims_data_xmpl[1, ], Claim_id = "Claim#999999"))
   expect_true(claims_data_ok(other_id_same_year, 2023))
})

test_that("claims_data_ok erkennt Duplikate auch bei ungewöhnlichen Eingaben", {
   duplicated_data <- rbind(minimal_claims_data_xmpl[1, ],
                            minimal_claims_data_xmpl)

   # auch AsIs-Klassen laufen über den einen match()-Schlüssel.
   as_is_id <- duplicated_data
   as_is_id$Claim_id <- I(as_is_id$Claim_id)
   output_id <- capture.output(result_id <- claims_data_ok(as_is_id, 2023))
   expect_false(result_id)
   expect_identical(
      output_id,
      "At least one combination of Claim_id and Calendar_year is included more than once.")

   as_is_year <- duplicated_data
   as_is_year$Calendar_year <- I(as_is_year$Calendar_year)
   output_year <- capture.output(result_year <- claims_data_ok(as_is_year, 2023))
   expect_false(result_year)
   expect_identical(
      output_year,
      "At least one combination of Claim_id and Calendar_year is included more than once.")

   # NA, Character und Faktoren werden von der Strukturprüfung unverändert
   # mit exakter Meldung abgelehnt.
   na_id <- minimal_claims_data_xmpl
   na_id$Claim_id[1] <- NA_character_
   output <- capture.output(result <- claims_data_ok(na_id, 2023))
   expect_false(result)
   expect_identical(output, "Column Claim_id is not of type character")

   factor_id <- minimal_claims_data_xmpl
   factor_id$Claim_id <- factor(factor_id$Claim_id)
   output <- capture.output(result <- claims_data_ok(factor_id, 2023))
   expect_false(result)
   expect_identical(output, "Column Claim_id is not of type character")

   character_year <- minimal_claims_data_xmpl
   character_year$Calendar_year <- as.character(character_year$Calendar_year)
   output <- capture.output(result <- claims_data_ok(character_year, 2023))
   expect_false(result)
   expect_identical(output, "Column Calendar_year is not of type integer")

   na_year <- minimal_claims_data_xmpl
   na_year$Calendar_year[1] <- NA_real_
   output <- capture.output(result <- claims_data_ok(na_year, 2023))
   expect_false(result)
   expect_identical(output, "Column Calendar_year is not of type integer")
})

test_that("claims_data_ok lehnt fraktionelle und riesige Kalenderjahre unverändert ab", {
   # Fraktionelle Kalenderjahre werden bereits von der Strukturprüfung
   # abgelehnt und erreichen die Duplikatprüfung nicht.
   fractional_year <- minimal_claims_data_xmpl
   fractional_year$Calendar_year[1] <- fractional_year$Calendar_year[1] + 0.5
   output <- capture.output(result <- claims_data_ok(fractional_year, 2023))
   expect_false(result)
   expect_identical(output, "Column Calendar_year is not of type integer")

   # Sehr große Jahre (> 2^53) behalten das bisherige Verhalten der
   # Strukturprüfung (as.integer()-Überlauf).
   huge_year <- minimal_claims_data_xmpl
   huge_year$Calendar_year[1] <- 2^53 + 2
   expect_error(
      suppressWarnings(claims_data_ok(huge_year, 2^53 + 2)),
      "missing value where TRUE/FALSE needed",
      fixed = TRUE)
})

test_that("indices_ok returns FALSE for NULL and checks its columns", {
   # 1.1.1 returned the string "FALSE" and skipped the structure check
   expect_output(result <- indices_ok(NULL, 1989, 2023), "indices must not be NULL.")
   expect_identical(result, FALSE)

   no_index_re <- indices_xmpl
   no_index_re$Index_re <- NULL
   expect_output(result <- indices_ok(no_index_re, 1989, 2023), "Column Index_re is missing.")
   expect_false(result)
})

test_that("mortality_ok rejects a Probability outside 0 to 1", {
   # 1.1.1 checked the misspelt column Probabilty, so this never failed
   for (bad in c(-0.5, 1.5)) {
      bad_mortality <- mortality_xmpl
      bad_mortality$Probability[1] <- bad
      expect_output(result <- mortality_ok(bad_mortality),
                    "At least one Probability in mortality is not between 0 and 1.")
      expect_false(result)
   }
})

test_that("active and pooled annuities share their checks", {
   expect_true(active_annuities_ok(active_annuities_xmpl, 2023))
   expect_true(pool_of_annuities_ok(pool_of_annuities_xmpl))
   expect_true(active_annuities_ok(NULL, 2023))
   expect_true(active_annuities_ok(active_annuities_xmpl[0, ], 2023))

   bad_active <- active_annuities_xmpl
   bad_active$Dynamic[1] <- 1
   bad_pool <- pool_of_annuities_xmpl
   bad_pool$Dynamic[1] <- 1
   message <- "At least one annuity's Dynamic is not between -1 and 1."
   expect_identical(capture.output(result <- active_annuities_ok(bad_active, 2023)), message)
   expect_false(result)
   expect_identical(capture.output(result <- pool_of_annuities_ok(bad_pool)), message)
   expect_false(result)

   # active-only checks come first
   bad_active$Calendar_year[1] <- 2022
   expect_identical(capture.output(result <- active_annuities_ok(bad_active, 2023)),
                    c("At least one annuity's Calendar_year is not equal to last_orig_year.", message))
})

test_that("age_shift_ok and mortality_ok find gaps per gender in one line", {
   gap_shift <- age_shift_xmpl[!(age_shift_xmpl$Gender == "m" &
                                 age_shift_xmpl$Birth_year == 1950), ]
   expect_identical(capture.output(result <- age_shift_ok(gap_shift)),
                    "Not every Birth_year between minimum and maximum Birth_year is included in age_shift. Please check for gaps.")
   expect_false(result)

   gap_mortality <- mortality_xmpl[!(mortality_xmpl$Gender == "f" & mortality_xmpl$Age == 50), ]
   expect_output(result <- mortality_ok(gap_mortality), "Please check for gaps.")
   expect_false(result)
})

test_that("reinsurance_ok requires Limit and rejects negative Priority and Limit", {
   ok <- function(df) reinsurance_ok(df, indices_xmpl, 1989, 2023)
   expect_output(result <- ok(reinsurance_xmpl[names(reinsurance_xmpl) != "Limit"]), "Column Limit is missing.")
   expect_false(result)
   for (column in c("Priority", "Limit")) {
      changed <- reinsurance_xmpl
      changed[[column]][2] <- -1
      expect_output(result <- ok(changed), "Priority or Limit is negative.")
      expect_false(result)
      changed[[column]][2] <- Inf
      expect_true(ok(changed))
   }
})

test_that("exposure_ok rejects negative and infinite Exposure", {
   for (bad in c(-1, Inf)) {
      changed <- exposure_xmpl
      changed$Exposure[2] <- bad
      expect_output(result <- exposure_ok(changed, 1989, 2023), "Exposure is negative or infinite.")
      expect_false(result)
   }
})

test_that("mortality_ok and age_shift_ok report a missing gender", {
   expect_identical(capture.output(result <- mortality_ok(mortality_xmpl[mortality_xmpl$Gender == "m", ])),
                    "Gender f is missing in mortality.")
   expect_false(result)
   expect_identical(capture.output(result <- age_shift_ok(age_shift_xmpl[age_shift_xmpl$Gender == "f", ])),
                    "Gender m is missing in age_shift.")
   expect_false(result)
   expect_output(expect_false(age_shift_ok(age_shift_xmpl[0, ])), "Gender f and m is missing in age_shift.")
})
