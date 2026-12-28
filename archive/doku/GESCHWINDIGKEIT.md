[← README](../../README.md)

# Geschwindigkeit: Issue #10, Schritte 1–5

## Abschluss (bisher im README)

Die Geschwindigkeitsarbeiten aus Issue #10 wurden in den PRs #11–#14 (Schritte 1–4) umgesetzt und in
Schritt 5 mit einer reproduzierbaren Gesamtmessung abgeschlossen. Die Messung und die bitgleichen
Golden-/RNG-/Attributnachweise gegen Legacy `sicr` 1.1.1 und den Ausgangsstand `45ac75f` stehen unter
[`benchmarks/issue-10/final/`](../benchmarks/issue-10/final/README.md); die Einzelmessungen der Schritte
1–4 unter `benchmarks/issue-10/step-1/` bis `benchmarks/issue-10/step-4/`.

Kurzfassung der Änderungen:

- **PR #11 (Schritt 1):** Schnellpfad für die Schlüsselprüfung in `claims_data_ok()` und Blockaufbau in
  `pools2matrix()`.
- **PR #12 (Schritt 2):** schmale Akkumulatoren und schlankerer Ausgabezusammenbau in `.sicr_simulate()`.
- **PR #13 (Schritt 3):** `sicr_series()` fordert `detailed_export = TRUE` nur noch an, wenn
  Detailspalten angefragt sind.
- **PR #14 (Schritt 4):** Basis-R-Schnellpfade für `filter_large_claims()` und
  `attach_future_annuities()`.

Gemessene Mediane der Abschlussmessung (Sekunden je Aufruf, 9 gepaarte Runden, Seeds 12345/42, R 4.3.3,
Shared Box; Streuung und Minima in den Rohdaten):

| Szenario | Legacy `sicr` 1.1.1 (Median) | Ausgangsstand `45ac75f` (Median) | Abschlussstand (Median) | Δ vs. Legacy | Δ vs. `45ac75f` |
|---|---:|---:|---:|---:|---:|
| `sicr_full_n5` | 1.105000 s | 0.344000 s | 0.223000 s | −79.8 % | −35.2 % |
| `sicr_minimal_n1` | 0.238000 s | 0.054300 s | 0.026300 s | −88.9 % | −51.6 % |
| `sicr_noann_n5` | 0.893000 s | 0.229000 s | 0.177000 s | −80.2 % | −22.7 % |
| `sicr_full_n1_detailed` | 0.349000 s | 0.126000 s | 0.102500 s | −70.6 % | −18.7 % |
| `sicr_series_full_n5` | 1.761000 s | 0.732000 s | 0.400000 s | −77.3 % | −45.4 % |
| `sicr_series_minimal_n5` | 1.259000 s | 0.394000 s | 0.120000 s | −90.5 % | −69.5 % |
| `prepare_data_full` | 0.342000 s | 0.210000 s | 0.104000 s | −69.6 % | −50.5 % |
| `prepare_data_minimal` | 0.104800 s | 0.062400 s | 0.020400 s | −80.5 % | −67.3 % |

Die Messung ist gepaart und alternierend angelegt; einzelne Werte streuen auf der Shared Box (alle
Rohwerte in `benchmarks/issue-10/final/*.txt`). Wo Median und Minimum in dieselbe Richtung zeigen, ist
der Gewinn belastbar; Prozentwerte werden nur aus den versionierten Messungen abgeleitet und nicht
addiert.

**Verlustfreiheit:** Der Vergleich über 82 Szenarien (`benchmarks/issue-10/final/compare.R`) zeigt
bitgleiche Werte, Attribute, Dimnames, Klassen, `set.seed()`-RNG-Ströme sowie Warnungs- und
Fehlertexte gegen Legacy `sicr` 1.1.1 und gegen `45ac75f` (bei Legacy abgesehen von zwei rein internen
`conditionCall`-Pfaden, die in der Abschluss-README dokumentiert sind). Die volle
`tests/testthat`-Suite läuft auf dem Abschlussstand mit `602 PASS / 0 FAIL / 0 WARN / 0 SKIP`.

## Verlauf aus Issue #3

