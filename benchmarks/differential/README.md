# Differentialgeschirr: aktuar3 (Referenz) gegen diesen Stand

Prüft, ob beliebige Datenbestände dieses Pakets in aktuar3 (Referenzcommit
`84450c2f55bf03737ba935036eaf15c75ff90bc4`) und im Kandidatenstand dieselben
Pipeline-Zwischenergebnisse und `sicr()`-Resultate liefern. Daten und Szenarien
entstehen ausschließlich aus Basis-R und den Beispieldatensätzen des Pakets.

## Bibliotheken bauen

Je Stand eine eigene Bibliothek bauen, z. B.:

```sh
R CMD INSTALL --library="$TMPDIR/lib-ref" <pfad-zum-referenzstand>
R CMD INSTALL --library="$TMPDIR/lib-cand" <pfad-zum-kandidatenstand>
```

## Lauf

```sh
Rscript benchmarks/differential/run.R --lib="$TMPDIR/lib-ref"  --out="$TMPDIR/ref.rds"
Rscript benchmarks/differential/run.R --lib="$TMPDIR/lib-cand" --out="$TMPDIR/cand.rds"
```

`run.R` startet je Version einen eigenen R-Prozess (`--lib` wird in `.libPaths()`
an die erste Stelle gesetzt). Optionen: `--only=a,b` (Portfolios auswählen),
`--n=10`, `--seeds=1,2`, `--inputs=<ref.rds>`. Im `--inputs`-Modus werden die
Pipeline-Objekte (`prepared`, `pools`, `large_claims_list`, `history`) aus der
Referenzdatei an `sicr()` des Kandidaten verfüttert, statt dessen eigene Pipeline
zu verwenden.

Gespeichert wird pro Portfolio/Seed: Status (`ok`/`invalid`/`error`) mit
Fehlermeldung, die Ausgaben der Pipeline-Schritte `prepared`, `pools`,
`large_claims_list`, `history`, das `sicr()`-Resultat (`summary = FALSE`,
`detailed_export = TRUE` bei kleinen Portfolios) und `.Random.seed` nach dem
Aufruf. Fehler einzelner Portfolios brechen den Lauf nicht ab; ungültige Eingaben
(fehlgeschlagene `*_ok`-Prüfungen) werden als `"invalid"` samt Begründung
festgehalten. Die Metadaten enthalten Laufzeit und Paketversion.

## Vergleich

```sh
Rscript benchmarks/differential/compare.R "$TMPDIR/ref.rds" "$TMPDIR/cand.rds" [--tol=1e-4]
```

`compare.R` vergleicht beide Dateien rekursiv nach Struktur (Namen, Längen,
Klassen, Attribute) und Werten: Doubles dürfen relativ um höchstens `--tol`
abweichen (`|a-b|/max(|a|,|b|)`, 0 wenn beide 0), NA/NaN/Inf-Positionen und
Vorzeichen von Inf müssen exakt passen, alle übrigen Werte und `.Random.seed`
müssen exakt gleich sein. Ausgegeben wird eine Zeile je Portfolio/Seed/Schritt
mit größter relativer Abweichung und Status sowie eine `SUMMARY`-Zeile
(Portfolios, Einträge, ungültige Einträge, größte Abweichung und Ort,
Mismatches, CSV-Pfad). Die CSV landet neben der Kandidatendatei als
`<cand>_compare.csv`. Exit 0 nur wenn alles innerhalb der Toleranz liegt und
die Strukturen überall passen; sonst Exit 1. Ungültige Eingaben gelten als
bestanden, wenn Referenz und Kandidat denselben Status und dieselbe
Fehlermeldung liefern (`invalid_AGREE`); ein Fehler (`error`) gilt immer als
Abweichung, auch wenn beide Stände gleich abstürzen, weil er Abdeckung
verdeckt. Beide Skripte lagern die Einträge einzeln in `tempdir()` aus, damit
nie zwei entpackte Ergebnisdateien zugleich im Speicher liegen.

## Gesamter Ablauf (`workflow.R`)

`run.R` endet bei `sicr()`. `workflow.R` rechnet auch das Übrige und schreibt dasselbe Dateiformat:

```sh
Rscript benchmarks/differential/workflow.R --lib="$TMPDIR/lib-ref"  --out="$TMPDIR/wf-ref.rds"
Rscript benchmarks/differential/workflow.R --lib="$TMPDIR/lib-cand" --out="$TMPDIR/wf-cand.rds"
Rscript benchmarks/differential/compare.R "$TMPDIR/wf-ref.rds" "$TMPDIR/wf-cand.rds"
```

