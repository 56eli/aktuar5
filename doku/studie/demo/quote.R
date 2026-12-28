vertrag <- data.frame(Origin_year = c(2023, 2022, 2021), Quota_share = c(0.5, 0.3, 0.2))
vertrag$Quota_share[vertrag$Origin_year %in% 2021:2023]
vertrag$Quota_share[match(2021:2023, vertrag$Origin_year)]
