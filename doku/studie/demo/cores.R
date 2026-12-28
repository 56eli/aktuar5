diff(round(seq(0, 100, length.out = 9)))   # 100 Realisierungen in 8 Blöcken
set.seed(12345, kind = "L'Ecuyer-CMRG")
strom_1 <- .Random.seed
strom_2 <- parallel::nextRNGStream(strom_1)
.Random.seed <- strom_2; runif(2)
.Random.seed <- strom_2; runif(2)          # derselbe Strom gibt dieselben Zahlen
