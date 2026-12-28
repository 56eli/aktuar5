library(sicr)

falsch <- mortality_xmpl
falsch$Probability[5] <- -0.2   # keine gültige Wahrscheinlichkeit
mortality_ok(falsch)
