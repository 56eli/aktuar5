#!/bin/bash
# Prüft und misst jede Änderung einzeln gegen sicr 1.1.1. Aus dem Wurzelordner des Repositorys aufrufen:
#   ZIEL=/tmp/studie bash doku/studie/messen/messen.sh bauen|pruefen|zeiten|gross
set -eu
export ZIEL=${ZIEL:-/tmp/studie}
M=doku/studie/messen; D=benchmarks/differential
V111=84014856a61ba36bab255d11fbbf1dcc43a441ee
mkdir -p "$ZIEL"
# NUR="xl quote" beschränkt auf einzelne Änderungen; "alle" ist 1.1.1 mit allen Änderungen zugleich, "klein" mit den vier
# kleinen Beschleunigungen, die einzeln unter der Messgenauigkeit liegen
# "sofort" sind die Änderungen aus der ersten Gruppe der Seite, "heute" ist aktuar3 selbst
SOFORT="pause quote exposure history rollout excel xl"
HEUTE=223d937f320337a5d47bc39f639ddd6d4fc1392b
KLEIN="renten ibnrzahlung ibnrxl cum2inc"
NUR=${NUR:-$(ls doku/studie/aenderungen | sed "s/\.patch$//") klein sofort alle aufteilen cores heute}
case "${1:-}" in
bauen)    # 1.1.1 und je Änderung eine Kopie installieren
   for v in base $NUR; do
      rm -rf "$ZIEL/$v" "$ZIEL/lib-$v"; mkdir -p "$ZIEL/$v" "$ZIEL/lib-$v"
      git archive $([ $v = heute ] && echo $HEUTE || echo $V111) DESCRIPTION NAMESPACE R man data | tar x -C "$ZIEL/$v"
      case $v in
      base|heute) ;;
      alle|klein|sofort) # Dreiwege-Zusammenführung; fügen zwei Änderungen an derselben Stelle Zeilen ein, bleiben beide stehen
         rm -rf "$ZIEL/einzeln"
         case $v in klein) teile=$KLEIN ;; sofort) teile=$SOFORT ;; *) teile=$(ls doku/studie/aenderungen | sed "s/\.patch$//") ;; esac
         for t in $teile; do p=doku/studie/aenderungen/$t.patch
            cp -r "$ZIEL/base" "$ZIEL/einzeln"; patch -s -F0 -p1 -d "$ZIEL/einzeln" -i "$PWD/$p"
            for f in $(sed -n "s|^+++ b/||p" "$p"); do git merge-file --union "$ZIEL/$v/$f" "$ZIEL/base/$f" "$ZIEL/einzeln/$f"; done
            rm -rf "$ZIEL/einzeln"
         done ;;
      # die ersten beiden Schritte des großen Umbaus, cores baut auf aufteilen auf
      aufteilen|cores) for t in aufteilen cores; do patch -s -F0 -p1 -d "$ZIEL/$v" -i "$PWD/doku/studie/umbau/$t.patch"; [ $v = $t ] && break; done ;;
      *) patch -s -F0 -p1 -d "$ZIEL/$v" -i "$PWD/doku/studie/aenderungen/$v.patch" ;;
      esac
      R CMD INSTALL --no-docs --library="$ZIEL/lib-$v" "$ZIEL/$v" >"$ZIEL/install-$v.log" 2>&1 || { tail "$ZIEL/install-$v.log"; exit 1; }
      echo "$v installiert"
   done ;;
pruefen)  # Ergebnisse gegen 1.1.1, unabhängig von der Last. JOBS Läufe gleichzeitig, je Lauf ein Kern
   export R_DATATABLE_NUM_THREADS=1 OMP_NUM_THREADS=1 D
   {
      for v in base $NUR; do
         echo "wf-$v-vignette workflow.R $v --only=vignette"
         echo "wf-$v-varianten workflow.R $v --only=varianten"
         for s in 1 2; do echo "run-$v-$s run.R $v --seeds=$s"; done
      done
      echo "zaehl $M/zaehl.R"; for v in base quote; do echo "quote-$v $M/quote.R $v"; done
   } | xargs -P "${JOBS:-4}" -L1 bash -c '
      n=$0; s=$1; shift
      case $n in
      wf-*|run-*) v=$1; shift; set -- "$D/$s" --lib="$ZIEL/lib-$v" --out="$ZIEL/$n.rds" "$@" ;;
      *) set -- "$s" "$@" ;;
      esac
      Rscript "$@" >"$ZIEL/$n.log" 2>&1 || echo "$n abgebrochen, siehe $ZIEL/$n.log"'
   cat "$ZIEL/zaehl.log" "$ZIEL/quote-base.log" "$ZIEL/quote-quote.log"
   # Toleranz 0: nur bitgleiche Zahlen gelten als gleich
   for v in $NUR; do for t in run:1 run:2 wf:vignette wf:varianten; do echo "$v ${t/:/ }"; done; done |
      xargs -P "${JOBS:-4}" -L1 bash -c 'echo "$1-$0-$2: $(Rscript $D/compare.R "$ZIEL/$1-base-$2.rds" "$ZIEL/$1-$0-$2.rds" --tol=0 | grep "^SUMMARY")"' ;;
zeiten)   # n = 100, Reihenfolge jede Runde um eins verschoben, nur auf einer ruhigen Maschine
   runde() { p=$1; r=$2; shift 2; set -- "${@:$((r % $# + 1))}" "${@:1:$((r % $#))}"
      for v in "$@"; do echo "Last $(cut -d' ' -f1 /proc/loadavg) $(Rscript $M/zeit.R $v 100 $p)"; done; }
   for r in $(seq "${RUNDEN:-6}"); do runde FALSE $r base $KLEIN klein xl alle; done
   for r in $(seq "${RUNDEN_ANZEIGE:-4}"); do runde TRUE $r base pause alle; done
   # Zeit je Rechenschritt innerhalb eines ganzen Laufs
   for r in $(seq "${RUNDEN_SCHRITT:-6}"); do for v in base $KLEIN; do Rscript $M/schritt.R $v 100; done; done
   # Zeit in xl_cashflow() allein
   for i in 1 2 3 4; do for v in base xl; do Rscript $M/anteil.R $v 100; done; done ;;
gross)    # die großen Schritte: aktuar3 heute gegen 1.1.1, dazu mehrere Kerne und exact; dauert rund 12 Minuten
   for r in 1 2 3 4 5 6; do for v in base alle heute; do Rscript $M/gross.R $v 100; done; done
   for r in 1 2 3 4; do for v in base sofort; do Rscript $M/zeit.R $v 100 TRUE; done; done
   for r in 1 2; do for v in base alle heute; do Rscript $M/gross.R $v 1000; done; Rscript $M/gross.R heute 1000 cores=4; done
   for r in 1 2 3 4; do for a in aufteilen cores "cores 100 cores=4"; do set -- $a; R_LIBS="$ZIEL/lib-$1" Rscript $M/gross.R $1 ${2:-100} ${3:-}; done; done
   for r in 1 2 3 4; do Rscript $M/zeit.R heute 100 TRUE; done; Rscript $M/netto.R
   for r in 1 2 3; do Rscript $M/gross.R heute 10000; Rscript $M/gross.R heute 10000 cores=4; Rscript $M/gross.R heute 600 exact=TRUE; done ;;
*) echo "bauen, pruefen, zeiten oder gross angeben"; exit 2 ;;
esac