- **Vignette:** alle ausgeführten Blöcke aus `vignettes/sicr.Rmd` der Reihe nach, also auch Aggregation, Spezial-
  und Kleinschäden, Diagramme (verglichen über die Daten je Ebene) und der Excel-Export (verglichen über die
  Zellen). Ausgelassen sind reine Darstellungsblöcke (`DT`, `gridExtra`, Bilder). Die Excel-Kette läuft Schritt
  für Schritt, weil 1.1.1 in der langen `%>%`-Kette an die Stapelgrenze stößt.
- **Eingabevarianten:** andere Spaltentypen und Tabellenarten, Verträge (z. B. `Priority = Inf`), Tail, Schwellen,
  `sicr_series()`, Aggregation, Spezial- und Kleinschäden, je mit Seed 3.

Enthalten sind nur Eingaben, die beide Stände annehmen. Gewollte Unterschiede stehen in
[`NEWS.md`](../../NEWS.md). `--only=vignette` oder `--only=varianten` rechnet nur einen Teil.

## Automatische Prüfung

`.github/workflows/pruefung.yml` läuft bei jedem Pull Request und auf `main`, außer wenn sich nur `docs/` oder
`doku/` ändert: `R CMD check` mit Testsuite und Vignette unter Linux und Windows sowie `run.R` und `workflow.R`
gegen 1.1.1. Die Berichte liegen als Artefakt `vergleich` am Lauf.

## Portfolios (`portfolios.R`)

- `claims_full`: vollständiger Beispielbestand mit Standardparametern.
- `claim_one`: nur Schaden `Claim#607`, keine aktiven Renten, `detailed_export`.
- `claims_handful`: zehn ausgewählte Schäden, `detailed_export`.
- `claims_subset_50`: zufällige Hälfte der Schäden je Seed.
- `claims_resampled`: 5500 zufällig gezogene Schäden, ohne Renten/Alter/Sterblichkeit.
- `amount_scale_0.5`: alle Schadenzahlungen und -reserven mal 0,5.
- `amount_scale_3`: alle Schadenzahlungen und -reserven mal 3.
- `threshold_200000`: Schwelle für Großschäden 200 000.
- `threshold_1000000`: Schwelle für Großschäden 1 000 000.
- `reserve_classes_2`: zwei Reservenklassen `c(1, 400001)`.
- `reserve_classes_8`: acht Reservenklassen.
- `last_year_2018`: Beobachtungsfenster 1989–2018.
- `first_year_1995`: Beobachtungsfenster 1995–2023.
- `pools_years_short`: `years_for_pools = 2018:2023`.
- `ibnr_years_short`: `years_for_ibnr_pools = 2018:2023`.
- `tail_10_30`: Tail von 10 bis 30.
- `tail_20_60`: Tail von 20 bis 60.
- `no_active_annuities`: `active_annuities = NULL`.
- `no_future_annuities`: `pool_of_annuities = NULL`.
- `no_annuities`: beide Rententabellen sowie `age_shift` und `mortality` NULL.
- `future_annuities_only`: nur kuenftige Renten (Pool), ohne aktive Renten, `age_shift` und `mortality`.
- `no_mortality`: `mortality = NULL`.
- `ibnr_no_exposure`: `exposure = NULL`.
- `ibnr_no_years`: `years_for_ibnr_pools = NULL`.
- `ibnr_exposure_scaled`: Exposure mal 1,7.
- `reinsurance_none`: `reinsurance = NULL`.
- `reinsurance_other_priority_limit`: Priority 300 000, Limit 800 000.
- `reinsurance_quota_0`: Quota_share 0.
- `reinsurance_quota_1`: Quota_share 1.
- `reinsurance_apk_margin`: einheitlich Priority 500 000, Limit 1,5 Mio., Basis 1988, APK, Margin 0,15, Quote 0,2.
- `reinsurance_sic_margin`: derselbe Vertrag mit SIC, Margin 0,25.
- `reinsurance_fic_margin`: derselbe Vertrag mit FIC, Margin 0,2.
- `reinsurance_limit_unreached`: Priority 0, Limit 1e12, Quote 0,5.
- `reinsurance_priority_above_all`: Priority 1e12, Limit 1e9, Quote 0.
- `all_claims_paid`: alle Reserven (`Cl_reserve`, `An_reserve`) auf 0.
- `combo_minimal_full`: minimale Beispieldatensätze, `detailed_export`.
- `combo_tail_no_annuities`: Tail 10–30 ohne Renten, Alter und Sterblichkeit.
- `combo_threshold_classes_reinsurance`: Schwelle 200 000, acht Klassen, Exposure mal 1,7, kurze IBNR-Jahre, Priority 300 000/Limit 800 000.
- `invalid_claims_calendar_year`: `Calendar_year` über `last_orig_year`; wird von `claims_data_ok` abgelehnt (`invalid`).
- `invalid_reinsurance_margin_type`: `Margin_type = "XYZ"`; wird von `reinsurance_ok` abgelehnt (`invalid`).

