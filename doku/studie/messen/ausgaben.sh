#!/bin/bash
# Schreibt die Ausgaben, die auf den Anleitungsseiten stehen, nach doku/studie/ausgaben. Vorher: messen.sh bauen
#   ZIEL=/tmp/studie bash doku/studie/messen/ausgaben.sh [id ...]
set -eu
ZIEL=${ZIEL:-/tmp/studie}; S=$PWD/doku/studie; export LANGUAGE=en BEISPIEL=$ZIEL/beispiel.R
git show 84014856:man/sicr.Rd > "$ZIEL/sicr.Rd"; Rscript -e 'a <- commandArgs(TRUE); tools::Rd2ex(a[1], a[2])' "$ZIEL/sicr.Rd" "$BEISPIEL"
lauf() { # <lib> <skript>, ohne die Ausgabe von example() und ohne Ladehinweise
   (cd "$ZIEL/aus"; R_LIBS="$ZIEL/lib-$1" timeout "${FRIST:-300}" Rscript -e 'options(warn = 1, width = 100)
      example <- function(...) {sink(nullfile()); on.exit(sink()); source(Sys.getenv("BEISPIEL"), local = globalenv())}
      suppressPackageStartupMessages({library(dplyr); library(sicr)})
      source(commandArgs(TRUE), print.eval = TRUE)' "$2" 2>&1 | sed 's/.*\r//; s/^ 50 of .* secs */   /' | grep -vE '^Calls:|^Execution halted|restarting interrupted promise' || true)
}
mkdir -p "$ZIEL/aus"
for id in ${*:-$(ls "$S/demo" "$S/pruefen" | sed -n 's/\.R$//p' | sort -u)}; do
   [ ! -f "$S/demo/$id.R" ] || Rscript -e 'options(width = 100); source(commandArgs(TRUE), echo = TRUE, max.deparse.length = Inf, spaced = FALSE, keep.source = TRUE)' "$S/demo/$id.R" | sed 1{/^$/d} >"$S/ausgaben/$id.demo.txt"
   [ -f "$S/pruefen/$id.R" ] || continue
   rm -f "$ZIEL/aus/${id}_vorher.rds"
   [ $id = cores ] || FRIST=$([ $id = excel ] && echo 60 || echo 300) lauf base "$S/pruefen/$id.R" >"$S/ausgaben/$id.vorher.txt"
   [ $id != excel ] || echo "(vierte Mappe nach 60 s abgebrochen)" >>"$S/ausgaben/$id.vorher.txt"
   lauf $id "$S/pruefen/$id.R" >"$S/ausgaben/$id.nachher.txt"
done
