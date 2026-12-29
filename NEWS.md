# sicr 1.1.1.5009 (aktuar5)

* Port von aktuar3 1.1.1.3008: Jede Realisation setzt ihren eigenen Seed (`seed - 1 + Realisation`); `sicr()` und
  `sicr_series()` liefern mit jeder Kernzahl bitgleiche Ergebnisse und denselben `.Random.seed`. Die Blockzahl
  richtet sich nach `n` (höchstens 32 Blöcke, etwa 32 Realisationen je Block), `seed` muss eine ganze Zahl im
  gültigen Bereich sein. Mit einem Kern ändern sich die Ergebnisse für `n > 1` wie in aktuar3 1.1.1.3008; mit
  `n = 1` bleiben sie gleich.

# sicr 1.1.1.3008 (aktuar5)

Gleiche Ergebnisse wie 1.1.1.3007.

* aktuar5 ist das neue Zuhause des Pakets (vorher aktuar3).
* Die Simulation ist umgebaut: einheitliche Schichten und ein eigener Serien-Loop. Komplexität 854 → 838, größte
  Funktion 52 → 25 Punkte; `.sicr_sample_block()` 52 → 23 Punkte und 186 → 116 Zeilen.

# sicr 1.1.1.3007 (aktuar3)

* Neues Argument `sicr(exact = TRUE)`: Bruttozahlungen und Quotenanteil werden als exakte Erwartungswerte gerechnet, ohne
  Zufallszahlen und unabhängig von `n`. Nur der XL-Anteil wird weiter simuliert und mit den exakten Bruttozahlungen je
  Schaden korrigiert. Für die gleiche Genauigkeit der Nettosumme genügen rund 17-mal weniger Simulationen, für den XL-Anteil
  rund 4-mal weniger (voller Beispieldatensatz). Ohne XL-Rückversicherung wird nichts simuliert.
* Voreingestellt ist `exact = FALSE`; Ergebnisse und Rechenzeit bleiben dann wie in 1.1.1.3006.

# sicr 1.1.1.3006 (aktuar3)

Gleiche Zufallszahlen und Ergebnisse wie 1.1.1.3005; Summen über mehrere Schichten können in der letzten Stelle abweichen
(relativ höchstens 3e-14).

* `sicr()` braucht auf einem Kern rund 47 % weniger CPU-Zeit, `sicr_series()` rund 53 % (voller Beispieldatensatz,
  n = 300 und 50). Die Simulation verfolgt nur noch offene Schäden und schreibt nur Zellen, die nicht 0 sind.
* Weniger Speicher bei n = 300: `sicr()` 183 statt 261 MB, `sicr_series()` mit 4 Kernen rund 480 statt 780 MB.
* `compute_small_claims()` nennt fehlende Ergebnisse der Groß- oder Sonderschäden beim Namen.
* Schäden mit einer `Exit_reserve_class`, die es in den Pools nicht gibt, oder ohne gültiges `Dev_year_since_large` brechen mit
  einer klaren Meldung ab. Vorher lieferte `sicr()` dafür stillschweigend falsche Werte.
* Pools mit ungültiger `Exit_reserve_class` oder unpassender Anzahl brechen mit einer klaren Meldung ab.

# sicr 1.1.1.3005 (aktuar3)

Gleiche Ergebnisse wie 1.1.1.3004.

* Der Excel-Export lässt die Option `openxlsx2.string_nums` der Sitzung unverändert, vorher blieb sie auf `TRUE`.
* Aufgeräumt: ungenutzter Code und erzeugte Dateien entfernt, `sicr_series()` steht in `R/sicr_series.R`.

# sicr 1.1.1.3004 (aktuar3)

## Mehrere Kerne

* `sicr()` und `sicr_series()` haben das Argument `cores` (Standard 1 oder `options(sicr.cores = )`). Ohne es ändert sich
  nichts. `sicr_series()` liefert mit jeder Kernzahl dieselben Werte. `sicr()` zieht ab 2 Kernen andere Zufallszahlen
  als mit einem, das Ergebnis hängt dann nur von `seed` und `n` ab und konvergiert gegen dasselbe.
* `cores` ist eine Obergrenze. Fehlen Kerne oder freier Speicher oder lohnt sich der Start bei kleinem `n` nicht, rechnet
  sicr mit weniger Kernen, mit denselben Ergebnissen. Fällt ein Prozess aus, wird sein Teil im Hauptprozess gerechnet.
  `options(sicr.safeguards = FALSE)` schaltet die Begrenzung ab.
* `sicr_series()` bricht unter Linux sofort ab, wenn das Ergebnis nicht in Speicher und Swap passt.

# sicr 1.1.1.3003 (aktuar3)

Bei gleichem Seed bitgleiche Ergebnisse wie 1.1.1.3002.

## Schneller

`sicr()` mit Rückversicherung braucht rund 24 % weniger CPU-Zeit (voller Beispieldatensatz, 300 Simulationen):

* Der XL-Anteil wird nur für Schäden gerechnet, deren Zahlungen die Priorität erreichen können (etwa 100 von 788).
* Die Vertragsdaten der Spätschäden werden einmal je Lauf aufbereitet statt in jeder Simulation.
* Künftige Renten werden gemeinsam statt einzeln abgewickelt.

## Klarere Meldung

* Mit Renten und sehr langem Tail (`end_of_tail` über 121) kann eine neue Rente über die 250 Jahre hinausreichen. `sicr()`
  bricht dann wie bisher ab, nennt aber jetzt den Grund.

# sicr 1.1.1.3002 (aktuar3)

