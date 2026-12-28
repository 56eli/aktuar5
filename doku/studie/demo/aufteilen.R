vorbereiten <- function(x) {doppelt <- 2 * x; mget(ls())}
simulieren <- function(prepared) {list2env(prepared, environment()); doppelt + 1}
prepared <- vorbereiten(5)
str(prepared)
simulieren(prepared)
