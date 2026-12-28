[← README](../../README.md)

# C++-Notiz (Issue #16)

Übernommen aus Issue [#16](https://github.com/56eli/aktuar3/issues/16) (2026-12-18 09:00:30 UTC); das Issue ist damit geschlossen. Die Notiz war der Auftrag für [aktuar4](https://github.com/56eli/aktuar4), wo der C++-Kern umgesetzt und gemessen ist.

*Notiz von cl1. Messungen am 2026-12-18 auf br1 (R 4.3.3, ARM64), Stand aktuar3 `f5a48ed` gegen sicr 1.1.1 `c0ad2ad`.*

### Schnellere Berechnung durch C++: was sie bringt und was sie kostet

**Worum es geht**
Die Simulation in sicr ist in R geschrieben. Fast die ganze Rechenzeit steckt in einer Schleife, die für jede Simulation dieselben Schritte wiederholt: Rückversicherung (XL), Fortschreibung der Schäden, Aufsummieren, Spätschäden und Renten. Diese Schleife ließe sich in C++ neu schreiben. Für den Nutzer bliebe alles gleich: Aufruf, Eingaben und Ausgaben bleiben in R.

**Zeitgewinn**
Gemessen auf dem Beispieldatensatz `full`:

| | heute: Original sicr 1.1.1 | heute: optimiertes R (aktuar3) | mit C++ (Schätzung) |
|---|---:|---:|---:|
| je Simulation | ca. 164 ms | ca. 45 ms | ca. 5–9 ms |
| 1.000 Simulationen | ca. 2 Min. 45 s | ca. 45 s | ca. 5–9 s |
| 10.000 Simulationen | ca. 27 Min. | ca. 7,5 Min. | ca. 1–1,5 Min. |

Gemessen ist bisher nur ein Baustein, das Aufsummieren (`inc2cum`). Dort ist C++ 18-mal schneller als R. Für die ganze Rechnung schätze ich einen Faktor 5 bis 10, nicht mehr, weil nicht jeder Teil so stark profitiert. Diese Zahl ist noch nicht gemessen. Die Zeilen für 1.000 und 10.000 Simulationen sind aus der gemessenen Zeit je Simulation (n = 100 und n = 500) hochgerechnet. Bei kleinen Läufen, etwa 10 Simulationen wie in der Vignette, dauert die Rechnung schon heute unter einer Sekunde. Dort lohnt sich der Umbau nicht.

**Der Preis: winzige Rundungsunterschiede**
Bisher gilt: Jede Optimierung liefert auf die letzte Nachkommastelle dieselben Zahlen wie das Original sicr 1.1.1. Das lässt sich mit schnellem C++ nicht halten.

- R rechnet beim Aufsummieren intern mit extra hoher Genauigkeit. Auf dem verwendeten ARM-Server ist das langsam, weil der Prozessor diese Genauigkeit nicht direkt beherrscht.
- Rechnet C++ genauso, ist es nur etwa doppelt so schnell. Mit normaler Rechengenauigkeit ist es 18-mal so schnell.
- Mit normaler Genauigkeit weichen die Ergebnisse in der 16. Stelle ab, gemessen etwa 1 zu 10 Billiarden. Über viele Rechenschritte kann das auf etwa die 12. Stelle anwachsen (geschätzt). Bei einer Reserve von 100 Mio. € wären das Bruchteile eines Cents.
- Die Zufallszahlen bleiben dieselben. Gleicher Seed bedeutet weiterhin dieselben simulierten Schadenverläufe, nur in der letzten Stelle anders gerundet.

**Was sich dadurch ändert**
- **Prüfungen:** Die Tests vergleichen heute auf exakte Gleichheit. Künftig würden sie „gleich bis auf 1e-12“ prüfen. Die vorhandenen 82 Vergleichsszenarien und rund 600 Tests bleiben als Absicherung erhalten.
- **Reproduzierbarkeit:** Auf derselben Maschine liefert derselbe Seed weiter exakt dasselbe Ergebnis. Zwischen verschiedenen Rechnern oder Compilern sind Unterschiede in der letzten Stelle möglich.
- **Installation:** Das Paket muss dann kompiliert werden. Unter Windows braucht man dafür Rtools, oder man stellt fertig gebaute Pakete bereit.
- **Browser-Version:** Die Version im Browser (`/sicr`) bräuchte einen eigenen Build und bliebe sonst beim bisherigen R-Code.
- **Wartung:** Ein Teil der Methode stünde dann in C++ statt in R. Für Aktuare ist dieser Teil schwerer zu lesen und zu ändern.

**Aufwand**
Neu zu schreiben wären etwa 1.000 bis 1.500 Zeilen R-Code. Das ist ein überschaubares Projekt in mehreren Schritten, jeweils mit Vergleich gegen den alten Stand.

**Entscheidung**
Ist eine Abweichung ab der 12. Nachkommastelle akzeptabel? Dann bringt C++ etwa das 5- bis 10-Fache an Geschwindigkeit, nach Schätzung. Muss jede Stelle exakt gleich bleiben, bleibt nur etwa das 1,5- bis 3-Fache. Dann lohnt sich der Umbau kaum.

<details><summary>Messdetails</summary>

- Laufzeit je Simulation, `sicr()` auf `full` mit Renten und Rückversicherung, Seed 12345: Legacy 161,6 ms (n = 100), 164,0 ms (n = 500); aktuar3 48,4 ms (n = 100), 45,1 ms (n = 500).
- Profil aktuar3, n = 200 (Anteil an der Gesamtzeit): `.xl_cashflow_internal` 38 %, `sample_next_year` 20 %, `inc2cum` 13 %, `sample_ibnr` 8 %, `roll_out_active_annuities` 6 %, `runif` 1,7 %.
- `inc2cum` auf einer 788 × 50-Matrix: R-Zeilenschleife 2,56 ms; C++ mit `long double` 1,21 ms, bitgleich; C++ mit `double` 0,145 ms, maximale relative Abweichung 8,05e-16. Kompiliert mit `-O2 -ffp-contract=off`; `sizeof(long double)` = 16 auf aarch64.
</details>
