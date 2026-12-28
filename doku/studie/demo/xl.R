zahlungen <- c(300000, -50000, 100000)   # Historie und Zukunft eines Schadens
prioritaet <- 1000000
niedrigster_index <- 0.9
sum(pmax(zahlungen, 0)) >= prioritaet * niedrigster_index
