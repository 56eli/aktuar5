zahlung <- c(0, 0, 50, 100, 400)   # Pool 1 hat drei Zeilen, Pool 2 zwei
start <- c(0, 3)
size <- c(3, 2)
pool <- c(1, 2, 2)                 # so viele Schäden ziehen gleichzeitig
zufall <- c(0.7, 0.2, 0.9)
zeile <- start[pool] + as.integer(1 + size[pool] * zufall)
zeile
zahlung[zeile]