Übernommen aus Issue [#3](https://github.com/56eli/aktuar3/issues/3) (Text und alle 13 Kommentare, Zeiten UTC); das Issue ist damit geschlossen.

### Auftrag (Issue-Text, 2026-12-17 19:32:25 UTC)

Dieses Issue sammelt für den Methoden-Owner je Geschwindigkeits-PR in `56eli/aktuar3` eine kurze deutsche Zusammenfassung: was umgesetzt wurde, wo es wirkt, wie es sich gegenüber dem Ausgangsstand verhält und ob Funktionalität sowie Ergebnisse erhalten bleiben. Weitere Speed-up-PRs folgen als Kommentare zu diesem Issue.

Ausgangspunkt ist der Import von `sicr` 1.1.1 (`c0ad2ad`) als Arbeitsbasis; die Laufzeitmessungen und Golden-/RNG-Nachweise werden je PR dokumentiert. Es gelten weiterhin die Rahmenbedingungen aus Issue #1: verlustfreie Refactorings, keine neuen Features/Exporte/Abhängigkeiten, Programmiersprache R, Ergebnisse und Zufallsströme bei festen Seeds bitgleich.

### Update 2026-12-17 19:32:33 UTC

##### PR #2 — Ausgangsbasis: `sicr` 1.1.1 nach `aktuar3` importiert

Der erste Schritt war die Arbeitsbasis, nicht die eigentliche Laufzeitoptimierung. Zuvor enthielt `56eli/aktuar3` nur ein Platzhalter-README; die Issue-#1-Empfehlungen beziehen sich auf die Dateien von `sicr` 1.1.1.

Mit PR #2 wurden alle 333 Dateien von `dskowasch/sicr` aus Commit `c0ad2ad` (Version 1.1.1, GPL-3.0) unverändert an der Repository-Wurzel importiert, inklusive `R/`, `tests/testthat/`, `DESCRIPTION`, `NAMESPACE`, `man/`, `data/`, `vignettes/`, `docs/`, `doc/` und `LICENSE.md`. Die Platzhalter-`README.md` wurde durch das Upstream-Paket-README ersetzt; Lizenz und Urheberangaben bleiben erhalten.

**Laufzeitgewinn:** PR #2 selbst ändert die Laufzeit nicht; er stellt die bitgleiche Ausgangsbasis für die folgenden Speed-up-PRs her. Die importierte `testthat`-Suite lief mit `FAIL 0 | WARN 0 | SKIP 0 | PASS 126` (10 Dateien); ein Can-fail-Test in einer Scratch-Kopie bestätigte die Testwirkung.

**Funktionalität:** keine Änderung an `sicr` 1.1.1, Paket-API, Defaults oder Ergebnissen. Kein neues Feature, keine neue Abhängigkeit, weiterhin R. Review-Verdikt: `ready`, keine Findings.

Als Nächstes folgt Roadmap-Punkt 1 („Sofort und risikoarm“: P1.7, P1.2, P1.1, P1.3-Sofortmaßnahmen und P3-Preallokationen) aus Issue #1.

### Update 2026-12-17 20:07:38 UTC

##### PR #4 — Roadmap-Punkt 1: „Sofort und risikoarm“ (P1.7, P1.2, P1.1, P1.3-Sofortmaßnahmen, P3-Preallokationen)

Mit PR #4 wurde der erste Umsetzungsschritt aus Issue #1 umgesetzt. Die Änderungen bleiben vollständig verlustfrei: keine neuen Features, Exporte, Parameter oder Abhängigkeiten, weiterhin R, und Ergebnisse inklusive Attribute, Dimnames, `ibnr_list` sowie `.Random.seed` sind bei festen Seeds bitgleich zum Ausgangsstand `sicr` 1.1.1.

**Was umgesetzt wurde und wo es wirkt:**

- **P1.7 (`R/sicr.R`):** Das künstliche `Sys.sleep(0.1)` pro Realisierung in der Fortschrittsanzeige wurde entfernt; die Ausgabe bleibt erhalten. Die erste Iteration zeigt statt `Inf`/`NaN` aus `duration / (realisation - 1)` jetzt einen endlichen Schätzwert (`max(realisation - 1, 1)`).
- **P1.2 (`R/sicr.R`):** Die tote Kopie `array <- rbind(...)` entfiel; der Scan nach neuen Annuitäten ist auf `1:end_of_tail` begrenzt (`known_claims_realisation[, seq_len(end_of_tail), 4:8, drop = FALSE]`). Die Reihenfolge der `roll_out_annuity()`-Ziehungen bleibt unverändert.
- **P1.1 (`R/sicr.R`):** Die Pool-Lookups `pool_lookup_start` und `pool_lookup_size` werden einmalig je `(Entwicklungsjahr, Reserveklasse)` in `sicr()` vorbereitet und in `sample_next_year()` statt zweier `get_matrix_info()`-Aufrufe pro Jahr und Realisierung genutzt. Anzahl und Reihenfolge der `runif()`-Ziehungen bleiben exakt gleich.
- **P1.3-Sofortmaßnahmen (`R/basic.R`, `R/sicr.R`):** `inc2cum()` ohne Alias-Kopie und mit `seq_len`; `cum2inc()` mit direkter Spaltendifferenz (historischer Ein-Spalten-Zweig bleibt erhalten); die IBNR-XL-Indizes `ibnr_xl_indices_per_claim` werden einmal in `sicr()` vorbereitet und an den IBNR-`xl_cashflow()`-Aufruf übergeben statt pro Realisierung neu erzeugt.
- **P3 (`R/sicr.R`, `R/small_claims.R`):** `gross_results` und `reinsurance_results` vorab allokiert; `future_transition_factors <- tail(indices$Transition_factor, 250)` einmal vor der Schleife berechnet; in `compute_small_claims()` werden `cal_year2dev_year()`-Aufrufe für Paid- und Incurred-Dreieck nur noch einmal ausgeführt.

**Laufzeitgewinn (PR #4, versioniertes Messartefakt unter `benchmarks/issue-1/step-1/`, R 4.3.3, fester Seed 12345, Aufwärmlauf, Mediane auf derselben Box):**

| Fall | Ausgangsstand | Nach PR #4 | Änderung |
|---|---:|---:|---:|
| vollständiges Beispiel, `n = 5`, `progress = FALSE` | 1,498 s | 0,942 s | −37,1 % |
| Minimalbeispiel, `n = 1`, `progress = FALSE` | 0,388 s | 0,268 s | −30,9 % |
| vollständiges Beispiel, `n = 5`, `progress = TRUE` | 1,791 s | 1,004 s | −43,9 % |

`Rprof()` auf dem vollständigen Beispiel (`n = 10`) zeigt die erwarteten Verschiebungen: `xl_cashflow()` Gesamtanteil 47,3 % → 35,2 %, `pmax()` Eigenzeit 7,6 % → 2,4 %, `sample_next_year()` Gesamtanteil 13,6 % → 9,7 %; die alten `diff.default()`-/`t.default()`-Anteile aus `cum2inc()` sind aus den Top 12 verschwunden. `inc2cum()` bleibt der größte Einzelposten in der Eigenzeit; der größere XL-Umbau folgt in einem späteren Roadmap-Schritt. Die Einzelmessungen schwanken auf der geteilten Box; Rohwerte stehen in `baseline.txt` und `after.txt`.

**Funktionalität und Nachweise:** Die bestehende `testthat`-Suite ist grün (`FAIL 0 | WARN 0 | SKIP 0 | PASS 146` gegenüber `PASS 126` im Ausgangsstand; 5 neue Testblöcke mit 20 Assertions). Golden-/`identical()`-Tests decken vollständiges und minimales Beispiel, `n = 1`/`n = 3`, `detailed_export = TRUE/FALSE`, Attribute und `.Random.seed`, einen Fall mit nicht-null IBNR-XL (Niedrig-Priorität-Rückversicherung), Fortschritts- und Summary-Ausgabe sowie `inc2cum()`/`cum2inc()` und `compute_small_claims()` ab. Can-fail-Mutationen in einer Scratch-Kopie (u. a. Lookup-Offset, Scan-Grenze, Ziehungsreihenfolge, `cum2inc()`-Vorzeichen, IBNR-XL-Indizes, `future_transition_factors`, `gross_results`-Index, `small_claims`-Dreieck, Progress-Formel) machen die jeweiligen Tests zuverlässig rot. Review-Verdikt: `ready`; der einzelne r1-Nit (`--label=baseline` im Usage-Kommentar von `measure.R`) wurde in `d38a01d` behoben, r2 bestätigte `ready` mit 0 Findings. Gemerged als `340622f56de1c4a3a7e7ffdb248f5deff1a869b2` am `2026-12-17T20:06:50Z`.

Als Nächstes folgt Roadmap-Punkt 2 („Daten- und Kleinschadenpfad“: P1.4, P1.5, P2.1, P2.3, P2.5) aus Issue #1.

### Update 2026-12-17 21:18:12 UTC

##### PR #5 — Roadmap-Punkt 2: „Daten- und Kleinschadenpfad“ (P1.4, P1.5, P2.1, P2.3, P2.5)

Mit PR #5 wurde Roadmap-Punkt 2 aus Issue #1 umgesetzt und als `fba752f5faa278d2ce0429a3359ce8774fd80bb1` am `2026-12-17T21:16:05Z` (UTC) gemergt (Branch `oc1/roadmap-item2-data-small-claims`, finaler Head `5e6e62951a34e87168a2b15f0d137ee9cfc167eb`). Die Änderungen bleiben vollständig verlustfrei: keine neuen Features, Exporte, Parameter oder Abhängigkeiten, weiterhin R, und Ergebnisse inklusive Attribute, Dimnames, `xtabs`-/`table`-Klassen und `.Random.seed` sind bei festen Seeds bitgleich zum Ausgangsstand `sicr` 1.1.1.

**Was umgesetzt wurde und wo es wirkt:**

- **P1.4 (`R/basic.R`):** `generate_triangle()` filtert auf den gewünschten Jahresbereich, setzt `Origin_year`/`Calendar_year` als Faktoren mit den vollständigen Levels und nutzt `xtabs()` ohne das bisherige `merge()`-Kreuzprodukt; `storage.mode` bleibt `double`, `xtabs`/`table`-Attribute (`dim`, `dimnames`, `class`, `call`) bleiben erhalten. `generate_history_per_claim()` nutzt einen faktor-basierten Fast Path für fehlende Kalenderjahre und fällt für Extra-/NA-/Duplikat-Randfälle sowie den Fall „null Zeilen nach Jahresfilter“ auf den bisherigen Merge-Pfad zurück, damit auch der `table`-Typ `double` bleibt.
- **P1.5 (`R/small_claims_future_annuities.R`):** `generate_small_claims_annuities_parameters()` zählt die Kleinschaden-Annuitäten mit einem linearen Bin-Index und `tabulate()` statt der verschachtelten Datenframe-Scans; Duplikate werden weiterhin aufsummiert. `generate_small_claims_future_annuities()` wendet die Indexfaktoren einmal per `sweep()` an und baut die verschobenen Zeilen mit `outer()`; die 130/250-Auffüllung und der Fallback für nicht-einzelne `index_year` bleiben erhalten.
- **P2.1 (`R/small_claims.R`):** `rollout_best_estimate()` hoistet `settlement_rates(pattern)` und `cum2inc()` aus der `Vectorize()`-Schleife; Gültigkeitszweige, Warnungstexte und `NA`/`Inf`-Behandlung bleiben unverändert.
- **P2.3 (`R/annuity_functions.R`):** `generate_annuities_prediction()` ermittelt die erste `Origin_year` je `Claim_id` einmal per `match()` und gruppiert die Zeilen nach Zieljahr, statt pro Zeile die gesamte Tabelle zu scannen; der historische `NA`-Fallback und die 130/250-Auffüllung bleiben erhalten.
- **P2.5 (`R/data_functions.R`, `R/generate_pools.R`, `R/sampling_preparation.R`):** `add_missing_years()` nutzt einen kombinierten `Claim_id`+`Origin_year`-Schlüssel und ein exakt expandiertes Raster mit Fallback für Duplikate/Sondertypen; `add_columns()`/`add_indexed_columns()` sortieren einmal und kumulieren gruppenweise vektorisiert, inklusive Attributreihenfolge, kompakter `row.names`-Darstellung, `index_year` und `Entry_*`-Lag-Logik; `generate_pools()` gruppiert Zeilen einmal nach Reserveklasse/Entwicklungsjahr statt in verschachtelten Schleifen zu filtern; `pools2dataframe()` sammelt Blöcke und bindet sie mit `do.call(rbind, ...)`, wobei die historischen `rbind()`-Zeilennamen inklusive `make.unique()` reproduziert werden; `pools2matrix()` berechnet die Pool-Offsets direkt statt zweimal `get_matrix_info()` aufzurufen.

**Laufzeitgewinn (PR #5, versioniertes Messartefakt unter `benchmarks/issue-1/step-2/`, R 4.3.3, fester Seed 12345, Aufwärmlauf, Mediane auf derselben Box; Baseline `origin/main` `340622f`):**

| Fall | Ausgangsstand | Nach PR #5 | Änderung |
|---|---:|---:|---:|
| `prepare_data()` vollständiges Beispiel | 0,3630 s | 0,2440 s | −32,8 % |
| `add_missing_years()` | 0,0370 s | 0,0150 s | −59,5 % |
| `add_columns()` | 0,0660 s | 0,0150 s | −77,3 % |
| `add_indexed_columns()` | 0,0750 s | 0,0220 s | −70,7 % |
| `generate_pools()` | 0,1510 s | 0,0180 s | −88,1 % |
| `pools2dataframe()` | 0,0780 s | 0,0430 s | −44,9 % |
| `pools2matrix()` | 0,0130 s | 0,0100 s | −23,1 % |
| `generate_triangle()` | 0,0720 s | 0,0190 s | −73,6 % |
| `generate_history_per_claim()` | 0,0390 s | 0,0370 s | −5,1 % |
| `generate_small_claims_annuities_parameters()` | 0,1520 s | 0,0040 s | −97,4 % |
| `generate_small_claims_future_annuities()` | 0,0080 s | 0,0030 s | −62,5 % |
| `rollout_best_estimate()` (208 Zeilen) | 0,0050 s | 0,0020 s | −60,0 % |
| `generate_annuities_prediction()` | 0,0030 s | 0,0010 s | −66,7 % |

`generate_history_per_claim()` zeigt im vollständigen Beispiel nur eine kleine Änderung, weil dort alle Kalenderjahre 1989–2023 vorhanden sind und der Baseline-Merge-Zweig bereits inaktiv war; der Fast Path wirkt bei fehlenden Kalenderjahren und erhält die Randfall-Attribute. `Rprof()` auf dem kombinierten Daten-/Kleinschaden-Workflow (10 Wiederholungen) zeigt die Verschiebung: `[.data.frame` 10,4 % Eigenzeit / 34,0 % Gesamtzeit → 4,2 % / 7,9 %, `%in%` 7,4 % / 10,3 % → 1,7 % / 3,5 %; `add_indexed_columns()` ist jetzt der größte Gesamtzeit-Beitrag (22,9 %). Einzelmessungen schwanken auf der geteilten Box; Rohwerte stehen in `baseline.txt` und `after.txt`.

**Funktionalität und Nachweise:** Die bestehende `testthat`-Suite ist grün (`FAIL 0 | WARN 0 | SKIP 0 | PASS 210` am ersten Head `2f1090b`; +64 Assertions in 10 neuen Testblöcken gegenüber `PASS 146`; am finalen Head wurde gemäß Fix-Brief gezielt `test-basic.R` mit `PASS 37` geprüft). Golden-Vergleiche per Raw-Serialisierung (`serialize(..., version = 2L)`) sind für 62 Referenzobjekte plus 34 Randfall-Szenarien bitgleich zur frischen Baseline `340622f`; auch vier vollständige `sicr`-Läufe (`n = 1`, `n = 1` mit `detailed_export = TRUE`, `n = 3`, Minimalbeispiel `n = 1`) sind inklusive finalem `.Random.seed` bitgleich. Can-fail-Mutationen (u. a. `generate_triangle`-Typ, `generate_history_per_claim`-Guard, `add_columns`-Zeilennamen, `add_missing_years`-Schlüssel, Pool-Outlier-Limits, `pools2matrix`-Offset, `tabulate(unique(...))`, Rollout-Warnung, Annuitäten-Padding) machen die jeweiligen Tests zuverlässig rot; der Reviewer reproduzierte unabhängig 10 Mutationsklassen. Review-Verdikt: r1 `ready` mit einem Nit (Zero-Row-Typänderung in `generate_history_per_claim()`), behoben in `5e6e629` mit Regressionstest; r2 `ready` mit 0 Findings. Issue #3 bleibt als laufendes Protokoll offen; als Nächstes folgt Roadmap-Punkt 3 aus Issue #1.

### Update 2026-12-17 22:14:22 UTC

##### PR #6 — Roadmap-Punkt 3 (erster Meilenstein): Kernschleife/Ausgabe-Arrays (P1.6) und größerer XL-Umbau (P1.3)

Mit PR #6 wurde der erste zusammenhängende Meilenstein aus Roadmap-Punkt 3 von Issue #1 umgesetzt und als `7b17216d2468830d3ca9bfa345a16eded7539069` am `2026-12-17T22:12:24Z` (UTC) gemergt (Branch `oc1/roadmap-item3-core-loop-xl`, finaler Head `3d87daf22d27780c16a08f3f2beaaf9a08cb0876`). Die Änderungen bleiben vollständig verlustfrei: keine neuen Features, Exporte, Parameter oder Abhängigkeiten, weiterhin R, und Ergebnisse inklusive Attribute, Dimnames, `ibnr_list` sowie `.Random.seed` sind bei festen Seeds bitgleich zum Ausgangsstand `sicr` 1.1.1.

**Was umgesetzt wurde und wo es wirkt:**

- **P1.6 (`R/sicr.R`):** Das 12-Ebenen-Zustandsarray `known_claims_realisation`/`start_array` wurde durch jährliche Vektoren für Reserveklasse und Entwicklungsjahr sowie 2D-Arbeitsmatrizen ersetzt. Akkumuliert werden nur noch die tatsächlich zurückgegebenen 2D-Matrizen (`Gross_sum`, `Claim_payments`, `Active_annuities_payments`, `Future_annuities_payments`); Detail-Ebenen (Reserveklasse, Entwicklungsjahr, Annuitäten-Indizes, Zufallsindex) werden nur bei `detailed_export = TRUE` mitakkumuliert. Das Ausgabe-Array wird direkt mit 7 oder 15 Ebenen allokiert (keine bedingungslose 15-Ebenen-Allokation mit anschließendem Slicing). Die Akkumulation ist auf die tatsächlich nutzbaren Zukunftsspalten begrenzt; die Additionsreihenfolge über die Realisierungen bleibt pro Zelle exakt erhalten.
- **P1.3 größerer Umbau (`R/reinsurance.R`, `R/sicr.R`):** `xl_cashflow()` behält seine öffentliche Signatur und sein historisches Verhalten über den internen Referenzpfad `.xl_cashflow_reference()` für Randfälle (NA/nicht-finite Werte, nicht-finite/nicht-positive Indizes, fehlender Origin-Jahres-Match, eine aktive Zeile, einzeilige/einjährige Historie, ungültiges `output`, Formabweichungen). `.xl_prepare_state()` berechnet die konstante Summen-/Indexhistorie sowie Priorität/Limit/Quotenfaktoren einmal je `sicr()`-Aufruf (und je öffentlichem `xl_cashflow()`-Aufruf). `.xl_cashflow_internal()` verarbeitet nur Zeilen mit nicht-verschwindenden Zukunftszahlungen und schneidet abschließende Nullspalten ab; Historie und Zukunft werden so getrennt, dass `"future"`, `"history"` und `"total"` inklusive Dimnames punktgenau gleich bleiben und `pmax()`/`pmin()`/`inc2cum()`/`cum2inc()`-Semantik auch bei negativen Zahlungen erhalten bleibt. `sicr()` übergibt den einmal vorbereiteten Zustand an den internen XL-Helfer.
- **Review-Fix (`R/reinsurance.R`):** Im Review r1 wurde ein blockierender Dimnames-Unterschied gefunden (bei beidseitig `NULL`-Spaltennamen erfand der Fast Path `c("", ...)`-Spaltennamen statt `NULL` wie der `cbind()`-Referenzpfad). Behoben in `3d87daf`: `output_colnames` bleibt `NULL`, wenn beide Quellen `NULL`-Spaltennamen haben; `.xl_set_dimnames()` reproduziert die Referenz-Dimnames exakt für alle drei Ausgabemodi. Re-Review r2: `ready`, 0 Findings.

**Laufzeitgewinn (PR #6, versioniertes Messartefakt unter `benchmarks/issue-1/step-3/`, R 4.3.3, fester Seed 12345, Aufwärmlauf, Mediane auf derselben Box; Baseline `origin/main` `fba752f`):**

| Fall | Ausgangsstand | Nach PR #6 | Änderung |
|---|---:|---:|---:|
| `sicr` vollständiges Beispiel, `n = 5` | 0,8940 s | 0,3510 s | −60,7 % |
| `sicr` vollständiges Beispiel, `n = 10` | 1,4180 s | 0,5980 s | −57,8 % |
| `sicr` vollständiges Beispiel, `n = 3`, `detailed_export = TRUE` | 0,5060 s | 0,2570 s | −49,2 % |
| `sicr` vollständiges Beispiel ohne Annuitäten, `n = 5` | 0,7680 s | 0,2510 s | −67,3 % |
| `sicr` Minimalbeispiel, `n = 1` | 0,1650 s | 0,0600 s | −63,6 % |
| `xl_cashflow(..., output = "future")` je Aufruf | 0,0340 s | 0,0190 s | −44,1 % |
| `xl_cashflow(..., output = "history")` je Aufruf | 0,0320 s | 0,0100 s | −68,8 % |
| `xl_cashflow(..., output = "total")` je Aufruf | 0,0320 s | 0,0190 s | −40,6 % |

`Rprof()` auf dem vollständigen Beispiel (`n = 10`) zeigt die Verschiebung: Profil-Gesamtzeit 1,49 s → 0,58 s, `xl_cashflow()`/`.xl_cashflow_internal()` 40,9 % → 32,8 % (0,61 s → 0,19 s), `inc2cum()` 22,8 % → 12,1 % (0,34 s → 0,07 s), `rbind()` 10,1 % → unter 1,7 % Top-15, `pmax()` 26,2 % → 13,8 %. Einzelmessungen schwanken auf der geteilten Box; Rohwerte stehen in `baseline.txt` und `after.txt`.

**Funktionalität und Nachweise:** Die bestehende `testthat`-Suite ist grün (`FAIL 0 | WARN 0 | SKIP 0 | PASS 266` am finalen Head `3d87daf`; 53 neue Golden-/Regressions-Assertions in `test-sicr.R` und `test-reinsurance.R`; `test-reinsurance.R` `PASS 54`). Golden-Vergleiche per Raw-Serialisierung (`serialize(..., version = 2L)`) gegen Baseline `fba752f` decken `sicr()` mit `n = 1`/`n = 2`/`n = 3`, `detailed_export = TRUE/FALSE`, vollständiges und minimales Beispiel, mit/ohne IBNR/Annuitäten/Rückversicherung sowie `.Random.seed` und die bestehenden Golden-Hashes ab. Für `xl_cashflow()` werden alle drei Ausgabemodi, Null-/sparse-/negative Zukunftszahlungen, abschließende Nullspalten, Ein-Spalten-Zweig, Ein-Aktiv-Zeilen-Fallback, Ein-Zeilen-Beispiel, Spaltennamen, nicht-null Historie, NA-Fallback, ungültiges `output`, beide Index-Pfade (`identical = TRUE`) und der r1-NULL-Spaltennamen-Dimnames-Fall gegen `.xl_cashflow_reference()` geprüft. Can-fail-Mutationen in einer Scratch-Kopie (u. a. fehlender Reset der Zukunftsmattrize, Detail-Entwicklungsjahr-Offset, `last_used_column`-Off-by-one, `y_history_end`-Offset, vertauschte History-Spalten, alte erfundene Spaltennamen) machen die jeweiligen Tests zuverlässig rot; der Reviewer reproduzierte die Kernmutationen unabhängig. Review-Verdikt: r1 `changes_needed` (1 Finding), behoben in `3d87daf` mit Regressionstest; r2 `ready` mit 0 Findings. Issue #1 bleibt für die übrigen Punkte von Roadmap-Punkt 3 (P2.2, P2.4, P2.6, P2.7 und restliche P3-Punkte) offen.

### Update 2026-12-17 23:17:27 UTC

##### PR #7 — Roadmap-Punkt 3 (zweiter Meilenstein): Annuitäten, IBNR-Hilfsfunktionen und Spezialschäden

Mit PR #7 wurde der zweite zusammenhängende Meilenstein aus Roadmap-Punkt 3 von Issue #1 umgesetzt und als `de9299e78d8b832a387225aa157198613bc07dfa` am `2026-12-17T23:13:51Z` (UTC) gemergt (Branch `oc1/roadmap-item3-annuity-ibnr-special`, finaler Head `81492ce5b7c7896367d32d0cd22955f580084e9a`). Die Änderungen bleiben vollständig verlustfrei: keine neuen Features, Exporte, Parameter oder Abhängigkeiten, weiterhin R, und Ergebnisse inklusive Attribute, Dimnames, `row.names`, Spaltentypen sowie `.Random.seed` sind bei festen Seeds bitgleich zum Ausgangsstand `sicr` 1.1.1.

**Was umgesetzt wurde und wo es wirkt:**

- **P2.2 Annuitäten (`R/annuity_functions.R`):** `generate_annuity_payments()` füllt nun eine Nullmatrix und schreibt pro Zeile nur den tatsächlichen Zahlungsbereich über einen Exponentenvektor, statt `c(rep(0, ...))`, `tail()`, `length(payments) <- 130` und zellweiser `is.na()`-Ersetzung. Nicht-finite `Annual_payment`/`Dynamic`/Indexwerte sowie nicht-ganzzahlige oder negative Parameter fallen auf eine interne Referenzschleife zurück; `cut_first <= 0`, `Annuity_end == 0`, `NA -> 0`, `Dynamic`-Potenzen und Indexierung bleiben exakt erhalten. `generate_annuity_probabilities()` vektorisiert das Age-Shift-Clamping mit denselben Grenzwarnungen und derselben Reihenfolge und berechnet Überlebenswahrscheinlichkeitszeilen einmal pro eindeutigem `(Gender, Age)` statt pro Annuität; Mortalitätserweiterung, `min_age`-Warnungen, `w -> f`-Zuordnung, `age > 121`-Verhalten, `NA -> 0`-Auffüllung und der Fallback für `NA`/nicht-finite Eingaben bleiben unverändert.
- **P2.6 IBNR-Hilfsfunktionen (`R/ibnr.R`):** `get_additive_ibnr_model()` zählt Schadenfrequenzen mit `tabulate()` je Entwicklungsjahr und berechnet Expositionssummen über `lapply()`/`unlist()` über den kleinen Entwicklungsjahresvektor; dabei bleibt der Ergebnistyp von `sum()` erhalten (integer `Exposure` ergibt weiterhin eine integer-Spalte `Sum_of_exposures`; Review-Fix r1), und für ungewöhnliche Entwicklungsjahre bleibt die Originalschleife als Fallback. `round_expected_ibnr_numbers()` überspringt Nullzellen über `which(row != 0)` und behält die exakte sequenzielle Restarithmetik und Reihenfolge. `ibnr_transform2dataframe()` ersetzt die dplyr/tidyr-Kette `as.table()` + `uncount()` durch Base-R `which(..., arr.ind = TRUE)` + `rep()` + Radix-Sortierung und erhält Spaltentypen, Zeilenreihenfolge sowie die rohe Serialisierungs-Attributreihenfolge und `row.names` (inklusive `integer(0)` bei null Zeilen); ungewöhnliche Matrizen fallen auf die Originalkette zurück. `generate_ibnr_pools()` gruppiert Zeilen mit einem `split()` über einen gemeinsamen Faktor, statt die Schadenliste je Entwicklungsjahr zu scannen.
- **P2.7 Spezialschäden (`R/special_claims.R`):** `compute_special_claims()` bereitet Annuitätenzahlungen/-wahrscheinlichkeiten und gerollte Annuitäten-Cashflows für alle `active_annuities_special_claims` einmal je Aufruf vor, wählt pro Schaden die relevanten Zeilen in Originalreihenfolge mit unveränderter `colSums()`-Arithmetik aus und bereitet die XL-Indexmatrix einmal je Aufruf vor; jeder Schaden erhält seine passende Zeile in `xl_cashflow()`. `match(claim_id, special_claims$Claim_id)` wird vor der Schleife einmalig bestimmt; der NA-Claim-Fallback nutzt weiterhin den ursprünglichen Pfad pro Schaden. Zeilenreihenfolge, Matrizen und RNG-Zustand bleiben unverändert.
- **Review-Fix (`R/ibnr.R`):** Im Review r1 wurde ein blockierender Typunterschied gefunden: `vapply(..., numeric(1))` erzwang bei integer `exposure$Exposure` eine double-Spalte `Sum_of_exposures` statt integer. Behoben in `81492ce` durch `unlist(lapply(...))`; ein Regressionstest pinnt Spaltentypen und Golden-Hashes. Frisches Re-Review r2: `ready`, 0 Findings.

**Laufzeitgewinn (PR #7, versioniertes Messartefakt unter `benchmarks/issue-1/step-4/`, R 4.3.3, fester Seed 12345, Aufwärmlauf, Mediane auf derselben Box; Baseline `origin/main` `7b17216`):**

| Fall | Ausgangsstand | Nach PR #7 | Änderung |
|---|---:|---:|---:|
| `generate_annuity_payments()`, 10.400 Annuitäten | 0,0670 s | 0,0270 s | −59,7 % |
| `generate_annuity_probabilities()`, 10.400 Annuitäten | 0,5700 s | 0,0150 s | −97,4 % |
| `prepare_ibnr()` vollständig | 0,0160 s | 0,0019 s | −88,1 % |
| `get_additive_ibnr_model()` vollständig | 0,00369 s | 0,00069 s | −81,3 % |
| `round_expected_ibnr_numbers()` vollständig | 0,001045 s | 0,00042 s | −59,8 % |
| `ibnr_transform2dataframe()` vollständig | 0,010075 s | 0,00015 s | −98,5 % |
| `generate_ibnr_pools()` vollständig | 0,000745 s | 0,000185 s | −75,2 % |
| `compute_special_claims()`, minimal 3 Schäden | 0,023 s | 0,020 s | −13,0 % |
| `compute_special_claims()`, vollständig 20 Schäden | 0,085 s | 0,034 s | −60,0 % |
| `sicr()` vollständiges Beispiel, `n = 5` | 0,3570 s | 0,3370 s | −5,6 % |
| `sicr()` Minimalbeispiel, `n = 1` | 0,0610 s | 0,0460 s | −24,6 % |

`Rprof()` zeigt die Verschiebung: Bei fünf Aufrufen von `generate_annuity_probabilities()` auf 10.400 Annuitäten dominieren im Ausgangsstand `Vectorize`/`mapply`/`<Anonymous>` sowie zeilenweises Mortalitätsfiltern; nach der Änderung konzentriert sich das Profil auf `.annuity_probabilities_fast()` (einmalige Berechnung je eindeutigem `(Gender, Age)`) ohne `mapply`/`Vectorize`-Eintrag in der Top-Liste. Bei 100 Aufrufen von `prepare_ibnr()` verschwindet die dplyr/tidyr-Kette `mutate_cols()` aus `ibnr_transform2dataframe()`; es bleiben sequenzielle Restrundung und Expositionssummen. Bei fünf Aufrufen des 20-Schäden-Szenarios von `compute_special_claims()` machte `generate_xl_indices_per_claim()` im Ausgangsstand 42,6 % der Gesamtzeit aus und verschwindet nach der einmaligen Vorbereitung je Aufruf aus der Top-Liste. Einzelmessungen schwanken auf der geteilten Box; Rohwerte stehen in `baseline.txt` und `after.txt`.

**Funktionalität und Nachweise:** Die bestehende `testthat`-Suite ist grün (`FAIL 0 | WARN 0 | SKIP 0 | PASS 313` am finalen Head `81492ce` in 9,9 s; 96 gezielte Assertions in den geänderten Testdateien, davon 3 neue Assertions aus dem Review-Fix). Golden-Vergleiche per Raw-Serialisierung (`serialize(..., version = 2L)`) gegen Baseline `7b17216` decken Annuitäten-Randfälle (`cut_first <= 0`, `Annuity_end == 0`, Indexierung, `future_annuities = TRUE`, `NA`/`Inf`-Fallback), Clamping-/Mortalitätserweiterungswarnungen und Warnreihenfolge, IBNR-Modell/Rundung/Transform/Pools inklusive integer-Expositionstypen, `prepare_ibnr()` sowie Spezialschäden (vollständig, nur Annuitäten, nur Rückversicherung, keine, ein Schaden, leer, mehrere Annuitäten, mehrere Schäden mit Annuitäten-Wiederverwendung) und unveränderten `.Random.seed` ab. Ein deterministischer Differential-Fuzz mit 131 Fällen (plus 48 Fälle der Review-Fix-Runde für integer/double/NA-Expositionen und Matrizen) lieferte byte-identische serialisierte Ergebnisse (Werte, Fehler, Warnungen, RNG) zwischen Baseline und Kandidat. Can-fail-Mutationen in einer Scratch-Kopie (M1–M10, u. a. fehlender `cut_first`-Guard, Age-Shift-Offset, unterdrückte Geburtsjahr-Warnung, vertauschte `tabulate()`-Zählung, fehlender Rundungsrest, vertauschte Origin-Reihenfolge, verschobene Pool-Faktorstufen, falsche Annuitätenzeilen, erste XL-Indexzeile für alle Schäden, Rückfall auf `vapply(..., numeric(1))`) machen die jeweiligen Tests zuverlässig rot. Review-Verdikt: r1 `changes_needed` (1 Finding), behoben in `81492ce` mit Regressionstest; r2 `ready` mit 0 Findings. Issue #1 bleibt für die übrigen Punkte von Roadmap-Punkt 3 (P2.4 und restliche P3-Punkte) offen.

### Update 2026-12-18 00:25:32 UTC

##### PR #8 — Roadmap-Punkt 3 (dritter/finaler Meilenstein): `sicr_series()`-Setup-Wiederverwendung (P2.4) und restliche P3-Punkte

Mit PR #8 wurde der dritte und letzte Meilenstein aus Roadmap-Punkt 3 von Issue #1 umgesetzt und als `c112a3a3bced91acbf63cb80719c286439cdb19f` am `2026-12-18T00:23:41Z` (UTC) gemergt (Branch `oc1/roadmap-item3-series-p3`, finaler Head `486adc5d4cdd8ed4772e41213dce92afd40253a8`). Die Änderungen bleiben vollständig verlustfrei: keine neuen Features, Exporte, Parameter oder Abhängigkeiten, weiterhin R, und Ergebnisse inklusive Attribute, Dimnames, Warnungs-/Fehlerbedingungen und `.Random.seed` sind bei festen Seeds bitgleich zum Ausgangsstand `sicr` 1.1.1.

**Was umgesetzt wurde und wo es wirkt:**

- **P2.4 `sicr_series()`-Setup-Wiederverwendung (`R/sicr.R`, `R/plots.R`):** Der deterministische Vorbereitungs- und Simulationskern von `sicr()` wurde in die internen Helfer `.sicr_prepare()` und `.sicr_simulate()` aufgeteilt; die öffentliche Signatur von `sicr()` bleibt unverändert. `sicr_series()` ruft `.sicr_prepare()` nun einmal auf und führt pro Realisierung nur `.sicr_simulate(prepared, n = 1, seed = seed - 1 + realisation, ...)` aus, statt Validierung, `pools2matrix()`, `prepare_ibnr()`, Annuitätenmatrizen, XL-Index-/State-Vorbereitung und Quota-Share-Lookups n-mal zu wiederholen. Jede Realisierung setzt weiterhin `set.seed(seed - 1 + realisation)` vor der Ziehung; Anzahl und Reihenfolge der RNG-Ziehungen sind unverändert. Die Setup-Warnungsbedingungen werden samt ursprünglichem `conditionCall()` (rekonstruierter ursprünglicher `sicr(n = 1, ...)`-Aufruf) gespeichert und pro Realisierung identisch wiederholt; auch Setup-Fehler behalten ihren ursprünglichen `conditionCall()`. Die pro Realisierung neu allokierten Ausgabe-/Akkumulator-Arrays bleiben in `.sicr_simulate()`.
- **P3 `plot_pools_overview()` (`R/plots.R`):** Der interne Helfer `.pools_overview_sizes()` ersetzt die 75-fache inkrementelle `rbind()`-Wachstumsschleife durch vorab allokierte Vektoren und einen einmalig aufgebauten Dataframe mit kompakten automatischen Zeilennamen und Attributreihenfolge `names, row.names, class`. Werte, Typen, Faktor-Level und Attribute sind `identical()` zum bisherigen Ergebnis; einzig ein internes, nicht semantisches R-Growable-Flag der Spaltenvektoren unterscheidet die Rohserialisierung, was in Tests und PR dokumentiert ist.
- **P3 `R/Excel_Output.R`:** Der interne Helfer `.sicr_sheet_data()` ersetzt die temporären `cbind()`-/`rbind()`-Kopien in `add_sicr_worksheet()` durch eine vorab allokierte Matrix; Werte, Zeilen-/Spaltennamen und Dimensionen bleiben roh-serialisierungsgleich. Der neue Test liest geschriebene Arbeitsblattzellen über `openxlsx2::wb_to_df()` zurück und prüft Kopfzeile, Zeilennamen und Datenzellen.
- **P3 `generate_xl_indices_per_claim()` (`R/reinsurance.R`):** Die Funktion ist vektorisiert (vorbereitete Origin-Jahres-Lookups, FIC/APK/SIC/keine-Regeln und `cumprod()`-Vektoren je eindeutigem Jahr statt `which()`/`ifelse()`/`cumprod()` pro Origin-Jahr); der ursprüngliche Schleifenpfad bleibt als interner `.generate_xl_indices_per_claim_reference()` für Duplikate/fehlende Jahre/Randfälle erhalten, sodass Ergebnisse und Fehlermeldungen exakt gleich bleiben.
- **P3 `Quota_share`-Lookups (`R/sicr.R`):** Die wiederholten `reinsurance$Quota_share[match(...)]`-Lookups für bekannte Schäden und IBNR-Zeilen wurden in `.sicr_prepare()` vorgezogen; die Ausgabewerte sind unverändert.
- **Review-Fixes:** Review r1 am Head `45d7a99` (`ready`, 4 Nits: `conditionCall()` der Setup-Warnungen, Formulierung zur Ausgabeallokation im PR-Text, veraltete `R/small_claims.R:609`-Referenz, fehlende Arbeitsblattzell-Prüfung; Bericht https://github.com/56eli/aktuar3/pull/8#issuecomment-7825310922) wurde in `486adc5` behoben (Antwort https://github.com/56eli/aktuar3/pull/8#issuecomment-7825490842). Re-Review r2 am finalen Head: `ready`, nur noch ein PR-Text-Nit (M4-Mutationszeilenreferenz auf `test-sicr.R:515-517`), behoben per PR-Text (Antwort https://github.com/56eli/aktuar3/pull/8#issuecomment-7825659330).

**Laufzeitgewinn (PR #8, versioniertes Messartefakt unter `benchmarks/issue-1/step-5/`, R 4.3.3, fester Seed 12345, Aufwärmlauf, Mediane auf derselben Box; Baseline `origin/main` `de9299e`, Kandidatenbibliothek am gemessenen Head `45d7a99`):**

| Fall | Ausgangsstand | Nach PR #8 | Änderung |
|---|---:|---:|---:|
| `sicr_series()` Minimalbeispiel, `n = 5` | 0,688000 s | 0,650000 s | −5,5 % |
| `sicr_series()` vollständiges Beispiel, `n = 5` | 1,003000 s | 0,805000 s | −19,7 % |
| `sicr()` vollständiges Beispiel, `n = 5` | 0,329000 s | 0,300000 s | −8,8 % |
| `sicr()` Minimalbeispiel, `n = 1` | 0,047000 s | 0,046000 s | −2,1 % (Rauschen) |
| `generate_xl_indices_per_claim()`, vollständig | 0,003250 s | 0,002100 s | −35,4 % |
| Größen-Dataframe in `plot_pools_overview()` (`rbind()`-Schleife) | 0,047100 s | 0,000310 s | −99,3 % (≈152×) |
| Arbeitsblatt-Datenmatrix (`cbind()`/`rbind()`) | 0,000490 s | 0,000430 s | −12,2 % |
| `plot_pools_overview()`, vollständiges Beispiel | 0,262000 s | 0,204000 s | −22,1 % |
| `add_sicr_worksheet()`, vollständiges Beispiel | 0,298000 s | 0,317000 s | +6,4 % (Rauschen; `openxlsx2` dominiert) |

`Rprof(interval = 0.01)` zeigt bei zwei Aufrufen von `sicr_series(full, n = 3)`, dass die wiederholten Setup-Einträge (`generate_annuity_payments()`, `.xl_prepare_state()`, `generate_xl_indices_per_claim()`) aus der Top-Liste verschwunden sind; bei `generate_xl_indices_per_claim()` entfallen die per-Origin-Jahr-Einträge `which()`/`ifelse()`/`c()`/`cumprod()`. Die Einzelmessungen schwanken auf der geteilten Box; Rohwerte stehen in `baseline.txt` und `after.txt`.

**Funktionalität und Nachweise:** Die bestehende `testthat`-Suite ist grün (`[ FAIL 0 | WARN 0 | SKIP 0 | PASS 344 ]` in 14,1 s am finalen Head `486adc5`; Ausgangsstand `de9299e`: 313 Assertions; 31 neue Assertions, u. a. Golden-Hashes, `conditionCall()`-Hashes und zurückgelesene Arbeitsblattzellen). Golden-/RNG-Tests pinnen `sicr_series()` (minimal/vollständig, `n = 2/3`, Spalten-Subsets, `drop_ibnr_claims`, `.Random.seed`), `sicr()`-Warnungsbedingungen und Setup-Fehler, `generate_xl_indices_per_claim()` inklusive Referenzvergleich und Fehlermeldung, `plot_pools_overview()`-Datengrößen (`identical()`, `dput()`-Hash, Attribute, Level, Typ) sowie `.sicr_sheet_data()`/`add_sicr_worksheet()`. Ein 35-Fall-Differenz-Fuzz für `sicr_series()`/`generate_xl_indices_per_claim()` und ein 30-Fall-Fuzz für den Excel-Helfer ergaben byte-identische Ergebnisse/Warnungen/Fehler/`.Random.seed` gegen die Baseline; der Bedingungsvergleich (Warnungen/Fehler beider Einstiegspunkte inklusive `conditionCall()`) ist byte-identisch. Can-fail-Mutationen M1–M9 in einer Scratch-Kopie (Seed-Offset, deaktivierte Warnungswiederholung, FIC-Margin, Datengrößen-Reihenfolge, Excel-Spalte, Quota-Share-Lookup, `call = NULL`, `call. = FALSE`, Arbeitsblattdaten eine Zeile tiefer) machen die jeweiligen Tests zuverlässig rot. Das Issue #3 bleibt als laufendes Fortschrittsprotokoll offen.

### Update 2026-12-18 01:30:51 UTC

##### PR #9 — Follow-up zu aktuar2 Issue #58: Speed-Kandidaten A (`sample_ibnr()`), C (Future-Annuitäten-Scan) und B (`generate_history_per_claim()`)

Mit PR #9 wurde der vom Owner angeforderte Follow-up aus aktuar2 Issue #58 umgesetzt und als `45ac75f790ab8805edd55f63645898b24ed41179` am `2026-12-18T01:29:23Z` (UTC) gemergt (Branch `oc1/speed-aktuar2-58-candidates`, finaler Head `182508ba29f2fd3d269adbe77ce70a7c1f0d2a82`). Die Änderungen bleiben vollständig verlustfrei: keine neuen Features, Exporte, Parameter oder Abhängigkeiten, weiterhin R, und Ergebnisse inklusive Attribute, Dimnames, Warnungs-/Fehlerbedingungen und `.Random.seed` sind bei festen Seeds bitgleich zum Ausgangsstand `sicr` 1.1.1.

**Was umgesetzt wurde und wo es wirkt:**

- **Kandidat A — `sample_ibnr()` (`R/sicr.R`):** `Vectorize(non_vec_history)` durch direkte Matrixkonstruktion für reguläre ganzzahlige Shifts ersetzt (mit `Vectorize()`-Fallback für negative/nicht-ganzzahlige/nicht-finite/NA Shifts). IBNR-Metadaten werden pro `.sicr_simulate()`-Aufruf in einer lokalen Cache-Umgebung mit exakten `identical()`-Guard-Bedingungen zwischengespeichert. `which(..., arr.ind = TRUE)` durch lineare `which()`-Indizes mit `%/%`/`%%` in derselben spaltenweisen Zellreihenfolge ersetzt. Direkter zusammenhängender Faktor-Lookup für numerische, endliche, ganzzahlige, duplikatfreie `indices$Calendar_year` mit unbenanntem numerischem `Transition_factor`; fehlende Jahre/ungültige Lookups fallen auf den ursprünglichen `apply_index()`-Aufruf zurück, damit Fehlermeldung und `conditionCall()` exakt bleiben. Die Leading-Zero-Schleife pro Zeile wurde durch eine gecachte vektorisierte Maske auf dem 250-Spalten-Zukunftsausschnitt ersetzt; der ursprüngliche `seq(leading_zeros[current_row])`-Loop bleibt für unreguläre Leading Zeros (inklusive `seq(0)`-Eigenheit) erhalten. Doppel-Transponierung/Tail-Trimmen durch Spalten-Subset (`drop = FALSE`) und gecachte IBNR-XL-Claims-Dataframe ersetzt; Anzahl/Reihenfolge der RNG-Ziehungen (`sample_1()`-Aufrufe) unverändert.
- **Kandidat C — Future-Annuitäten-Scan (`R/sicr.R`):** Die 3D-Arrays `future_annuities_indices`/`future_annuities_indices_accum` durch 2D-Blockmatrizen (`claims_count × (5 * end_of_tail)`, Spalten layer-major dann Jahr) ersetzt, sodass lineares `which(mat > 0)` exakt die alte 3D-Reihenfolge `which(..., arr.ind = TRUE)` (Zeile → Jahr → Layer) für Scan und RNG liefert. Index-Verhältnis pro benötigter Zukunftsspalte einmalig vorberechnet (`match(last_orig_year + needed_cols, indices$Calendar_year)`) und `tail_factor()` pro positivem Event vektorisiert; die gleiche `roll_out_annuity()`-Aufrufreihenfolge und Multiplikationsreihenfolge `(rollout * ratio) * tf` bleiben erhalten. Für nicht-finite Tail-Parameter, fehlende Indexjahre, nicht-numerische/benannte Faktorvektoren und andere unreguläre Eingaben bleibt die ursprüngliche `apply_index()`/`tail_factor()`-Schleife als Fallback erhalten; `include_future_annuities || detailed_export`, Allokation/Befüllung und die detaillierten 10–14 Ausgabe-Layer bleiben unverändert (2D-Blöcke werden layermäßig zurückgemappt).
- **Kandidat B — `generate_history_per_claim()` (`R/basic.R`):** Interner `.generate_history_per_claim_fast()`-Pfad für das vollständige Gitter: ganzzahliger Schlüssel in spaltenweisen linearen Indizes, direkte Matrixbefüllung bei eindeutigen Schlüsseln und `rowsum(..., reorder = FALSE)` an den Positionen des ersten Schlüssels bei Duplikaten. Setzt exakt `Claim_id`/`Calendar_year`-Dimnames und die dynamisch beim Laden aus einem Probe-Objekt ermittelte `[.table`-Ergebnisklasse (`.sicr_history_table_class`, R 4.4 `"table"` vs. R 4.6 `c("xtabs", "table")`), nicht hartcodiert. Fällt unverändert auf die bestehenden `xtabs()`-/Merge-Pfade zurück bei fehlenden/zusätzlichen Kalenderjahren, NA/nicht-finiten/nicht-double Zielen, nicht-character/NA IDs, nicht-ganzzahligen/gebrochenen Jahren, einzelner/leerer Zeilenzahl, nicht-ganzzahligen Grenzen, nicht-standardmäßigen Dataframe-Klassen oder fehlenden Standardattributen, Faktor-IDs usw.; zusätzliche nicht-standardmäßige Attribute werden auf dem Fast-Path angenommen und identisch wie beim ursprünglichen `xtabs()`-Pfad verworfen.
- **Optionale Kandidaten D/E:** D (gecachte `tail_factor`-Tabelle in `sample_next_year()`) wurde profiliert und bewusst nicht aufgenommen: `pmin`/`tail_factor`-Eigenzeit war klein, die zusätzlichen Guard-/Index-Prüfungen überwogen. E (`outer()`/Maske in `generate_annuity_payments()`) war nicht material: Setup läuft einmal pro `sicr_series()`-Aufruf, `generate_annuity_payments()` erschien nicht in den Top-Self-Times.
- **Tests und Messartefakt:** Neue Golden-/Fallback-Tests in `tests/testthat/test-basic.R` und `tests/testthat/test-sicr.R`; neues versioniertes `benchmarks/issue-1/step-6/{measure.R,README.md,baseline.txt,after.txt}` (Schritte 1–5 unverändert).
- **Review:** Review r1 am Head `8518922` (`ready`, 2 Doku-/Präzisions-Nits zu Rprof-Formulierung und Attribut-Beschreibung; Bericht https://github.com/56eli/aktuar3/pull/9#issuecomment-7826760297) wurde in `182508b` (nur Step-6-README und Testkommentar, kein R-Code) behoben (Antwort https://github.com/56eli/aktuar3/pull/9#issuecomment-7826795331); Re-Review r2 am finalen Head: `ready`, 0 Findings (Bericht https://github.com/56eli/aktuar3/pull/9#issuecomment-7826907070).

**Laufzeitgewinn (PR #9, versioniertes Messartefakt unter `benchmarks/issue-1/step-6/`, R 4.3.3, fester Seed 12345, Aufwärmlauf, Mediane auf derselben Box; Baseline `origin/main` `c112a3a`, Kandidat `8518922`):**

| Fall | Ausgangsstand | Nach PR #9 | Änderung |
|---|---:|---:|---:|
| `sicr()` vollständiges Beispiel, `n = 5` | 0,395 s | 0,293 s | −25,8 % |
| `sicr()` Minimalbeispiel, `n = 1` | 0,071 s | 0,044 s | −38,0 % |
| `sicr()` vollständiges Beispiel ohne Annuitäten, `n = 5` | 0,222 s | 0,218 s | −1,8 % (Rauschen) |
| `sicr()` vollständiges Beispiel, `n = 1`, `detailed_export = TRUE` | 0,152 s | 0,118 s | −22,4 % |
| `generate_history_per_claim()` vollständiges Gitter, 12k Zeilen | 0,0198 s | 0,0040 s | −79,8 % |
| `generate_history_per_claim()` `extended_claims_data`-History | 0,04015 s | 0,0070 s | −82,6 % |

Die geteilte Box war während der Läufe belastet; die Rohminima in `baseline.txt`/`after.txt` zeigen dieselbe Richtung für Kern- und History-Fälle (vollständig `n = 5` min 0,310 → 0,279 s; vollständiges Gitter min 0,0162 → 0,0038 s; erweiterte History min 0,03685 → 0,00685 s). Der Fall ohne Annuitäten isoliert Kandidat A (`sample_ibnr()`) und liegt in diesem Lauf im Rauschen; das vollständige Beispiel nimmt Kandidat C (Future-Annuitäten-Scan) hinzu, der den größeren Teil des Kernschleifen-Gewinns ausmacht. Die committeten `Rprof(interval = 0.01)`-Top-18-Eigenzeit-Ausschnitte werden von gemeinsamen Loop-/Setup-Einträgen dominiert (`sample_next_year`, `.xl_cashflow_internal`, `inc2cum`, `pools2matrix()`); keiner der beiden Top-18-Ausschnitte zeigt `apply_index`, daher ist ein Vorher/Nachher-Top-Eintrag-Vergleich für `apply_index` in der verfügbaren Top-18-Liste nicht sichtbar. `sample_ibnr` erscheint mit 0,02 Eigenzeit in den After-Top-18 (fehlt in den Baseline-Top-18). Die Einzelmessungen schwanken auf der geteilten Box; Rohwerte stehen in `baseline.txt` und `after.txt`.

**Funktionalität und Nachweise:** Die bestehende `testthat`-Suite ist grün (`[ FAIL 0 | WARN 0 | SKIP 0 | PASS 405 ]` in 14,5 s am Head `8518922`, dessen R-Paketcode identisch zum finalen Head `182508b` ist; Ausgangsstand `main`: 344 Assertions; 61 neue Assertions); auf dem finalen Head `182508b` wurde gezielt `test-basic` mit `[ FAIL 0 | WARN 0 | SKIP 0 | PASS 71 ]` in 1,0 s geprüft. Golden-/RNG-/Rohstruktur-Tests pinnen die bestehenden `sicr()`-Golden-Hashes, ungeordnete/doppelte Indexjahre, Shift 0, Leading-Zero-Eigenheiten, `apply_index()`-Fehlerpfad/`conditionCall()`, benannte/NA-Faktoren, fehlende Zukunftsjahre, `detailed_export` ohne IBNR sowie `generate_history_per_claim()` gegen eine explizite `xtabs`-Referenz per `identical()` und `serialize(..., version = 2L)` inklusive dynamischer `[.table`-Klasse und Attributverwerfung. Ein 64-Szenarien-Differenzvergleich Baseline vs. Kandidat (öffentliche `sicr()`-Aufrufe, `.sicr_simulate()`-Varianten, unreguläre Shifts/Indizes, Fallbacks, Exporte) ergab byte-identische Ergebnis-/Warnungs-/Fehler-Hashes und `.Random.seed`-Hashes (`ALL 64 IDENTICAL`). Can-fail-Mutationen M1–M10 in einer Scratch-Kopie (Kandidat A: Verhältnis invertiert, `%/%`/`%%` vertauscht, `seq()`→`seq_len()`; Kandidat C: Verhältnis invertiert, Layer-Block-Reihenfolge vertauscht, Scan-Reihenfolge umgekehrt; Kandidat B: Duplikat-Summe fallengelassen, zeilenweiser statt spaltenweiser Schlüssel, Integer-Guard entfernt, Klasse `"matrix"` gesetzt) wurden alle von den jeweiligen Tests getötet. Das Issue #3 bleibt als laufendes Fortschrittsprotokoll offen.

### Update 2026-12-18 03:11:33 UTC

##### PR #11 — Issue #10 Schritt 1: Datenpfad-Basis (`claims_data_ok()`, `pools2matrix()`)

PR #11 wurde am `2026-12-18T03:11:06Z` (UTC) als `21e34bbfe6727d62a465eb3c2125050a4be4b41f` gemergt (Branch `oc1/issue10-step1-datapath`, finaler Head `5e546796e0907dd7e1ebb7705782a12045c958ab`; Basis `45ac75f790ab8805edd55f63645898b24ed41179`). Die Änderung bleibt verlustfrei: keine neuen Features, Exporte, Parameter, Imports oder Abhängigkeiten, weiterhin R; Ergebnisse, Dimnames, Attribute, Goldens und RNG-Strom sind bitgleich zur Baseline.

**Was umgesetzt wurde:**

- **`claims_data_ok()` (`R/data_checks.R`):** Die Doppelprüfung `any(duplicated(df[, c("Claim_id", "Calendar_year")]))` nutzt im Standardfall einen exakten Schlüssel-Schnellpfad (`match()` auf `Claim_id`, `stride` aus der Jahresspanne, `anyDuplicated(keys)`). Bei ungewöhnlichen Klassen, mehrdeutigen Spaltennamen, NA/nicht-finiten Werten, nicht-ganzzahligen Jahren, Überschreitung des exakt darstellbaren Bereichs (`> 2^53`) oder nicht-numerischen/Character/Faktor-Typen greift exakt der bisherige `duplicated.data.frame()`-Pfad. Alte `cat`-Meldung und `FALSE` bleiben unverändert.
- **`pools2matrix()` (`R/sampling_preparation.R`):** Der Standardfall aus nichtleeren plain `data.frame`-Poolblöcken mit sieben schlichten, endlichen numerischen Spalten in Position 1:7 wird spaltenweise über `unclass()` + `unlist(..., use.names = FALSE)` + `dim<-` direkt in die vorallokierte `sample_matrix` kopiert. Leere, nicht-numerische, Faktor-, Character-, NA/nicht-finite, Attribut- oder anderweitig ungewöhnliche Pools sowie Blöcke mit weniger als 7 Spalten nutzen den bisherigen `as.matrix.data.frame()`-Pfad. Rückgabestruktur, Typen, Dimnames, Attribute, Werte, Warnungen und Fehler bleiben bitgleich.
- **Tests:** Neue Regressionstests in `tests/testthat/test-data_checks.R` (Duplikat mit alter Meldung/`FALSE`, gleiche `Claim_id` in anderem Jahr, andere `Claim_id` im selben Jahr, `AsIs`-Fallback, NA/Character/Faktor, fraktionelle und riesige Kalenderjahre `> 2^53`) und `tests/testthat/test-sampling_preparation.R` (Golden-Hashes/Fallbacks für Character/Faktor/NA/Inf/Date, leere Blöcke, Zusatzspalten, Integer-Blöcke, Attribute/Dimnames). Volle Suite auf dem Code-Head: `[ FAIL 0 | WARN 0 | SKIP 0 | PASS 447 ]` (13,8 s). Can-fail-Mutationen M1–M3 in Scratch-Kopie getötet (Schlüsselformel, Spaltenreihenfolge, Fallback-Zuweisung).
- **Review:** Review r1 am Head `fed4619` (`ready`, 1 Nit: Overflow-Guard ohne Testabdeckung); Fix-Commit `5e54679` ergänzt zwei Regressionstests; Re-Review r2 am finalen Head `ready`, 0 Findings (Bericht https://github.com/56eli/aktuar3/pull/11#issuecomment-7828815088).
- **Benchmark-Artefakt:** `benchmarks/issue-10/step-1/{README.md,measure.R,baseline.txt,after.txt}`, gepaarte Alternativmessung (9 Runden, Seed 12345, Warmlauf, Median/Minimum, R 4.3.3, Shared Box).

**Gemessene Laufzeitänderungen (PR #11, Median; Baseline `45ac75f` → Kandidat `5e54679`):**

| Fall | Baseline | After | Änderung |
|---|---:|---:|---:|
| `claims_data_ok()` 49 000 Zeilen | 0,0560 s | 0,0069 s | −87,7 % |
| `claims_data_ok()` 995 Zeilen | 0,00139 s | 0,00049 s | −64,7 % |
| `pools2matrix()` voll | 0,0136 s | 0,0089 s | −34,6 % |
| `pools2matrix()` minimal | 0,00835 s | 0,00170 s | −79,6 % |
| `prepare_data()` voll | 0,221 s | 0,177 s | −19,9 % |
| `prepare_data()` minimal | 0,0599 s | 0,0586 s | −2,2 % (Rauschen) |

Rohwerte, Minima und Reproduktionsbefehle stehen in `benchmarks/issue-10/step-1/`; die Shared Box ist lastabhängig. Die Roadmap-Schritte 2–5 (Simulationskern, `sicr_series`-Detailpfad, Datenvorbereitung II, Abschlussbenchmark/Legacy-Vergleich/README-Zusammenfassung) folgen als eigene PRs; Issue #10 bleibt offen.

### Update 2026-12-18 03:47:55 UTC

##### PR #12 — Issue #10 Schritt 2: Simulationskern `.sicr_simulate()` (schmale Akkumulatoren, Ausgabezusammenbau)

PR #12 wurde am `2026-12-18T03:47:31Z` (UTC) als `6810d1906daba205aa2aa7d93e8d8b09d7493365` gemergt (Branch `oc1/issue10-step2-simulate`, finaler Head `617f514a86cd24ea1f6025616db266a858ca3488`; Basis `21e34bbfe6727d62a465eb3c2125050a4be4b41f` mit Schritt 1). Die Änderung bleibt verlustfrei: keine neuen Features, Exporte, Parameter, Imports oder Abhängigkeiten, weiterhin R; Ergebnisse inklusive Attribute, Dimnames, Warnungen/Fehler und RNG-/`.Random.seed`-Strom sind bitgleich zur Baseline.

**Was umgesetzt wurde:**

- **`R/sicr.R` (`.sicr_simulate()`):**
  - `gross_accum`, `claim_accum`, `active_accum`, `future_accum` werden nur noch mit `used_columns` statt 250 Spalten allokiert; die redundanten `[, used_col_seq, drop = FALSE]`-Kopien in der Summen-/Akkumulatorbildung entfallen. `active_realisation`/`future_realisation` und die zugehörigen Akkumulatoren werden nur bei aktiver Schicht geführt; `gross_used` bildet `claim + active + future` in derselben Additionsreihenfolge (fehlende Schichten tragen `+ 0` bei) und speist `sum(gross_used)` in `gross_results`.
  - Annuitäten-Schichten werden nur bei gesetztem `include_active_annuities` bzw. `include_future_annuities` akkumuliert/ausgegeben; Ausgabeebenen 4/5 bleiben sonst exakt null.
  - Ausgabezuweisungen der Hauptschichten nutzen `output[1:claims_count, used_col_seq, ...]`; Detailakkumulatoren (Schichten 8/9/15) sind auf die tatsächlich geschriebenen Spalten begrenzt. Schicht 6 wird für bekannte Zeilen weiterhin voll (250 Spalten) zugewiesen, damit der XL-Referenz-Fallback nicht-finite Werte (z. B. NA-`Transition_factor`) auch außerhalb `used_col_seq` erhält; IBNR-Schichten werden voll zugewiesen. Schicht 2 wird direkt aus den vorhandenen Matrizen (bekannte Zeilen und IBNR-Zeilen getrennt) gebildet; die Quota-Schicht nutzt den Schnellpfad für bekannte Zeilen nur bei endlicher, nichtnegativer `quota_share_known` (inkl. Schutz vor `-0`) und fällt sonst auf die volle Rechnung zurück.
  - `detailed_export = TRUE` (Schichten 8–15) bleibt bitgleich; RNG-Reihenfolge/Ziehungen unverändert.
- **Tests:** Neue Golden-/RNG-/Randfalltests in `tests/testthat/test-sicr.R` für `full`, `minimal`, `noann` mit `n = 5`, `detailed_export = TRUE/FALSE`, aktive/zukünftige Renten einzeln aus, NA-`Transition_factor`-Fallback (Schicht 6/2 außerhalb `used_col_seq`), nicht-finite/negative `Quota_share` (bekannte und IBNR-Zeilen). 23-Szenarien-Differenzvergleich Baseline vs. Kandidat: Golden-Hash inkl. Attribute und `.Random.seed` in allen 23 Szenarien identisch. Volle Suite auf dem finalen Head: `[ FAIL 0 | WARN 0 | SKIP 0 | PASS 495 ]` (18,8 s). Can-fail-Mutationen M1–M4 in Scratch-Kopien getötet (Quota-Fallback entfernt, Schicht 6 nur `used_col_seq`, Schicht 2 nur `used_col_seq`, zukünftige Renten in `gross_used` ignoriert).
- **Review:** Review r1 am Head `617f514` mit Verdict `ready`, 0 Findings (Bericht https://github.com/56eli/aktuar3/pull/12#issuecomment-7829481790); Tests inkl. `test-sicr.R` (126 PASS) und vier unabhängige Can-fail-Mutationen nachgefahren.
- **Benchmark-Artefakt:** `benchmarks/issue-10/step-2/{README.md,measure.R,baseline.txt,after.txt}`, gepaarte Alternativmessung (9 Runden, Seed 12345, Warmlauf, Median/Minimum, R 4.3.3, Shared Box; Baseline `21e34bb` = mit Schritt 1).

**Gemessene Laufzeitänderungen (PR #12 kumulativ mit Schritt 1; Baseline `21e34bb` → Kandidat `617f514`):**

| Fall | Baseline Median | After Median | Änderung Median | Änderung Minimum |
|---|---:|---:|---:|---:|
| `sicr()` full, `n = 5` | 0,295 s | 0,279 s | −5,4 % | −8,0 % |
| `sicr()` minimal, `n = 1` | 0,0674 s | 0,0305 s | −54,7 % | −54,2 % |
| `sicr()` noann, `n = 5` | 0,227 s | 0,187 s | −17,6 % | −18,3 % |
| `sicr()` full, `n = 1`, `detailed_export = TRUE` | 0,1225 s | 0,105 s | −14,3 % | −15,3 % |
| `sicr()` full, `n = 1` | 0,105 s | 0,121 s | +15,2 % | +15,3 % |
| `sicr()` minimal, `n = 5` | 0,105 s | 0,0915 s | −12,9 % | −21,9 % |
| `sicr()` noann, `n = 1` | 0,1308 s | 0,0662 s | −49,4 % | −49,0 % |
| `sicr_series()` full, `n = 5` | 0,773 s | 0,909 s | +17,6 % | −4,1 % |
| `sicr_series()` minimal, `n = 5` | 0,569 s | 0,286 s | −49,7 % | −47,8 % |

Die vier Hauptszenarien (`full n=5`, `minimal n=1`, `noann n=5`, `full n=1 detailed`) sinken in Median und Minimum deutlich. Bei kleinsten Einzelaufrufen (`sicr full n=1`, `sicr_series full n=5`) liegt die Shared-Box-Streuung in derselben Größenordnung wie der Unterschied; daraus wird kein Gewinn/Verlust abgeleitet. Rohwerte und Reproduktionsbefehle in `benchmarks/issue-10/step-2/`. Die Roadmap-Schritte 3–5 folgen als eigene PRs; Issue #10 bleibt offen.

### Update 2026-12-18 04:17:00 UTC

##### PR #13 — Issue #10 Schritt 3: `sicr_series()` nur bei Bedarf `detailed_export = TRUE`

PR #13 wurde am `2026-12-18T04:16:41Z` (UTC) als `e57954415b2d4748c45d5d2040d9d5f5e67cb173` gemergt (Branch `oc1/issue10-step3-series`, finaler Head `302ef32728be514b0f2da708a29e8d5ba5591ffe`; Basis `6810d1906daba205aa2aa7d93e8d8b09d7493365` mit Schritten 1+2). Die Änderung bleibt verlustfrei: keine neuen Features, Exporte, Parameter, Imports oder Abhängigkeiten, weiterhin R; Ergebnisarray, Spaltennamen, Dimensionen, Attribute, RNG-/`.Random.seed`-Strom und Warnungs-/Fehlerverhalten sind bitgleich.

**Was umgesetzt wurde:**

- **`R/plots.R` (`sicr_series()`):** Die Detailebenen (`Reserve_class`, `Dev_year`, `Future_annuities_index1` … `Future_annuities_index5`, `Random_sampling_index`) werden als eigene Liste erkannt; `needs_detailed_export <- any(columns %in% detailed_column_names)`. Der Aufruf von `.sicr_simulate()` erhält `detailed_export = needs_detailed_export`: `FALSE` ohne angeforderte Detailebene, sonst `TRUE` wie bisher. Der `series_condition_call`/Warnungs-`conditionCall` in `.sicr_prepare` bleibt unverändert (`detailed_export = TRUE` im gequoteten `sicr()`-Aufruf); unbekannte Spalten und leere `columns` werden exakt wie bisher behandelt.
- **Tests (`tests/testthat/test-sicr.R`):** Golden-/RNG-Tests für `sicr_series()` mit Detailspalten (alle Detailebenen plus `Claim_payments`, einzelne Detailspalte, `drop_ibnr_claims = TRUE/FALSE`) und Default-Spalten; leere/duplizierte `columns`; unveränderte Fehlermeldung bei unbekannten Spalten; Warnungs-/Fehler-`conditionCall` mit Detailspalten; ein per `trace()` instrumentierter Test prüft direkt das an `.sicr_simulate()` übergebene `detailed_export` (`FALSE` für Default-/Nicht-Detail-/leere/duplizierte Nicht-Detail-Spalten, `TRUE` für jede Detailebene und gemischte/duplizierte Detailspalten). Volle Suite auf dem finalen Head: `[ FAIL 0 | WARN 0 | SKIP 0 | PASS 536 ]` (22,3 s). Can-fail-Mutationen beidseitig in Scratch-Kopien getötet: immer `FALSE` → `FAIL 3 | PASS 143`; immer `TRUE` → `FAIL 5 | PASS 162`.
- **Review:** Review r1 am Head `302ef32` mit Verdict `ready`, 0 Findings (Bericht https://github.com/56eli/aktuar3/pull/13#issuecomment-7829976320); Tests, Baseline-Vergleich und beide Can-fail-Richtungen unabhängig nachgefahren.
- **Benchmark-Artefakt:** `benchmarks/issue-10/step-3/{README.md,measure.R,baseline.txt,after.txt}`, gepaarte Alternativmessung (9 Runden, Seed 12345, Warmlauf, Median/Minimum, R 4.3.3, Shared Box; Baseline `6810d19` mit Schritten 1+2 → isolierter Effekt von Schritt 3).

**Gemessene Laufzeitänderungen (PR #13 isoliert; Baseline `6810d19` → Kandidat `302ef32`):**

| Fall | Baseline Median | After Median | Änderung Median | Änderung Minimum |
|---|---:|---:|---:|---:|
| `sicr_series()` full, `n = 5` | 0,741 s | 0,369 s | −50,2 % | −50,3 % |
| `sicr_series()` minimal, `n = 5` | 0,207 s | 0,157 s | −24,2 % | −27,5 % |
| `sicr_series()` full, `n = 5`, Detailspalten | 0,684 s | 0,687 s | +0,4 % | −0,6 % |
| `sicr_series()` minimal, `n = 5`, Detailspalten | 0,257 s | 0,262 s | +1,9 % | +0,0 % |
| `sicr_series()` full, `n = 5`, Nicht-Detail-Mehrspalten | 0,799 s | 0,435 s | −45,6 % | −45,0 % |

Die beiden Hauptszenarien sinken in Median und Minimum deutlich; bei den Detailspalten-Fällen bleibt `detailed_export = TRUE`, die Unterschiede liegen im Shared-Box-Rauschen und werden nicht als Gewinn/Verlust gewertet. Rohwerte und Reproduktionsbefehle in `benchmarks/issue-10/step-3/`. Die Schritte 4–5 folgen als eigene PRs; Issue #10 bleibt offen.

### Update 2026-12-18 05:18:00 UTC

##### PR #14 — Issue #10 Schritt 4: Basis-R-Schnellpfade für `filter_large_claims()` und `attach_future_annuities()`

PR #14 wurde am `2026-12-18T05:17:23Z` (UTC) als `d71de5a04d127132b3790b6e3a36f3c8f945a9e6` gemergt (Branch `oc1/issue10-step4-datafun`, finaler Head `21a071fcec6a662172604ad86ba42a1f6016590b`; Basis `e57954415b2d4748c45d5d2040d9d5f5e67cb173` mit Schritten 1–3). Die Änderung bleibt verlustfrei: keine neuen Features, Exporte, Parameter, Imports oder Abhängigkeiten, weiterhin R; Ergebnisse inklusive Attribute, Typen, Warnungen/Fehlertexten und `conditionCall()` sind bitgleich zur Baseline.

**Was umgesetzt wurde:**

- **`filter_large_claims()` (`R/data_functions.R`):** Reiner Basis-R-Schnellpfad für den Standardfall (Character-`Claim_id`, endliche numerische Jahre/`Ind_incurred` ohne NA, keine bereits vorhandenen abgeleiteten Spalten/doppelten Spaltennamen): Auswahl über `Ind_incurred > threshold` (strenges `>`), `Large_since = min(Calendar_year)` je `Claim_id`, Anpassung für `Origin_year < first_orig_year` (`Origin_year + expected_year_of_growing_large - 1`), abgeleitete Spalten `Dev_year_of_growing_large` und `Dev_year_since_large`, Sortierung `Origin_year, Claim_id, Calendar_year` (radix/dplyr-kompatibel), Attribut `threshold` sowie Spaltenreihenfolge/Typen/Attribute/`row.names` wie bisher. Exakter Fallback auf die bisherige dplyr-Logik bei ungewöhnlichen Typen (z. B. Faktor), NA/nicht-finiten Werten, nicht-numerischen/nicht-skalaren Parametern, vorhandenen neuen Spalten oder Warnungsfällen.
- **`attach_future_annuities()` (`R/data_functions.R`):** Basis-R-Schnellpfad für den Standardfall: `new_annuity_number = row_number()` je `(Claim_id, Entering_year)` in Pool-Reihenfolge, exakte Warnung bei >5 Annuitäten in einer Gruppe, `New_annuity_1..5 = (new_annuity_number == i) * row_number()` mit globalem Zeilenindex der ungruppierten Pooltabelle, Aggregation je `(Claim_id, Entering_year)` mit Summe, Join auf `Claim_id` + `Calendar_year = Entering_year`, NA→0, fünf neue Spalten/Attribute (`pool_of_annuities`) inkl. leerer Input/Pool. Wie dplyr `left_join` gleicht der Schnellpfad die Schlüsseltypen an: ganzzahlige `Calendar_year` wird bei double `Entering_year` auf double gehoben (Pool-Attribut behält den Pool-Typ). Exakter Fallback auf dplyr bei ungewöhnlichen Typen/Spalten, NA oder nicht sicher abbildbaren Schlüsseln.
- **Tests (`tests/testthat/test-data_functions.R`):** Golden-/Attribut-/Spalten-/Typtests; Edge Cases: NA-Rows, Faktor-/Nichtstandard-Spalten, leere Tabelle, leerer/`NULL`-Pool, >5 Annuitäten mit exakter Warnung, mehrere Origins pro `Claim_id`, `== threshold`/Warnung bei keinem Treffer, unsortierte Eingabe (radix), Attribut-/Row-Names-Erhalt, globaler Pool-Zeilenindex, gemischte integer/double-Jahrestypen in beide Richtungen. Volle Suite auf dem finalen Head: `[ FAIL 0 | WARN 0 | SKIP 0 | PASS 602 ]` (28,5 s). 34-Szenarien-Differentialvergleich Baseline vs. Kandidat byte-identisch. Can-fail-Mutationen M1–M4 in Scratch-Kopien getötet.
- **Review:** Review r1 am Head `64607a0`: `changes_needed` mit 2 Findings (blocking: fehlende integer→double-Jahrestypangleichung bei gemischten `Calendar_year`/`Entering_year`; nit: PR-Wortlaut zu negativen Parametern). Fix-Commit `b537d95`/Head `21a071f`: Typangleichung plus Tests/Can-fail, PR-Text korrigiert, Benchmark auf Fix-Code aktualisiert. Re-Review r2: `ready`, 0 Findings (Bericht https://github.com/56eli/aktuar3/pull/14#issuecomment-7831082797).
- **Benchmark-Artefakt:** `benchmarks/issue-10/step-4/{README.md,measure.R,baseline.txt,after.txt}`, gepaarte Alternativmessung (9 Runden, Seed 12345, Warmlauf, Median/Minimum, R 4.3.3, Shared Box; Baseline `e579544` mit Schritten 1–3 → isolierter Effekt von Schritt 4).

**Gemessene Laufzeitänderungen (PR #14 isoliert; Baseline `e579544` → Kandidat `21a071f`):**

| Fall | Baseline Median | After Median | Änderung Median | Änderung Minimum |
|---|---:|---:|---:|---:|
| `prepare_data()` voll | 0,183 s | 0,115 s | −37,2 % | −39,2 % |
| `prepare_data()` minimal | 0,0606 s | 0,0196 s | −67,7 % | −69,4 % |
| `filter_large_claims()` voll | 0,0602 s | 0,0090 s | −85,0 % | −84,8 % |
| `filter_large_claims()` minimal | 0,01945 s | 0,00075 s | −96,1 % | −96,4 % |
| `attach_future_annuities()` voll | 0,0413 s | 0,0078 s | −81,1 % | −80,7 % |
| `attach_future_annuities()` minimal | 0,02535 s | 0,0010 s | −96,1 % | −96,0 % |

Der Hotspot-Gewinn in `prepare_data()` übertrifft das Ziel deutlich; Rohwerte und Reproduktionsbefehle in `benchmarks/issue-10/step-4/`. Schritt 5 (Abschluss-Gesamtbenchmark gegen Legacy 1.1.1 und Ausgangsstand `45ac75f`, deutsche README-Zusammenfassung, Abschluss-Handoff) folgt als eigener PR; Issue #10 bleibt offen.

### Update 2026-12-18 06:10:44 UTC

##### Abschluss Issue #10 — Geschwindigkeits-Roadmap Runde 2 (PRs #11–#15 gemergt)

Die Roadmap aus Issue #10 ist vollständig umgesetzt und gemergt: Schritt 1 PR #11 (`2026-12-18T03:11:06Z`), Schritt 2 PR #12 (`2026-12-18T03:47:31Z`), Schritt 3 PR #13 (`2026-12-18T04:16:41Z`), Schritt 4 PR #14 (`2026-12-18T05:17:23Z`), Schritt 5 PR #15 (`2026-12-18T06:07:45Z`, Merge `f5a48ed54f352647956ebc7e8694228c1de13ea5`). Die Änderungen bleiben ausschließlich R, ohne neue Paketabhängigkeiten, Imports, exportierte Funktionen oder öffentliche Parameter. Schritt 5 änderte keinen R-Code; er lieferte Abschlussmessung, Legacy-Vergleich und Doku.

###### Gemessene Gewinne je PR (gepaarte Messungen aus `benchmarks/issue-10/step-1..4/`)

Jede Stufe vergleicht gegen ihr eigenes `main` (kumulativ mit den vorherigen Schritten). Die Prozentwerte sind **nicht addierbar**; alle Rohdaten stehen in den jeweiligen `baseline.txt`/`after.txt`.

- **PR #11 (Schritt 1, `45ac75f` → `5e54679`):** `claims_data_ok()` 49 000 Zeilen −87,7 % Median / −87,7 % Minimum; `pools2matrix()` voll −34,6 % / −35,2 %; `prepare_data()` voll −19,9 % / −20,4 %. (`prepare_data()` minimal −2,2 % / −0,7 % im Rauschen.)
- **PR #12 (Schritt 2, `21e34bb` → `617f514`):** `sicr full n=5` −5,4 % / −8,0 %; `sicr minimal n=1` −54,7 % / −54,2 %; `sicr noann n=5` −17,6 % / −18,3 %; `sicr full n=1 detailed` −14,3 % / −15,3 %.
- **PR #13 (Schritt 3, `6810d19` → `302ef32`):** `sicr_series full n=5` −50,2 % / −50,3 %; `sicr_series minimal n=5` −24,2 % / −27,5 %; Nicht-Detail-Mehrspaltenfall −45,6 % / −45,0 %; Detailspalten-Pfade unverändert (im Rauschen), da `detailed_export = TRUE` bleibt.
- **PR #14 (Schritt 4, `e579544` → `21a071f`):** `prepare_data()` voll −37,2 % / −39,2 %; `prepare_data()` minimal −67,7 % / −69,4 %; `filter_large_claims()` voll −85,0 % / −84,8 %; `attach_future_annuities()` voll −81,1 % / −80,7 % (isoliert minimal jeweils rund −96 %).

###### Gesamtmessung aus Schritt 5 (`benchmarks/issue-10/final/`)

Reproduzierbare gepaarte Alternativmessung über 9 Runden mit drei Bezugsständen in getrennten R-Prozessen (Seeds 12345/42, Warmlauf, `gc()`, Batch, R 4.3.3, Shared Box). Legacy `sicr` 1.1.1 ist Upstream `c0ad2ad`; sein Baum ist identisch mit dem Repo-Import `8401485` / Merge PR #2 `0787099` (`diff -rq` = 0 Unterschiede). Ausgangsstand ist `45ac75f`.

| Szenario | Legacy 1.1.1 Median | `45ac75f` Median | Abschluss Median | ΔMed vs. Legacy | ΔMed vs. `45ac75f` | ΔMin vs. Legacy | ΔMin vs. `45ac75f` |
|---|---:|---:|---:|---:|---:|---:|---:|
| `sicr_full_n5` | 1.105000 s | 0.344000 s | 0.223000 s | −79,8 % | −35,2 % | −78,8 % | −14,2 % |
| `sicr_minimal_n1` | 0.238000 s | 0.054300 s | 0.026300 s | −88,9 % | −51,6 % | −88,8 % | −48,6 % |
| `sicr_noann_n5` | 0.893000 s | 0.229000 s | 0.177000 s | −80,2 % | −22,7 % | −78,6 % | −21,3 % |
| `sicr_full_n1_detailed` | 0.349000 s | 0.126000 s | 0.102500 s | −70,6 % | −18,7 % | −73,1 % | −20,2 % |
| `sicr_series_full_n5` | 1.761000 s | 0.732000 s | 0.400000 s | −77,3 % | −45,4 % | −80,4 % | −45,7 % |
| `sicr_series_minimal_n5` | 1.259000 s | 0.394000 s | 0.120000 s | −90,5 % | −69,5 % | −87,6 % | −66,3 % |
| `prepare_data_full` | 0.342000 s | 0.210000 s | 0.104000 s | −69,6 % | −50,5 % | −69,8 % | −52,0 % |
| `prepare_data_minimal` | 0.104800 s | 0.062400 s | 0.020400 s | −80,5 % | −67,3 % | −80,6 % | −67,9 % |

Alle 39 Szenarien (inkl. Annuitäten- und XL-Helfer), PR-übergreifende Übersicht und Rohdaten stehen in [`benchmarks/issue-10/final/README.md`](https://github.com/56eli/aktuar3/blob/main/archive/benchmarks/issue-10/final/README.md) sowie `legacy.txt`, `baseline.txt`, `after.txt`. Die deutsche Zusammenfassung steht oben in diesem Dokument, Abschnitt „Abschluss Issue #10“. Transparenz zu `xl_cashflow`: gegenüber Legacy gemessen langsamer (`future` Median +12,3 % / Minimum +11,8 %, `total` +3,3 % / +9,0 %), aber gegenüber `45ac75f` praktisch unverändert; die Abweichung besteht bereits am Ausgangsstand `45ac75f` und stammt nicht aus den Schritten 1–4.

###### Verlustfreiheit und Tests

- **Bitgleichheit (`benchmarks/issue-10/final/compare.R`, 82 Szenarien):** `compare-baseline.tsv` gegen `compare-final.tsv` **IDENTISCH** (0 Unterschiede). `compare-legacy.tsv` gegen `compare-final.tsv`: 82/82 identisch in Ergebnissen, Attributionen, Dimnames, Klassen, `.Random.seed`, Konsolenausgabe, Warnungs-/Fehlertexten und -Klassen; nur 2 `warning_call_hash`-Werte weichen ab, weil zwei interne Warnungen (`generate_annuity_probabilities()` Geburtsjahr-Warnung, `xl_cashflow()` ungültiges `output`) nach der Refaktorierung aus einem anderen internen Aufrufkontext stammen. Warnungstexte, Klassen, Anzahl, Ergebnisse und RNG sind identisch.
- **Testsuite:** Volle `tests/testthat`-Suite auf dem finalen PR-Head `6d7333c` mit `[ FAIL 0 | WARN 0 | SKIP 0 | PASS 602 ]` (20,4 s); unabhängige Orchestrator-Verifikation auf dem gemergten `main` `f5a48ed` (frische Installation) ebenfalls `602 PASS / 0 FAIL / 0 WARN / 0 SKIP` (22,1 s). Kein `R CMD check`/Paket-Check wegen fehlender suggested Pakete; kein Deploy, keine Live-Host-Änderung.
- **Can-fail:** Mutationen in Scratch-Kopien getötet (Schritt 1 M1–M3; Schritt 2 M1–M4; Schritt 3 M1/M2; Schritt 4 M1–M4; Schritt 5 M1–M3 mit `compare.R`-Exit 1 und 106/14/4 Unterschieden). Logs liegen außerhalb des Repos unter `/tmp/opencode/issue-loop/56eli-aktuar3-10-20261218T023354Z/`.

###### Verbleibende Hotspots (nur mögliche Folge-Issues, kein offener Punkt)

Die Profilierung `benchmarks/issue-10/final/profile-after.txt` und die Abschlussmessung nennen für einen späteren, separaten Anlauf: Datenvorbereitungshelfer `add_indexed_columns()` 0.030280 s, `reduce_data()` 0.025880 s, `add_missing_years()` 0.017500 s, `add_columns()` 0.016560 s; in `sicr full n=5` ferner `.xl_cashflow_internal()` (32,1 % Gesamtzeit im Profil), `inc2cum()` (13,1 %) und `sample_next_year()` (13,1 %); in `sicr minimal n=1` rund 22–24 % Profilzeit in `pools2matrix()`/Matrixallokation. Die bereits in Issue #10 geprüfte `.xl_cashflow_internal()`-Optimierung lag zwischen −2,1 % und +2,4 % und wurde nicht aufgenommen; `inc2cum()` hat keine bitgleiche Alternative. Ein solches neues Issue nur nach Owner-Wunsch; Issue #3 bleibt als laufendes Protokoll offen.

### Update 2026-12-18 08:08:16 UTC

##### [cl1] Review und Gesamtzusammenfassung (Issues #1 und #10, PRs #2–#15)

Unabhängige Nachprüfung durch cl1 auf frischem Klon von `main` `f5a48ed` (R 4.3.3, br1, 2026-12-18).

**Umfang:** 12 PRs, alle gemergt (17.–18.12.2026): Import der Basis `sicr` 1.1.1 (#2), Runde 1 (#4–#9), Runde 2 aus Issue #10 (#11–#15).

**Rahmen (Issue #1):** verlustfreie Refactorings, nur R, keine neuen Features, Exporte, Parameter oder Abhängigkeiten. Bei festem Seed sind Ergebnisse und Zufallszahlen bitgleich.

###### Was umgesetzt wurde

| Bereich | Maßnahmen |
|---|---|
| Datenvorbereitung | schnellere Validierung (`claims_data_ok`), `pools2matrix`, Basis-R-Schnellpfade für `filter_large_claims` und `attach_future_annuities` |
| Simulationskern | Hauptschleife von `sicr` umgebaut, schlankere Zwischenspeicher, IBNR- und Annuitäten-Helfer vektorisiert |
| Rückversicherung | XL-Cashflow mit vorberechnetem Historienzustand |
| `sicr_series` | Vorbereitung wird wiederverwendet, Detailausgabe nur bei Bedarf |

###### Ergebnis: Laufzeit gegenüber Legacy 1.1.1 (Median)

| Szenario | Legacy | Jetzt | Δ |
|---|---:|---:|---:|
| `sicr`, voll, n=5 | 1,105 s | 0,223 s | −80 % |
| `sicr`, minimal, n=1 | 0,238 s | 0,026 s | −89 % |
| `sicr_series`, voll, n=5 | 1,761 s | 0,400 s | −77 % |
| `sicr_series`, minimal, n=5 | 1,259 s | 0,120 s | −91 % |
| `prepare_data`, voll | 0,342 s | 0,104 s | −70 % |
| **`sicr`, voll, n=200** (Nachmessung cl1, Einzellauf) | 31,1 s | 9,1 s | **−71 % (≈3,4×)** |

Werte n=5/n=1 und `prepare_data` aus `benchmarks/issue-10/final/`. Die Zeile n=200 ist eine eigene Messung von cl1 (je ein Lauf, `system.time`, Shared Box), weil die Benchmarks nur kleine n abdecken.

Einzige Ausnahme: `xl_cashflow` allein ist 3–12 % langsamer als Legacy. Das war schon nach Runde 1 so und betrifft nur den direkten Aufruf. Im Gesamtlauf überwiegt der Gewinn.

###### Verlustfreiheit (von cl1 nachgemessen)
- **Bitgleich:** `compare.R` mit frisch installiertem Legacy (`8401485`) gegen `main`: 82/82 Szenarien stimmen überein (Ergebnisse, Attribute, Zufallszahlen, Warnungs- und Fehlertexte). Abweichend ist nur der interne Aufrufkontext von 2 Warnungen (`generate_annuity_probabilities_warning_low`, `xl_cashflow_warning_invalid_output`); Text und Klasse sind gleich. Die eigene `compare-final.tsv` ist identisch mit der im Repo.
- **Auch bei n=5, 50 und 200** ist das `sicr`-Ergebnis (voll, Seed 12345) md5-gleich zu Legacy.
- **Tests:** volle `tests/testthat`-Suite `PASS 602 | FAIL 0 | WARN 0 | SKIP 0` (25,5 s). Ein vollständiger `R CMD check` lief nicht, weil vorgeschlagene Pakete fehlen.

###### Ausblick
Profil bei n=200: `.xl_cashflow_internal()` 40 %, `sample_next_year()` 22 %, `inc2cum()` 16 % der Laufzeit. Innerhalb der Regeln (nur R, bitgleich) ist der verbleibende Spielraum klein; der R-Code dort ist bereits stark optimiert. **Größere weitere Gewinne wären mit einer kleinen C-Routine** (z. B. für `inc2cum` und die XL-Kette, im Paketordner `src/`, ohne neue Paketabhängigkeit) möglich. Das bräche jedoch die Regel „nur R“ und ist daher eine Entscheidung des Owners. **Daran wird derzeit nicht gearbeitet.**