Ergebnisse ändern sich nur bei den unten genannten Eingaben; sortierte, vollständige Eingaben liefern dieselben Werte.

## Behobene Fehler aus sicr 1.1.1

Zeilen werden nach Anfalljahr oder Schaden zugeordnet statt nach ihrer Position. Vorher ergab eine andere Reihenfolge
ohne Meldung falsche Werte:

* `reinsurance`: `aggregate_large_claims_results()`, `compute_special_claims()` und `compute_small_claims()` wendeten
  die Quote auf die falschen Anfalljahre an.
* `exposure`: `prepare_ibnr()`, `get_expected_ibnr_numbers()` und damit `sicr()` ordneten das Exposure den falschen
  Anfalljahren zu; zusätzliche Jahre nach `last_orig_year` verschoben alle Spätschäden.
* `history`: `sicr()`, `sicr_series()` und `xl_cashflow()` nahmen die Zahlungen eines anderen Schadens. Zugeordnet wird
  über die Schadennummern in den Zeilennamen; stehen dort keine, zählt weiter die Reihenfolge.

Außerdem:

* `fill_up_triangle()` brach bei mehr Zeilen als Spalten mit Tail-Muster ab.

## Strengere Eingaben

* `n` muss in `sicr()` und `sicr_series()` eine ganze Zahl ab 1 sein. `n = 0` ergab `NaN`, `n = 2.5` rechnete zwei
  Realisationen und teilte durch 2,5.
* `reinsurance_ok()` verlangt die Spalte `Limit` und lehnt negative `Priority` und `Limit` ab.
* `exposure_ok()` lehnt negatives und unendliches Exposure ab.
* `mortality_ok()` und `age_shift_ok()` melden ein fehlendes Geschlecht, statt abzubrechen.
* `sicr()` prüft die Eingaben, bevor es mit ihnen rechnet; ungültiges `exposure` wird jetzt als solches gemeldet.
* Fehlt in `history` ein Schaden aus `large_claims_list`, bricht `sicr()` mit seiner Nummer ab.

# sicr 1.1.1.3001 (aktuar3)

Erste eigene Versionsnummer von aktuar3. Die ersten drei Stellen nennen die Grundlage sicr 1.1.1; die vierte zählt
aktuar3-Stände ab 3001, damit sie sich nicht mit aktuar4 (1.1.1.1, 1.1.1.2, …) überschneidet. Bis hierhin meldeten
sicr 1.1.1 und aktuar3 beide `1.1.1`.

## Schneller

* `sicr()` und `sicr_series()` rechnen in reinem R deutlich schneller; Messwerte im README unter „Geschwindigkeit“.

## Behobene Fehler aus sicr 1.1.1

Mit Wirkung auf Ergebnisse oder Ausgabe:

* `compute_special_claims()`: Ein unbekannter `Rollout_type` (Tippfehler) ergab nach der Warnung künftige Zahlungen
  von 0. Jetzt wird linear abgewickelt, wie es die Warnung ankündigt; die Warnung schreibt „linear“ richtig. (#48)
* `compute_small_claims()` ohne Rückversicherung lieferte in `small_ceded_quota_payments` einen leeren Vektor statt
  einer Nullmatrix; der Excel-Export dieser Tabelle brach ab. (#46)
* `add_sicr_worksheet()` und `add_sicr_aggr_worksheet()`: Lange `%>%`-Ketten, wie in der Vignette, liefen in die
  Stapelgrenze von R und wurden nicht fertig. (#58)
* `xl_cashflow()` lieferte bei ungültigem `output` die Gesamtsicht; jetzt die Zukunft, wie es die Warnung sagt. (#41)
* Titel von `plot_reserve_vs_be()`: „and“ statt „und“. (#43)

Nur bei fehlerhaften oder leeren Eingaben:

* Ein Schaden mit NA als Entwicklungsjahr wurde mitgezählt. (#41)
* Ein NA in den künftigen Werten wurde fortgeschrieben. (#41)
* Text-, Faktor- oder Datumsspalten in einem Pool machten die ganze Matrix zu Text. (#41)
* Doppelte Schlüssel vervielfachten Zeilen. (#41)
* Ein NA in `Transition_factor` oder eine fehlende Rückversicherungszeile ergab stillschweigend NA. (#41)
* Überflüssige `min()`-Warnung bei leerem Ergebnis. (#41)
* `indices_ok()` übersprang die Strukturprüfung, `indices_ok(NULL)` lieferte den Text `"FALSE"`. (#43)
* `mortality_ok()` prüfte die falsch geschriebene Spalte `Probabilty`. (#43)
* `backtesting_multiyears()` lief weiter, wenn die neuen Daten kein Kalenderjahr nach `last_orig_year` enthalten. (#43)
* Die Prüfungen melden NULL einheitlich, mehrzeilige Meldungen ohne Einrückung aus dem Quelltext. (#43)

## Strengere Eingaben

* `start_of_tail` muss mindestens 3 sein. sicr 1.1.1 rechnete mit 2, bildete dabei aber falsche Pools: zwei
  Pretail-Jahre statt keinem, und das Tail begann rechnerisch in Jahr 4. (#42)
* Ungültige Eingaben, die vorher stillschweigend NA oder falsche Formen ergaben, brechen mit einer Meldung ab, die
  das Feld nennt. Die vollständige Liste steht in [#41](https://github.com/56eli/aktuar3/pull/41) und
  [#42](https://github.com/56eli/aktuar3/pull/42).
* `Priority = Inf` (kein XL-Schutz) und `Limit = Inf` (unbegrenzt) bleiben erlaubt. (#58)
