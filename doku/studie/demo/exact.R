pool <- data.frame(Zahlung = c(0, 0, 100, 300), Klasse = c(0, 0, 1, 1))
mean(pool$Zahlung)                       # erwartete Zahlung im ersten Jahr
prop.table(table(pool$Klasse))           # Reserveklasse im zweiten Jahr
set.seed(1)
mean(sample(pool$Zahlung, 1e6, replace = TRUE))
