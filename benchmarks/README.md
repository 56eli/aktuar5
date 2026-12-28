# Prüfungen und Messungen

Nichts hier gehört zum gebauten Paket (`.Rbuildignore`). Libraries bauen: `R CMD INSTALL --library=<lib> .` je Stand.

| Ort | Inhalt |
|---|---|
| [`differential/`](differential/README.md) | Vergleich mit aktuar3 (Referenzcommit `84450c2`) auf 40 Portfolios; läuft in der CI |
| [`exact/`](exact/README.md) | `sicr(exact = TRUE)` gegen die Simulation |
| [`multicore/`](multicore/README.md) | Testsatz, Zeiten, Speicher und Konvergenz mit mehreren Kernen |
| `speed/` | Rohdaten der Geschwindigkeitstabellen im [README](../README.md) |
| `setup.R` | Beispieldaten und Szenarien für die Skripte in `exact/` und `multicore/` |
| `golden-fingerprints.R` | Schreibt `tests/testthat/golden-fingerprints.rds` neu |

Die Messskripte der abgeschlossenen Runden liegen in [`../archive/`](../archive/README.md).

## Goldens mit Toleranz

Die Goldens der Tests sind exakte md5-Hashes der 1.1.1-Ergebnisse. Für Änderungen, die nur anders runden, hält
`tests/testthat/golden-fingerprints.rds` je verschobenem Golden einen Fingerabdruck des 1.1.1-Objekts: Struktur samt
NA/NaN/Inf exakt, endliche Werte als 16 feste gewichtete Summen plus Summe der Beträge. `golden_hash()` gibt bei
unbekanntem Hash den 1.1.1-Hash zurück, dessen Fingerabdruck innerhalb 1e-8 passt; die Tests selbst bleiben
unverändert, Seeds bleiben exakt.

Neue Fingerabdrücke: die Suite auf `main` und auf dem Kandidaten je einmal mit einem `golden_hash()` laufen lassen,
das jedes Objekt als `<hash>.rds` und die Aufrufreihenfolge in `order.txt` ablegt, dann
`Rscript benchmarks/golden-fingerprints.R <basis-dir> <kandidat-dir>`.
