library(sicr)

# Tippfehler im Rollout_type: "Linear" statt "linear"
sum(roll_out_single_claim(reserve = 1000000, years = 10, type = "linear"))
sum(roll_out_single_claim(reserve = 1000000, years = 10, type = "Linear"))
