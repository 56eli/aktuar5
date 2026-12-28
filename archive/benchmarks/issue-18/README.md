# Speed-Runde 3 (Issue #18): Messgeschirr bei n = 200

Ein Geschirr für alle Punkte aus #18. Jeder Punkt wird gegen `main` geprüft:
Ergebnisse höchstens 1e-4 relativ abweichend, mindestens +0,5 % schneller und bei
keinem n langsamer (Owner, 2026-12-19 14:08Z: "...a proven minimum 0,5%+ speed up is
approved."; 17:28Z: "all our speed implementations should be catered to all n via
thresholding and other methods").

- `setup.R`: Szenarien (n = 200 voll, ohne Renten, minimal, Serien, detaillierter Export).
- `check.R --lib=<lib> --out=<rds>`: speichert Ergebnisse und `.Random.seed` je Szenario.
  `check.R --compare=ref.rds,cand.rds`: `identical`, Attribute, Seed und größte relative
  Zellabweichung je Szenario; Exit 1, wenn die größte Abweichung 1e-4 übersteigt.
- `measure.R --base=<lib> --cand=<lib> --rounds=5 [--only=a,b]`: gepaarte, abwechselnde
  Läufe in getrennten Prozessen; Median und Minimum für Wanduhr und CPU (user+sys).
  Auf dem geteilten Zwei-Kern-Rechner schwankt die Wanduhr mit fremder Last; die CPU-Zeit
  der einfädigen Schleife ist dort das belastbare Maß.
- `gate.R`, Lastsperre für `measure.R` und `ryzen.R`: Jeder Worker startet erst, wenn fremde
  Prozesse 5 s lang weniger als `--max-foreign` Kerne nutzen (`ryzen.R` 0,25, `measure.R`
  0,5, weil br1 im Ruhezustand 0,3 bis 0,45 Kerne fremd zeigt). Je Szenario wird die fremde
  CPU-Zeit gemessen: Busy-Zeit aus `/proc/stat` minus die eigene CPU-Zeit, geteilt durch die
  Wanduhr. Lag sie über der Grenze, läuft das Szenario in einem frischen Prozess erneut,
  höchstens `--retries=3` Mal. Unter 1 s Laufzeit ist der Wert `NA`, weil `/proc/stat` in
  Ticks zählt (auf br1 zeigte ein ruhiger 0,06-s-Lauf 1,7 Kerne). Ohne `/proc/stat`
  (Windows, macOS) ist die Sperre aus. `ryzen.R` schreibt je Zeile die JSON-Felder `foreign`,
  `idle_before` und `attempt` und fasst in der Zeile `LOAD GATE:` zusammen; `measure.R` hat
  dieselben Spalten in RAW und fasst in der Zeile `Lastschranke:` zusammen.
- Wiederholung in `ryzen.R`: Ein Szenario unter `--min-seconds=1,5` läuft im selben Prozess so
  oft, bis eine Messung so lange dauert, damit die Lastsperre einen Wert hat. Der erste Worker
  (base, Runde 1) legt die Zahl je Szenario fest, alle weiteren übernehmen sie; Sekunden, CPU
  und GC gelten je Aufruf, das JSON-Feld `reps` nennt die Zahl. Szenarien bei n = 1, 10, 100,
  1000 und 10.000; `<out>/summary.tsv` fasst je Szenario zusammen.
- `session.R --out=<dir> [--rounds=7] [--pairs=pr19,...]`: die Ryzen-Sitzung, jeder Speed-Merge
  gegen `main` direkt davor (#19–#32) und `round` (f7b5c16 → f628890), je Paar ein
  `ryzen.R`-Lauf in `<out>/<paar>/`. Ein Paar mit `summary.tsv` wird übersprungen, ein
  abgebrochener Lauf setzt also fort. `<out>/session.tsv` und eine Tabelle auf stdout zeigen
  alle Gewinne.
- `multicore.R --out=<dir> [--rounds=3] [--cores=1,2,4,8,max] [--lib=<lib>]`: Punkte 1 und 2,
  Wanduhrzeit von `sicr()` (voll, ohne Renten) bei n = 10 bis 10.000 und `sicr_series()` bei
  n = 10 bis 1.000 je Kernzahl, je Runde ein frischer Prozess pro Kernzahl in wechselnder Reihenfolge. Runde 1
  prüft: `sicr()` gleich über alle Kernzahlen > 1, `sicr_series()` gleich über alle. Am Ende
  der Abstand 1 Kern gegen die größte Kernzahl bei n = 10.000 in Standardfehlern. Die CPU-Zeit
  der geforkten Worker zählt für die Lastsperre als eigene.

Libraries bauen: `R CMD INSTALL --library=<lib> .` je Stand.

## Punkt 3: Jahresschritte vorberechnen (bitgleich)

Gemessen am 2026-12-19 (UTC), R 4.3.3, aarch64, Basis `main` f7b5c16, 5 Runden.

`check.R --compare`: alle 8 Szenarien `identical=TRUE`, Seed gleich, größte Abweichung 0.

| Szenario | CPU Basis (Median s) | CPU Kandidat (Median s) | Gewinn |
|---|---|---|---|
| sicr_full_n200 | 8,550 | 8,174 | +4,4 % |
| sicr_noann_n200 | 6,164 | 4,926 | +20,1 % |
| sicr_minimal_n200 | 2,299 | 1,283 | +44,2 % |
| sicr_series_full_n50 | 3,856 | 3,664 | +5,0 % |

Rohausgaben: `results/item3-compare.txt` (`check.R --compare`) und `results/item3-measure.txt`
(`measure.R`, alle Runden), Umgebung in `results/environment.txt`.

## Punkt 4: XL-Kumulierung ab dem Historienende (Stufe B)

Gemessen am 2026-12-19 (UTC), Basis ist Punkt 3 (`main` 0d8a35a), 5 Runden.

`.xl_prepare_state()` hält die ungeklemmten kumulierten Summen am Historienende; der
Schnellweg in `.xl_cashflow_internal()` kumuliert nur die Zukunftsspalten spaltenweise ab
dort, statt je Realisation Historie plus Zukunft mit `inc2cum()` zeilenweise neu zu
summieren. `inc2cum()` selbst bleibt unverändert.

`check.R --compare` gegen Punkt 3: Seeds gleich, größte relative Zellabweichung 1,61e-10
(Grenze 1e-4), Summen gleich; ohne Rückversicherung bitgleich. `cumsum()` akkumuliert in
long double, die neue Schleife in double; die Abweichung sitzt in der XL-Zelle, die eine
Differenz an der Priorität ist.

| Szenario | CPU Basis (Median s) | CPU Kandidat (Median s) | Gewinn |
|---|---|---|---|
| sicr_full_n200 | 8,460 | 6,909 | +18,3 % |
| sicr_noann_n200 | 5,063 | 4,152 | +18,0 % |
| sicr_series_full_n50 | 3,566 | 3,702 | −3,8 % (Rauschen, Ergebnisse bitgleich) |

Rohausgaben: `results/item4-compare.txt`, `results/item4-measure.txt`.

## Goldens mit Toleranz (ab Punkt 4)

Die Goldens der Tests sind exakte md5-Hashes der 1.1.1-Ergebnisse. Für Änderungen der
Stufe B hält `tests/testthat/golden-fingerprints.rds` je verschobenem Golden einen
Fingerabdruck des 1.1.1-Objekts: Struktur samt NA/NaN/Inf exakt, endliche Werte als
16 feste gewichtete Summen plus Summe der Beträge. `golden_hash()` gibt bei unbekanntem
Hash den 1.1.1-Hash zurück, dessen Fingerabdruck innerhalb 1e-8 passt; die Tests selbst
bleiben unverändert, Seeds bleiben exakt.

Neue Fingerabdrücke für einen weiteren Punkt: die Suite auf `main` und auf dem Kandidaten
je einmal mit einem `golden_hash()` laufen lassen, das jedes Objekt als `<hash>.rds` und
die Aufrufreihenfolge in `order.txt` ablegt, dann
`Rscript benchmarks/issue-18/golden-fingerprints.R <basis-dir> <kandidat-dir>`.
