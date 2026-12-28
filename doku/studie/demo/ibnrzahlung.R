frueher <- c(10, 20, 30, 40, 50)   # Zahlungen des gezogenen Schadens
shift <- 2                         # der IBNR-Schaden ist zwei Jahre jünger
spaeter <- numeric(5)
spaeter[(shift + 1):5] <- frueher[1:(5 - shift)]
spaeter
