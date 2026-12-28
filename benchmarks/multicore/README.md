# Testsatz für mehrere Kerne (`cores > 1`, PR #44)

Prüft `sicr()` und `sicr_series()` mit mehreren Kernen; die Zeiten misst `times.R` (Lastsperre in `gate.R`).

```sh
R CMD INSTALL --library=<lib> .
Rscript benchmarks/multicore/testset.R --lib=<lib>   # Exit 1 bei einem Fehler
Rscript benchmarks/multicore/times.R --out=<dir>     # Laufzeit je Kernzahl, Optionen im Skriptkopf
Rscript benchmarks/multicore/convergence.R --lib=<lib>   # 5 bis 7 Minuten
Rscript benchmarks/multicore/readme-cores.R --lib=<lib>   # Tabelle in der README, etwa 15 Minuten
Rscript benchmarks/multicore/memory.R --lib=<lib> --n=300 [--series|--detailed]
```

`testset.R --parts=` wählt Teile aus:

- `portfolios`: die 38 gültigen Portfolios des Differentialtests. `sicr_series()` ist mit 2, 4 und 8 Kernen
  identisch zu 1 Kern, `sicr()` mit 3, 4 und 8 identisch zu 2 (n = 1, 5, 50); dazu FORK gegen PSOCK. Verglichen
  werden Werte, Warnungen, `.Random.seed` und `RNGkind()`.
- `statistics`: 200 Seeds je Seite, `sicr()` mit 1 gegen 2 Kerne: gleicher Mittelwert, gleiche Varianz.
- `faults`: Fehler und Abbruch eines Workers, belegte Ports, andere Zufallsgeneratoren, Aufruf in `mclapply`.

Der Satz schaltet die Begrenzung der Kerne ab (`options(sicr.safeguards = FALSE)`), sonst liefe kleines n ohne Worker.
Die Begrenzung selbst prüft `tests/testthat/test-parallel.R`.

## Ergebnis (2026-12-22 UTC, Cloud-VM, Xeon 2,1 GHz, 4 Kerne, 16 GB, R 4.3.3, mit den Punkten aus #66)

- 714 Prüfungen, 0 Fehler, 232 s: `results/testset-cloud4.txt`.
- Der Satz kann fehlschlagen: sechs absichtlich falsche Stände von #44 (gleicher Zufallsstrom für alle Blöcke, letzter
  Block fehlt, Blockzahl hängt von den Kernen ab, falscher Serien-Seed, Generator nicht zurückgesetzt, abgebrochener
  Worker nicht gemeldet) wurden alle erkannt.
- Zeiten in s (`times.R`, damals `benchmarks/issue-18/multicore.R`, Median aus 2 Runden, `results/times-cloud4.txt`):

| | n | 1 Kern | 2 Kerne | 4 Kerne |
|---|---:|---:|---:|---:|
| `sicr()` | 10 | 0,18 | 0,19 | 0,19 |
| | 100 | 0,79 | 0,84 | 0,59 |
| | 1.000 | 7,1 | 4,6 | 2,5 |
| | 10.000 | 78,6 | 41,3 | 21,7 |
| `sicr_series()` | 10 | 0,16 | 0,16 | 0,16 |
| | 100 | 0,85 | 0,72 | 0,54 |
| | 1.000 | 7,4 | 4,3 | 2,7 |

- Danach wurden die Zeitkonstanten in `R/safeguards.R` gemessen statt geschätzt. Worker starten jetzt ab etwa n = 66
  (2 Kerne, FORK); die Zeilen n = 100 oben sind davor gemessen. 1 bis 4 Kerne mit dem neuen Stand, auf einem
  langsameren Host: `readme-cores.R`, `results/readme-cores-cloud4.txt`.
- Ein Kern wird nicht langsamer: `sicr()` voll, n = 300, je 36 Läufe abwechselnd, CPU-Median 2,59 s gegen 2,68 s auf
  `main` `0bb196c`.
- Konvergenz: Mit Seed 12345 und n = 10.000 weicht die Bruttosumme zwischen 1 und 4 Kernen um 0,23 % ab (2,8
  Standardfehler). Das ist Zufall dieses Seeds: Der Lauf mit einem Kern liegt 2,8 Standardfehler unter dem Mittel vieler
  Seeds, der mit vier 0,8 darüber. Über 80, 80 und 100 Seeds zu je n = 1.000 beträgt der Abstand -0,030 %, 0,006 % und
  -0,002 %, und die Varianz passt zu der aus einzelnen Realisationen (`results/convergence-cloud4.txt`: zweite und dritte Runde).
- Spitzenspeicher in MB über alle Prozesse (`memory.R`, n = 300), vorher = #44 `00d3f97` mit `main` `38df717`:

| | 1 Kern | 2 Kerne vorher → jetzt | 4 Kerne vorher → jetzt |
|---|---:|---:|---:|
| `sicr()` | 261 | 1279 → 647 | 1441 → 964 |
| `sicr_series()` | 848 | 1900 → 593 | 2363 → 782 |

- Mit echter Speichergrenze (cgroup) von 8000, 900 und 450 MB rechnet `sicr()` mit 4, 2 und 1 Worker; die Summen sind
  gleich. Ohne die Begrenzung beendete der Kernel bei 450 MB den Hauptprozess. Gemessen vor #66.
- PSOCK ist nur unter Linux geprüft, nicht mit dem Testsatz unter Windows.
