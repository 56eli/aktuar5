exposure <- data.frame(Origin_year = c(2021, 2023, 2022), Exposure = c(100, 120, 110))
exposure[match(2021:2023, exposure$Origin_year), ]
