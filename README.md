# aktuar5: sicr 1.1.1 in schnellerem R

**Status: aktiv.** Neues Zuhause des R-Pakets `sicr` (vorher [aktuar3](https://github.com/56eli/aktuar3));
Grundlage von [aktuar4](https://github.com/56eli/aktuar4) (C++-Kern). Wie die aktuar-Repositories zusammenhängen,
steht in der [Projektkarte](https://github.com/56eli/aktuar4/blob/main/doku/PROJEKTKARTE.md).
Abgeglichen am 2026-12-29 (UTC) mit aktuar3 `v1.1.1.3008` (`0733c37`).

aktuar5 ist das R-Paket [sicr](https://github.com/dskowasch/sicr) 1.1.1 (Commit `c0ad2ad`, stochastische
Einzelschadenreservierung nach Skowasch/Grabarz), in reinem R beschleunigt und von Fehlern bereinigt. Aufruf und
Benutzung wie im Original, siehe die [Vignette](https://dskowasch.github.io/sicr/articles/sicr.html).

## Installation

```r
# install.packages("remotes")
remotes::install_github("56eli/aktuar5", dependencies = TRUE)
```

Das Paket heißt wie das Original `sicr` und ersetzt es beim Installieren. Welches installiert ist, zeigt
`packageVersion("sicr")`: `1.1.1` ist das Original oder ein älterer aktuar3-Stand, `1.1.1.3001` bis
`1.1.1.3999` ist aktuar3, `1.1.1.5001` und höher ist aktuar5 (bis 1.1.1.3008 trug aktuar5 wie aktuar3 eine 3xxx-Nummer).

## Unterschiede zu sicr 1.1.1

- **Ergebnisse:** Bei gültigen Eingaben und gleichem Seed dieselben Zahlen. Die CI vergleicht 40 Portfolios und den
  ganzen Ablauf der Vignette samt Diagrammen und Excel-Export gegen aktuar3 `v1.1.1.3008` (Referenzcommit
  `0733c37`, [Differentialtest](benchmarks/differential/README.md)); gemessen wurde bitgleich (Abweichung 0). Die
  frühere Prüfung gegen sicr 1.1.1 ergab eine größte relative Abweichung von 1,7e-10. Zugesagt sind höchstens 1e-4.
- **Behobene Fehler:** Drei davon ändern Ergebnisse. Ein vertippter `Rollout_type` ergab künftige Zahlungen von 0
  und wird jetzt linear abgewickelt; Kleinschäden ohne Rückversicherung liefern eine Nullmatrix statt eines leeren
  Vektors; Rückversicherung, Exposure und Historie werden nach Anfalljahr oder Schaden zugeordnet, eine andere
  Zeilenreihenfolge ergab vorher ohne Meldung falsche Werte. Außerdem wird der Excel-Export aus der Vignette jetzt fertig.
- **Strengere Eingaben:** `start_of_tail` muss mindestens 3 sein, und ungültige Daten brechen mit einer klaren Meldung
  ab, statt stillschweigend NA zu ergeben.

Alle Punkte einzeln in [`NEWS.md`](NEWS.md), die Änderungen je Funktion in der
[Funktionskarte](https://56eli.github.io/aktuar3/).

Wer sicr 1.1.1 selbst weiterpflegt und einzelne Änderungen übernehmen möchte, findet auf der
[Lernseite](https://56eli.github.io/aktuar3/studie/) zu 21 davon je eine Anleitung.

## Geschwindigkeit

`sicr()` auf dem vollen Beispieldatensatz, Seed 12345, `summary = TRUE`, auf br1 (aarch64 Neoverse-N1, 2 Kerne),
ein R-Prozess je Lauf mit Aufwärmlauf (n = 2), Wanduhrzeit:

| Simulationen | sicr 1.1.1 | aktuar5 | Faktor |
|---:|---:|---:|---:|
| 1 | 0,56 s | 0,13 s | 4 |
| 10 | 1,9 s | 0,19 s | 10 |
| 100 | 20 s | 0,92 s | 22 |
| 1.000 | 2 Min. 53 s | 7,2 s | 24 |
| 10.000 | 28 Min. 30 s | 1 Min. 11 s | 24 |

Gemessen am 22.12.2026 mit dem Stand nach PR #69 (aktuar3), Median aus 7 Läufen (1 bis 100 Simulationen) und aus 2
Läufen (1.000 und 10.000): [`readme-br1-2026-12-22-pr69.txt`](benchmarks/speed/readme-br1-2026-12-22-pr69.txt).
Der Umbau der Simulation in aktuar5 (einheitliche Schichten, eigener Serien-Loop) ändert die Ergebnisse nicht und die
Laufzeit nur um wenige Prozent. Die Spalte
sicr 1.1.1 stammt aus früheren Sitzungen auf demselben Rechner: 1.000 und 10.000 vom 18.12.2026, 1 bis 100 vom 19.12.2026
([`readme-small-n.txt`](benchmarks/speed/readme-small-n.txt), dort mehrere Läufe in einem Prozess). Die Auslastung von br1
schwankt zwischen den Sitzungen, die Faktoren sind deshalb gerundet. Zeiten früherer Zwischenstände liegen als Rohdaten in
[`benchmarks/speed`](benchmarks/speed).

### Mit mehreren Kernen

`sicr()` und `sicr_series()` rechnen auf Wunsch auf mehreren Kernen: `sicr(..., cores = 4)` oder einmal je Sitzung
`options(sicr.cores = 4)`. Voreingestellt ist ein Kern. Wanduhrzeit von `sicr()` wie oben, aber auf einem anderen
Rechner (Cloud-VM, Xeon 2,1 GHz, 4 Kerne), weil br1 nur 2 Kerne hat. Vergleichbar sind deshalb nur die Spalten
dieser Tabelle; in Klammern der Faktor gegenüber einem Kern:

| Simulationen | 1 Kern | 2 Kerne | 3 Kerne | 4 Kerne |
|---:|---:|---:|---:|---:|
| 1 | 0,12 s | 0,12 s (1,0) | 0,12 s (1,0) | 0,12 s (1,0) |
| 10 | 0,23 s | 0,28 s (0,8) | 0,26 s (0,9) | 0,28 s (0,8) |
| 100 | 1,4 s | 1,5 s (0,9) | 1,4 s (1,0) | 1,1 s (1,3) |
| 1.000 | 12 s | 8,3 s (1,5) | 5,9 s (2,1) | 4,6 s (2,7) |
| 10.000 | 2 Min. 18 s | 1 Min. 13 s (1,9) | 50 s (2,8) | 41 s (3,3) |

Mehrere Kerne lohnen sich also ab einigen hundert Simulationen. `sicr()` und `sicr_series()` liefern mit jeder
Kernzahl dieselben Werte: jede Realisation setzt ihren eigenen Seed (`seed - 1 + Realisation`), und `sicr()` summiert
die Blöcke in fester Reihenfolge. Gemessen am 22.12.2026 mit Version 1.1.1.3004, Median aus 7
Läufen (1 bis 100 Simulationen), 3 (1.000) und 2 (10.000):
[`readme-cores-cloud4.txt`](benchmarks/multicore/results/readme-cores-cloud4.txt).

### Mit weniger Simulationen

Wer nur Erwartungswerte braucht, kommt mit `exact = TRUE` mit weit weniger Simulationen aus, siehe
[Crashkurs: exakter Modus](#crashkurs-exakter-modus).

## Crashkurs: exakter Modus

`sicr(..., exact = TRUE)` rechnet dasselbe Modell wie sonst, aber Erwartungswerte, die sich ausrechnen lassen, werden
nicht mehr simuliert. Voreingestellt ist `exact = FALSE`.

### Wie?

Ein Argument mehr, sonst bleibt der Aufruf wie in der
[Vignette](https://dskowasch.github.io/sicr/articles/sicr.html):

```r
result <- sicr(n = 600,
               large_claims_list = large_claims_list,
               first_orig_year = first_orig_year,
               last_orig_year = last_orig_year,
               pools = pools,
               indices = indices,
               history = history,
               exposure = exposure,
               years_for_ibnr_pools = 2014:2023,
               active_annuities = active_annuities,
               age_shift = age_shift,
               mortality = mortality,
               reinsurance = reinsurance,
               exact = TRUE)
```

Das Ergebnis hat dasselbe Format wie sonst. In der Zusammenfassung steht beim Brutto `(exact)` statt eines
Standardfehlers; beim XL-Anteil steht weiter einer. Beispieldatensatz, n = 600:

```
Gross Best Estimate: 124.660.506,39   (exact)
Reinsurance Best Estimate: 47.507.660,42   (standard error (only XL): 0,41%)
```

**Welches `n`?** 600 Simulationen sind beim Netto rechnerisch etwa so genau wie sonst 10.000 (Beispieldatensatz). Ist der
Standardfehler des XL-Anteils noch zu groß, `n` erhöhen: viermal so viele Simulationen halbieren ihn. Ohne
Rückversicherung (`reinsurance = NULL`) wird nichts simuliert, dann genügt `n = 1`.

### Warum?

Ein Mittelwert braucht keinen Würfel. Liegen in einem Pool die Zahlungen 0, 0 und 300, ergeben 10.000 Ziehungen im
Mittel ungefähr 100, Zusammenzählen und Teilen genau 100. So wird jeder Teil behandelt:

| Teil | mit `exact = TRUE` |
|---|---|
| Schadenzahlungen | exakt: statt einer gezogenen Reserveklasse wird die Wahrscheinlichkeit jeder Klasse fortgeschrieben |
| Renten | exakt: Zahlung mal Überlebenswahrscheinlichkeit |
| IBNR | exakt: Mittel über alle Schäden des Pools |
| Quotenanteil | exakt |
| XL-Anteil | simuliert, denn Priorität und Limit hängen vom ganzen Verlauf eines Schadens ab; danach korrigiert |

Zur Korrektur: Lag das simulierte Brutto eines Schadens über dem exakten Wert, war meist auch sein XL-Anteil zu hoch und
wird entsprechend gesenkt, und umgekehrt.

Mittlerer Fehler bei 200 Simulationen, voller Beispieldatensatz, 100 Läufe. Netto heißt hier Brutto minus XL-Anteil:

| | Brutto | XL-Anteil | Netto | Netto je Anfalljahr |
|---|---:|---:|---:|---:|
| `exact = FALSE` | 0,38 % | 1,9 % | 0,34 % | 1,8 % |
| `exact = TRUE` | 0 | 0,93 % | 0,08 % | 0,24 % |

Für die gleiche Genauigkeit braucht das Netto damit rund 17-mal weniger Simulationen, der XL-Anteil rund 4-mal weniger. Der
Fehler je Anfalljahr ist über die Jahre summiert und auf die Gesamtsumme bezogen. Messung:
[`benchmarks/exact`](benchmarks/exact/README.md).

### Wann?

| Aufgabe | Empfehlung |
|---|---|
| Best Estimate, Cashflow, Reserve je Anfalljahr oder Schaden | `exact = TRUE` |
| Varianten vergleichen (Pools, Tail, Indizes, Rückversicherung) | `exact = TRUE`: Unterschiede im Brutto sind echt, kein Zufall |
| Portfolio ohne Rückversicherung | `exact = TRUE`, das Ergebnis steht sofort fest |
| Verteilung, Quantile, Value at Risk | `sicr_series()`, dort gibt es `exact` nicht |
| Zahlen aus sicr 1.1.1 mit gleichem Seed nachrechnen | `exact = FALSE`, `n = 1` |

### Vor- und Nachteile

**Vorteile**

- Brutto und Quotenanteil sind frei von Zufallsfehlern und hängen weder von `seed` noch von `n` ab.
- Viel weniger Simulationen für die gleiche Genauigkeit, am deutlichsten je Anfalljahr und je Schaden.
- Die exakten Werte kosten unter 0,1 s, unabhängig von `n`.
- Mit der Simulation überprüfbar: `exact = FALSE` nähert sich mit wachsendem `n` denselben Werten.

**Nachteile**

- Nur Erwartungswerte, keine Aussage über die Streuung.
- Der XL-Anteil bleibt eine Schätzung mit Zufallsfehler. Je größer er im Portfolio ist, desto kleiner der Gewinn; der
  Faktor 17 gilt für den Beispieldatensatz.
- Bei gleichem `n` und mit Rückversicherung dauert ein Lauf rund ein Zehntel länger; der Gewinn kommt aus dem kleineren `n`.
- Die Zahlen weichen von einem Lauf mit `exact = FALSE` ab, auch bei gleichem Seed, denn dieser enthält noch den Zufallsfehler.
- „Exakt“ heißt exakt im Modell. Passen die Pools oder Annahmen nicht zum Portfolio, ändert `exact` daran nichts.
- Geprüft gegen die Simulation an 38 Portfolios, die meisten davon Varianten des Beispieldatensatzes. Bei einem ganz anderen
  Portfolio lohnt sich einmal der Vergleich mit `exact = FALSE` und großem `n`.

## Weiterlesen

| Datei | Inhalt |
|---|---|
| [`NEWS.md`](NEWS.md) | Versionen, behobene Fehler, strengere Eingaben |
| [Funktionskarte](https://56eli.github.io/aktuar3/) | Jede Funktion in sicr 1.1.1 und heute |
| [Lernseite](https://56eli.github.io/aktuar3/studie/) | Änderungen zum Übernehmen in sicr 1.1.1, je eine Anleitung mit Code, Begründung und Prüfskript |
| [`benchmarks/`](benchmarks/README.md) | Vergleich mit aktuar3, Tests für mehrere Kerne und `exact`, Rohdaten der Tabellen oben |
| [`archive/`](archive/README.md) | Abgeschlossene Geschwindigkeitsrunden (Issues #1, #10, #18), Verlauf und C++-Notiz |

Lizenz wie sicr: [LICENSE.md](LICENSE.md).
