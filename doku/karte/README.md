# Funktionskarte (GitHub Pages)

`docs/index.html` ist die Pages-Seite: was aus den Funktionen von sicr 1.1.1 wurde. Sie wird erzeugt mit

```sh
python3 doku/karte/gen.py docs/index.html
```

Eingaben in diesem Ordner:

- `fns.tsv`: alle Funktionen beider Stände (sicr 1.1.1 `8401485`, aktuar3 heute), aus `extract.R`
  (Zeilen, Komplexität grob, Fingerabdruck des Funktionskörpers, aufgerufene Namen, erste und letzte Quelltextzeile
  für die GitHub-Links; die Commits stehen in `gen.py` unter `SHA`). `extract.R` in einer
  UTF-8-Locale laufen lassen (z. B. `LC_ALL=C.utf8`), sonst ändern sich Fingerabdrücke.
- `touch.json`: je gemergtem PR die Funktionen, die er neu angelegt, geändert oder entfernt hat; gemessen durch
  `extract.R` an jedem Merge auf main und dem Vergleich mit dem Merge davor.
- `prtitles.json`: PR-Titel. `prnotes.json`: deutsche Kurznotizen je PR (Art, Grund, gemessener Gewinn mit Umfang und
  der Zeile im PR-Text, aus der er stammt). `fehler111`: behobene 1.1.1-Fehler mit Text und den Funktionen (`fn`), in denen
  sie behoben sind; daraus entstehen die orangen Linien und Zahlen;
  `ergebnis` markiert Fehler, die Ergebnisse änderten. `gen.py` bricht ab, wenn eine Funktion nicht auf der
  Karte steht oder der PR sie laut `touch.json` nicht berührt hat.
- `page.html`: Vorlage. Laufzeit der Versionskarten: Tabelle „Geschwindigkeit“ im README, in `gen.py` eingetragen.
  Abschnitt „Stimmen die Ergebnisse noch?“: fest eingetragen, Quelle `benchmarks/differential/README.md`; nach einem
  neuen Lauf dort anpassen.

Ab 1200 px Breite zeigt die Seite die gezeichnete Karte, darunter dieselben Funktionen als Karten „vorher → nachher“.
`#funktionsname` in der Adresse öffnet die neueste Fassung der Funktion.
