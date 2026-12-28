schritt <- function(x, name) {cat("Anfang", name, "\n"); x; cat("Ende", name, "\n")}
sofort <- function(x, name) {force(x); cat("Anfang", name, "\n"); cat("Ende", name, "\n")}
schritt(schritt("Mappe", "Blatt 1"), "Blatt 2")
sofort(sofort("Mappe", "Blatt 1"), "Blatt 2")
