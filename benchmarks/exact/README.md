# Exakte Erwartungswerte: `sicr(exact = TRUE)`

Das Verfahren steht in `R/exact.R`. Diese Skripte prüfen es gegen die Simulation und messen den Gewinn.

```sh
Rscript benchmarks/exact/check.R --lib=<lib>       # exakte Werte gegen sicr(), 38 Portfolios, etwa 1,5 Minuten
Rscript benchmarks/exact/precision.R --lib=<lib>   # Fehler mit und ohne exact, etwa 2 Minuten
```

## Ergebnis (2026-12-22 UTC, Cloud-VM, 4 Kerne, R 4.3.3)

- Rechenzeit der exakten Werte für den vollen Beispieldatensatz: 0,06 s, unabhängig von n.
- `check.R`: 137 Schichten, n = 2.000: größte Abweichung 2,7 Standardfehler, Streuung der z-Werte 1,09 (erwartet 1).
  Viele Portfolios ziehen dieselben Zufallszahlen, die Werte sind also nicht unabhängig.
- `precision.R`, 100 Läufe mit n = 200, Fehler in % der Gesamtsumme (je Anfalljahr und Schaden: Summe der Fehler):

| | XL, simuliert | XL, `exact` | Netto, simuliert | Netto, `exact` |
|---|---:|---:|---:|---:|
| Gesamt | 1,93 | 0,93 | 0,344 | 0,083 |
| je Anfalljahr | 6,42 | 2,71 | 1,80 | 0,24 |
| je Schaden | 14,7 | 8,3 | 7,00 | 0,74 |

- Für gleiche Genauigkeit braucht die Nettosumme damit 17-mal weniger Realisationen, der XL-Anteil 4,3-mal weniger.
- Abweichung des Mittels von der Referenz beim XL-Anteil: -0,18 % bei einem Standardfehler von 0,11 % (Läufe und Referenz).

## Wahl der Korrektur

Verglichen wurden Korrekturen des XL-Anteils für die Gesamtsumme, je Anfalljahr und je Schaden. Je Schaden ist auf allen
Ebenen am genauesten. Schätzt man den Koeffizienten aus denselben Realisationen, liegt das Ergebnis bei n = 200 um 1,2 %
zu tief. Mit dem Koeffizienten aus den jeweils anderen neun Zehnteln verschwindet das (-0,04 %, Standardfehler 0,15 %).

## Nicht übernommen

10 Realisationen der bekannten Schäden gemeinsam und Ereignisse geschlossener Schäden direkt gezogen: 1,8 statt 2,6 ms je
Realisation für diesen Schritt, rund 15 % der Gesamtzeit. Andere Zufallszahlen, gleiche Verteilung (z unter 1,4 bei
2.000 Realisationen), aber wenig Gewinn für geänderte Ergebnisse je Seed.
