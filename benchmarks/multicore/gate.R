# Load gate for timing runs (issue #18). A timing only compares when nothing else competes for the
# CPU, and the load average lags a minute and counts waiting processes. So the gate reads /proc/stat
# directly: the CPU time other processes used is the machine's busy time minus our own.
# Without /proc/stat (Windows, macOS) the gate is off and every value is NA.
gate_on <- file.exists("/proc/stat")
gate_hz <- if (gate_on) as.numeric(system2("getconf", "CLK_TCK", stdout = TRUE)) else NA_real_

# Busy CPU seconds of the whole machine so far: user, nice, system, irq, softirq, steal.
gate_busy <- function() {
   if (!gate_on) return(NA_real_)
   x <- as.numeric(strsplit(readLines("/proc/stat", n = 1L), " +")[[1]][-1])
   sum(x[c(1, 2, 3, 6, 7, 8)]) / gate_hz
}

# Cores' worth of CPU used by other processes while `expr` ran, and its system.time(). NA below
# one second: /proc/stat counts in ticks and a tickless kernel books idle time late, so on br1 a
# quiet 0.06 s run read 1.7 cores (2026-12-20 UTC); from about 1 s on the error is small.
gate_min_seconds <- 1
gate_time <- function(expr) {
   b0 <- gate_busy()
   t <- system.time(expr)
   own <- t[["user.self"]] + t[["sys.self"]]
   foreign <- if (t[["elapsed"]] < gate_min_seconds) NA_real_ else
      max(0, (gate_busy() - b0 - own) / t[["elapsed"]])
   list(time = t, foreign = foreign)
}

# Before a timed process starts: sample the machine for `window` seconds until other processes use
# less than `max_foreign` cores, for at most `timeout` seconds. Returns the last sample.
gate_wait <- function(max_foreign, window = 5, timeout = 600) {
   if (!gate_on) return(NA_real_)
   t0 <- Sys.time()
   repeat {
      b0 <- gate_busy(); Sys.sleep(window)
      used <- (gate_busy() - b0) / window
      if (used < max_foreign) return(used)
      if (as.numeric(Sys.time() - t0, units = "secs") > timeout) {
         warning(sprintf("machine still busy (%.2f cores) after %d s; timing anyway", used, timeout))
         return(used)
      }
      message(sprintf("waiting: other processes use %.2f cores (limit %.2f)", used, max_foreign))
   }
}

# A worker prints an NA foreign value as "NA"; read it back without the coercion warning, so any
# other unparsable value still warns.
gate_num <- function(x) as.numeric(replace(x, x == "NA", NA_character_))

# Largest foreign value, NA when there is none (all scenarios under 1 s, or no /proc/stat); max()
# with na.rm = TRUE would give -Inf.
gate_max <- function(x) if (all(is.na(x))) NA_real_ else max(x, na.rm = TRUE)