## Messergebnis

Gemessen am 2026-12-21 (UTC) auf br1 (aarch64), R 4.3.3, Standardwerte `n = 10`, `seeds = 1,2`.
Referenz aus `84014856a61ba36bab255d11fbbf1dcc43a441ee`, Kandidat aus diesem
Arbeitsstand (damals meldeten beide Paketversion 1.1.1; aktuar3 meldet seit #60 1.1.1.3001).

- `run.R` Referenz: 40 Portfolios, 80 Einträge, davon 4 absichtlich ungültige
  Einträge (2 Portfolios × 2 Seeds), Laufzeit 136,5 s.
- `run.R` Kandidat: 40 Portfolios, 80 Einträge, 4 ungültige, Laufzeit 30,0 s.
- `run.R --inputs=ref.rds` Kandidat: 23,4 s reine Laufzeit (Split/Laden der
  Referenzdatei zusätzlich).
- `compare.R` Kandidat gegen Referenz (eigene Pipeline): Exit 0, 80 Einträge
  verglichen, 0 Mismatches, Pipeline-Schritte `prepared`, `pools`,
  `large_claims_list`, `history` und `.Random.seed` exakt (max. Abweichung 0),
  größte Abweichung bei `result`: `1,06e-10` bei
  `combo_threshold_classes_reinsurance/seed_2/result` (Toleranz 1e-4).
- `compare.R` Kandidat auf Referenz-Pipeline (`--inputs`): Exit 0, gleiche
  Abweichung `1,06e-10` an derselben Stelle, 0 Mismatches.
- Ungültige Portfolios: Status und Fehlermeldung stimmen in beiden Läufen überein
  (`invalid_AGREE`); beide `*_ok`-Begründungen stehen im Vergleichsbericht.

`workflow.R`, Kandidat `main` `3dccfc4` (1.1.1.3001), beide Läufe gleichzeitig auf zwei Kernen:

- 129 Einträge, 0 Fehler, 0 Mismatches, größte Abweichung `1,7e-10` bei `Variante: ohne Exposure`.
- Laufzeit Referenz 395 s, Kandidat 156 s.

`workflow.R`, `main` `a1205aa` (1.1.1.3002): dieselben 129 Einträge, 0 Mismatches, größte Abweichung `1,7e-10`.

Rohausgaben von `run.R`: `results/compare-cand-vs-ref.txt` und
`results/compare-cand-on-ref-vs-ref.txt`. Die Ausgaben von `workflow.R` liegen im Artefakt `vergleich` des CI-Laufs.

## Can-fail-Prüfung

In Kopien des Kandidatenquelltexts unter `$TMPDIR` wurden zwei Mutanten gebaut
und gegen die Referenz verglichen (volle 40 Portfolios, `n = 10`, Seeds 1,2):

- Quote-Share in `R/reinsurance.R` um Faktor 1,01 verändert: `compare.R` endet
  mit Exit 1, 64 Mismatches; die `reinsurance_*`-Portfolios mit Quote/XL werden
  namentlich mit Abweichungen bis `max_rel = 1,31` genannt.
- `sample_known_claims`-Zahlung in `R/sicr.R` mal 1,01: Exit 1, 74 Mismatches
  in 37 der 38 gültigen Portfolios (nur `claim_one` ohne zahlungswirksamen
  bekannten Schaden bleibt unverändert), größte Abweichung `1,95`.
- `workflow.R`: Quote in `R/small_claims.R` (`compute_small_claims()`) mal 1,01, ein Schritt, den `run.R` nicht
  aufruft: Exit 1, 7 Mismatches, genau die Kleinschaden-Einträge mit Rückversicherung und der Excel-Export der
  Vignette, größte Abweichung `0,112`.
