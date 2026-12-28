"""Texte der Lernseite. Die Reihenfolge bestimmt GRUPPEN: zuerst, was mit wenig Aufwand viel bringt.

stellen:    (Datei, von, bis[, Einleitung]), Zeilen in sicr 1.1.1
heute:      Einleitung dazu, leer wenn der Code für sich spricht
heute_code: (Datei, von, bis), Zeilen in aktuar3 beim Commit HEUTE in gen.py
schritt:    Stelle im Ablauf der Vignette
umbau:      Patch liegt in umbau/ statt aenderungen/, basis: baut auf diesem Patch auf
Die Prüfung zum Nachrechnen steht in pruefen/<id>.R und ist so auf 1.1.1 gelaufen.
"""

SCHRITTE = {
    "eingabe": "Eingabedaten prüfen", "pools": "Pools bilden", "special": "Special Claims",
    "vorbereiten": "Großschäden vorbereiten", "simulieren": "Großschäden simulieren", "verdichten": "Großschäden je Anfalljahr",
    "klein": "Kleinschäden", "excel": "Excel-Ausgabe", "plots": "Plots und Backtesting",
}

# (Kennung, Überschrift, Einleitung, Nutzen im Überblick, Aufwand im Überblick, Bausteine der Reihe nach)
GRUPPEN = [
    ('sofort',
     'Zuerst: viel Nutzen für wenig Aufwand',
     'Jede Änderung lässt sich einzeln einbauen.',
     'Die Laufzeit mit Fortschrittsanzeige sinkt um 57 %, vier Rechenfehler bei unsortierten oder vertippten Eingaben sind behoben und der Excel-Export der Vignette läuft durch.',
     '7 Änderungen, knapp 40 Zeilen',
     ['pause', 'quote', 'exposure', 'history', 'rollout', 'excel', 'xl']),
    ('umbau',
     'Danach: der große Umbau',
     '',
     'Die Laufzeit sinkt um 97 %. Zusätzlich kann <code>sicr()</code> mehrere Kerne nutzen und den Best Estimate brutto ohne Zufallsfehler ausrechnen.',
     '8 und 9 sind klein, für 10 und 11 wird <code>sicr()</code> weitgehend neu geschrieben',
     ['aufteilen', 'cores', 'schleife', 'exact']),
    ('absichern',
     'Bei Gelegenheit: kleine Absicherungen',
     'Diese Fehler treten nur bei ungewöhnlichen Eingaben auf. Der Umbau behebt sie nicht von selbst.',
     'Zum Beispiel bricht <code>n = 2.5</code> mit einer Meldung ab, statt ein um 20 % zu kleines Ergebnis zu liefern.',
     '6 Änderungen, 17 Zeilen',
     ['n', 'mortality', 'kleinnull', 'tail', 'backtesting', 'output']),
    ('tempo',
     'Nur ohne den Umbau: kleine Beschleunigungen',
     'Der große Umbau ersetzt die meisten dieser Stellen.',
     '100 Realisierungen dauern mit allen vier zusammen 9,2 statt 11,1 s (−17 %).',
     '4 Änderungen, 23 Zeilen',
     ['renten', 'cum2inc', 'ibnrxl', 'ibnrzahlung']),
]

# Balken im Überblick: 100 Realisierungen mit Fortschrittsanzeige in Sekunden
BALKEN = [("sicr 1.1.1", 22.4), ("nach dem ersten Paket", 9.7), ("nach dem großen Umbau (aktuar3 heute)", 0.6)]

# Je Änderung: Nutzen (1 bis 4), was man davon hat, Aufwand (1 bis 4), Fazit unter „Lohnt sich das?“, falls etwas zu beachten ist
STUFEN_NUTZEN = ["gering", "mittel", "hoch", "sehr hoch"]
STUFEN_AUFWAND = ["sehr klein", "klein", "mittel", "groß"]
WERT = {
    'pause': (4, '100 Realisierungen dauern mit Anzeige 11,5 statt 21,6 s (−47 %).', 1, ''),
    'quote': (4, 'Bei umgedrehter Tabelle war der künftige Quotenanteil im Beispiel 59 % zu hoch.', 1, ''),
    'exposure': (3, 'Sind 2022 und 2023 vertauscht, rechnet sicr 1.1.1 für 2022 mit 11 statt 7 IBNR-Schäden.', 1, ''),
    'history': (3, 'Ist die Historie anders sortiert, fällt der XL-Anteil im Beispiel 24 % zu niedrig aus.', 1, ''),
    'rollout': (3, 'Aus einer Reserve von 1.000.000 werden sonst künftige Zahlungen von 0.', 1, ''),
    'excel': (3, 'Die 32 Blätter der Vignette sind in rund 8 s geschrieben, statt ab dem vierten hängen zu bleiben.', 1, ''),
    'xl': (2, '100 Realisierungen dauern 9,6 statt 11,1 s (−14 %).', 2, 'Nur, wenn der große Umbau noch warten soll. Dort ist diese Auswahl schon enthalten.'),
    'aufteilen': (1, 'Auf den zwei Teilen bauen 9 bis 11 auf, Ergebnis und Laufzeit bleiben gleich.', 2, 'Sehr empfehlenswert. Allein bringt dieser Schritt noch nichts, aber die drei nächsten bauen darauf auf. Zusammen machen sie <code>sicr()</code> 24-mal so schnell.'),
    'schleife': (4, '100 Realisierungen dauern 0,5 statt 11,8 s (−96 %).', 4, 'Der größte Gewinn, aber ohne fertigen Patch. Die Anleitung geht durch den Kern der neuen Simulation in aktuar3. Kleinere Hilfsfunktionen stehen in denselben Dateien.'),
    'cores': (4, '1.000 Realisierungen dauern mit 4 Kernen 32 statt 145 s (−78 %).', 2, 'Ja, ab etwa 100 Realisierungen (8 statt 12 s). Fortschritt und Zusammenfassung mit Standardfehler gibt es in dieser kurzen Fassung nur auf einem Kern.'),
    'exact': (3, 'Der Best Estimate brutto hat keinen Zufallsfehler mehr, und netto sind 600 Realisierungen in 3,6 s fast so genau wie sonst 10.000 in 60 s.', 3, 'Ja, wenn es um den Best Estimate geht. Verteilungen und Quantile brauchen weiterhin die Simulation.'),
    'n': (2, 'Bei <code>n = 2.5</code> oder <code>n = 0</code> kommt eine Meldung statt eines falschen Ergebnisses oder <code>NaN</code>.', 1, ''),
    'mortality': (2, 'Eine negative Sterbewahrscheinlichkeit gilt nicht mehr als gültig.', 1, ''),
    'kleinnull': (1, 'Ohne Rückversicherung kommt eine Matrix mit 35 Zeilen und 285 Spalten zurück statt <code>NULL</code>.', 1, ''),
    'tail': (1, '<code>generate_pools()</code> bricht mit einer Meldung ab, statt den Tail erst in Jahr 4 beginnen zu lassen.', 1, ''),
    'backtesting': (1, 'Ohne neues Kalenderjahr kommt eine Meldung statt eines Diagramms mit den Jahren 2024 und 2023.', 1, ''),
    'output': (1, 'Bei ungültigem <code>output</code> kommen wie angekündigt nur die 250 künftigen Jahre zurück statt aller 285.', 1, ''),
    'renten': (1, 'Die Suche nach neuen Renten dauert je 100 Realisierungen 0,2 statt 1,3 s.', 1, ''),
    'cum2inc': (1, 'Die Zahlungen von 788 Schäden sind in 2 statt 4 ms umgerechnet.', 1, ''),
    'ibnrxl': (1, 'Die Berechnung läuft bei 100 Realisierungen 2-mal statt 101-mal und spart 0,2 s.', 2, ''),
    'ibnrzahlung': (1, 'Die Zahlungen von 43 IBNR-Schäden sind in 0,2 statt 0,8 ms zusammengesetzt, mit 7 Zeilen weniger Code.', 2, ''),
}

VORHER_NACHHER = "<p>Das Skript vor und nach der Änderung im selben Ordner ausführen. Beim zweiten Mal muss <code>TRUE</code> erscheinen.</p>"

BAUSTEINE = [
    dict(
        id='aufteilen', schritt='simulieren', umbau=True,
        titel='Zuerst sicr() in zwei Teile zerlegen',
        ort='<code>sicr()</code>',
        kurz='Die Vorbereitung der Daten und die Simulation werden zwei getrennte Funktionen.',
        werte=[
            ('Ergebnisse', 'bleiben gleich', 'bis zur letzten Nachkommastelle'),
        ],
        stellen=[('R/sicr.R', 128, 134), ('R/sicr.R', 349, 367), ('R/sicr.R', 374, 381), ('R/sicr.R', 416, 422)],
        warum="""<p><code>.sicr_prepare()</code> berechnet alles, was nicht vom Zufall abhängt: Übergangsfaktoren, Indizes, Pools und die erwarteten IBNR-Schäden.
<code>.sicr_simulate()</code> zieht damit die Realisierungen.</p>
<p>Mehrere Kerne, die schnellere Schleife und die exakte Rechnung verwenden danach dieselben vorbereiteten Daten.</p>""",
        pruefen_text=VORHER_NACHHER,
        heute='',
        heute_code=[('R/sicr.R', 148, 176)],
    ),
    dict(
        id='schleife', schritt='simulieren', patch=False,
        titel='Die Schleife nur das rechnen lassen, was sich ändert',
        ort='<code>sicr()</code>, Schleife über die Realisierungen',
        kurz='sicr 1.1.1 füllt in jeder Realisierung ein Array mit 2,4 Millionen Feldern, von denen die meisten 0 sind. aktuar3 berechnet nur die übrigen.',
        werte=[
            ('Ergebnisse', 'gleich bis auf Rundung', 'größte relative Abweichung 1,7e-10'),
            ('Setzt voraus', '<a href="aufteilen.html">Änderung 8</a>', ''),
        ],
        warum="""<ul><li><b>Nur offene Schäden verfolgen.</b> Abgeschlossene Schäden (Reserveklasse 0) werden nur weitergeführt, wenn sie wieder aufleben.</li>
<li><b>Alle Zufallszahlen auf einmal ziehen.</b> Zahlen und Reihenfolge bleiben dieselben.</li>
<li><b>Pools hintereinander ablegen.</b> <code>.pool_table()</code> macht aus den verschachtelten Listen einfache Vektoren.</li>
<li><b>Nur Zahlungen speichern, die nicht 0 sind.</b> Das große Array entfällt.</li>
<li><b>Alle neuen Renten einer Realisierung in einem Aufruf abwickeln.</b></li>
<li><b>Den XL nur dort rechnen, wo er greifen kann</b>, wie bei <a href="xl.html">Änderung 7</a>.</li></ul>
<p>Der Code ist dadurch schwerer zu lesen, weil er mit Feldnummern statt mit ganzen Matrizen arbeitet.</p>
<p>Zum Vergleichen eignet sich <code>all.equal()</code> statt <code>identical()</code>, weil sich die Reihenfolge der Additionen ändert.</p>""",
    ),
    dict(
        id='mortality', schritt='eingabe',
        titel='Ein Tippfehler legt die Prüfung der Sterbetafel lahm',
        ort='<code>mortality_ok()</code>',
        kurz='Die Funktion meldet nie eine Sterbewahrscheinlichkeit außerhalb von 0 bis 1, weil der Spaltenname vertippt ist.',
        werte=[
            ('Ergebnisse', 'bleiben gleich', 'bei gültiger Sterbetafel'),
        ],
        stellen=[
            ('R/data_checks.R', 684, 688),
        ],
        warum="""<p>Im Code steht <code>Probabilty</code> statt <code>Probability</code>. Eine Spalte, die es nicht gibt, ist in R <code>NULL</code>, und
<code>any(NULL &lt; 0)</code> ergibt <code>FALSE</code>.</p>""",
        pruefen_text='<p>Die Sterbetafel enthält eine negative Wahrscheinlichkeit. sicr 1.1.1 liefert <code>TRUE</code>, nach der Änderung kommt <code>FALSE</code> mit einem Hinweis.</p>',
        heute='',
        heute_code=[('R/data_checks.R', 587, 591)],
    ),
    dict(
        id='tail', schritt='pools',
        titel='Ein Tail ab Jahr 2 führt zu falschen Pools',
        ort='<code>generate_pools()</code>',
        kurz='Bei <code>start_of_tail = 2</code> entstehen vor dem Tail zwei Pools, obwohl es dort keinen geben dürfte.',
        werte=[
            ('Ergebnisse', 'bleiben gleich', 'ab <code>start_of_tail = 3</code>'),
        ],
        stellen=[
            ('R/generate_pools.R', 67, 73),
        ],
        warum="""<p>Die Schleife läuft über <code>2:(start_of_tail - 1)</code>, hier also über <code>2:1</code>. R zählt dann rückwärts, statt die Schleife auszulassen.
<code>pools2matrix()</code> schließt aus der Zahl der Pools, dass der Tail erst in Jahr 4 beginnt.</p>""",
        pruefen_text='<p>Richtig wären 2, 1 und 0 Pools vor dem Tail. sicr 1.1.1 kommt auf 2, 1 und 2, nach der Änderung endet der letzte Aufruf mit einer Meldung.</p>',
        heute='<p>aktuar3 prüft auch das Ende des Tails und ob beide Werte ganze Zahlen sind.</p>',
        heute_code=[('R/basic.R', 348, 357)],
    ),
    dict(
        id='rollout', schritt='special',
        titel='Bei einem vertippten Rollout_type verschwindet die Reserve',
        ort='<code>roll_out_single_claim()</code>',
        kurz='Bei einem unbekannten <code>Rollout_type</code> kündigt die Warnung eine lineare Abwicklung an, die künftigen Zahlungen sind aber alle 0. Dafür reicht schon <code>"Linear"</code> mit großem L.',
        werte=[
            ('Ergebnisse', 'werden berichtigt', 'nur bei unbekanntem <code>Rollout_type</code>'),
        ],
        stellen=[
            ('R/special_claims.R', 28, 34),
        ],
        warum='<p>Der Ersatzwert landet in <code>art</code>, abgefragt wird danach aber <code>type</code>. Kein Fall passt, und der vorbereitete Vektor mit 250 Nullen kommt unverändert zurück.</p>',
        pruefen_text='<p>Beide Summen müssten 1.000.000 ergeben. In sicr 1.1.1 ist die zweite 0.</p>',
        heute='',
        heute_code=[('R/special_claims.R', 28, 33)],
    ),
    dict(
        id='n', schritt='vorbereiten',
        titel='n muss eine ganze Zahl sein',
        ort='<code>sicr()</code>, am Anfang',
        kurz='Mit <code>n = 2.5</code> simuliert <code>sicr()</code> zweimal, teilt aber durch 2,5. Das Ergebnis ist 20 % zu klein.',
        werte=[
            ('Ergebnisse', 'bleiben gleich', 'bei gültigem <code>n</code>'),
        ],
        stellen=[
            ('R/sicr.R', 127, 133),
        ],
        warum="""<p><code>seq(2.5)</code> ergibt nur zwei Durchläufe. Bei <code>n = 0</code> zählt <code>seq(0)</code> rückwärts von 1 bis 0, und die Division durch 0
liefert <code>NaN</code>. Das kann passieren, wenn <code>n</code> berechnet wird.</p>""",
        pruefen_text='<p>In sicr 1.1.1 liefert der zweite Aufruf 95.086.007 statt 118.857.509 und der dritte <code>NaN</code>. Nach der Änderung bricht der zweite mit einer Meldung ab.</p>',
        heute='<p>Die Hilfsfunktion prüft auch das <code>n</code> von <code>sicr_series()</code>.</p>',
        heute_code=[('R/sicr.R', 178, 184)],
    ),
    dict(
        id='exposure', schritt='vorbereiten',
        titel='Die Reihenfolge im Exposure darf keine Rolle spielen',
        ort='<code>prepare_ibnr()</code>',
        kurz='Ist <code>exposure</code> nicht nach Anfalljahr sortiert, landen IBNR-Schäden ohne Meldung im falschen Jahr.',
        werte=[
            ('Ergebnisse', 'werden berichtigt', 'nur bei unsortiertem <code>exposure</code>'),
        ],
        stellen=[
            ('R/ibnr.R', 367, 375),
        ],
        warum="""<p><code>get_expected_ibnr_numbers()</code> setzt die Vergangenheit auf 0 und erkennt sie an der Zeilennummer statt am Anfalljahr.</p>
<table><tr><th>IBNR-Schäden</th><th>sortiert</th><th>2022 und 2023 vertauscht, sicr 1.1.1</th><th>vertauscht, mit Änderung</th></tr>
<tr><td>Anfalljahr 2022</td><td>7</td><td>11</td><td>7</td></tr>
<tr><td>Anfalljahr 2023</td><td>12</td><td>7</td><td>12</td></tr>
<tr><td>alle Anfalljahre</td><td>43</td><td>42</td><td>43</td></tr>
<tr><td>Zahlungen, n = 100</td><td>18.537.106</td><td>18.314.069</td><td>18.537.106</td></tr></table>
<p>Ist die Tabelle ganz umgedreht, bricht <code>sicr()</code> mit „invalid 'times' argument“ ab.</p>""",
        pruefen_text='<p>Beide Tabellen müssten gleich sein.</p>',
        heute='<p>aktuar3 nennt zusätzlich fehlende Anfalljahre in der Meldung.</p>',
        heute_code=[('R/ibnr.R', 412, 419)],
    ),
    dict(
        id='history', schritt='vorbereiten',
        titel='Jeder Schaden soll seine eigene Historie bekommen',
        ort='<code>sicr()</code>, am Anfang',
        kurz='<code>history</code> und <code>large_claims_list</code> werden Zeile für Zeile zugeordnet. Sind sie unterschiedlich sortiert, bekommt ein Schaden die Zahlungen eines anderen.',
        werte=[
            ('Ergebnisse', 'werden berichtigt', 'nur bei abweichender Reihenfolge'),
        ],
        stellen=[
            ('R/sicr.R', 139, 142),
        ],
        warum="""<p>Das passiert, sobald man eines der beiden Objekte sortiert oder filtert. Die Änderung ordnet über die Schadennummern in den Zeilennamen von
<code>history</code> zu. Fehlt eine Schadennummer, bleibt es bei der alten Zuordnung.</p>
<p>Im Prüfskript fällt der XL-Anteil von 7.492.459 auf 5.710.502, nur weil nach Schadennummer sortiert wurde.</p>""",
        pruefen_text='<p>Beide Zahlen müssten 7.492.459 sein. In sicr 1.1.1 ist die zweite 5.710.502. Gerechnet wird mit 5 Realisierungen und ohne Renten.</p>',
        heute='<p>aktuar3 bricht ab, wenn ein Schaden fehlt oder doppelt vorkommt.</p>',
        heute_code=[('R/reinsurance.R', 283, 305)],
    ),
    dict(
        id='pause', schritt='simulieren',
        titel='Die Fortschrittsanzeige kommt ohne Pause aus',
        ort='<code>sicr()</code>, in der Schleife über die Realisierungen',
        kurz='Bei eingeschalteter Anzeige wartet <code>sicr()</code> nach jeder Realisierung eine Zehntelsekunde.',
        werte=[
            ('Ergebnisse', 'bleiben gleich', 'bis zur letzten Nachkommastelle'),
        ],
        stellen=[
            ('R/sicr.R', 426, 438),
        ],
        warum='<p>Die Anzeige braucht <code>Sys.sleep(0.1)</code> nicht, weil <code>flush.console()</code> sie bereits aktualisiert. Bei 10.000 Realisierungen kostet die Pause knapp 17 Minuten.</p>',
        pruefen_text='<p>Das Skript misst 50 Realisierungen mit und ohne Anzeige. In sicr 1.1.1 liegen rund 5 Sekunden dazwischen.</p>',
        heute='<p>aktuar3 aktualisiert die Anzeige höchstens einmal pro Sekunde. Das lohnt sich erst nach dem großen Umbau.</p>',
        heute_code=[('R/basic.R', 490, 494)],
    ),
    dict(
        id='renten', schritt='simulieren',
        titel='Nach dem Tail entstehen keine neuen Renten mehr',
        ort='<code>sicr()</code>, in der Schleife über die Realisierungen',
        kurz='sicr 1.1.1 sucht in allen 250 künftigen Jahren nach neuen Renten, obwohl nach <code>end_of_tail</code> keine mehr entstehen.',
        werte=[
            ('Ergebnisse', 'bleiben gleich', 'bis zur letzten Nachkommastelle'),
        ],
        stellen=[
            ('R/sicr.R', 463, 470),
        ],
        warum='<p>Im Beispiel endet der Tail nach 50 Jahren. Die Suche geht dann nur noch durch ein Fünftel der 985.000 Felder. Das Objekt <code>array</code> wird nirgends verwendet und kann entfallen.</p>',
        pruefen_text=VORHER_NACHHER,
        heute='<p>aktuar3 merkt sich neue Renten schon beim Ziehen.</p>',
        heute_code=[('R/sicr.R', 684, 700)],
    ),
    dict(
        id='xl', schritt='simulieren',
        titel='Den XL nur rechnen, wo er greifen kann',
        ort='<code>sicr()</code>, in der Schleife über die Realisierungen',
        kurz='Im Beispiel erreichen nur 98 von 788 Großschäden jemals den XL. sicr 1.1.1 rechnet ihn trotzdem in jeder Realisierung für alle.',
        werte=[
            ('Ergebnisse', 'bleiben gleich', 'bis zur letzten Nachkommastelle'),
        ],
        stellen=[
            ('R/sicr.R', 409, 416, 'Vor der Schleife werden zwei Werte je Schaden berechnet, die sich während der Simulation nicht ändern:'),
            ('R/sicr.R', 504, 513, 'In der Schleife entscheiden sie, welche Schäden überhaupt an <code>xl_cashflow()</code> gehen:'),
        ],
        warum="""<p>Ein Schaden wird ausgelassen, wenn die Summe seiner positiven Zahlungen unter der niedrigsten möglichen Priorität bleibt. Rückflüsse und Quote
zählen dabei nicht mit, weil sie den Betrag nur verringern. So fehlt nie ein Schaden, der den XL erreicht.</p>
<p>Im Beispiel bleiben im Schnitt 223 Schäden übrig. Je höher die Priorität, desto größer ist die Ersparnis.</p>""",
        pruefen_text='<p>Die Tabelle zeigt, wie viele Schäden den XL erreichen.</p>' + VORHER_NACHHER,
        heute='<p>aktuar3 berücksichtigt auch die Quote und bereitet alles, was nur von der Historie abhängt, vor der Schleife vor.</p>',
        heute_code=[('R/reinsurance.R', 409, 421)],
    ),
    dict(
        id='cum2inc', schritt='simulieren',
        titel='cum2inc() muss die Matrix nicht drehen',
        ort='<code>cum2inc()</code>, aufgerufen von <code>xl_cashflow()</code>',
        kurz='Die Differenz benachbarter Spalten lässt sich direkt berechnen, ohne die Matrix zweimal zu transponieren.',
        werte=[
            ('Ergebnisse', 'bleiben gleich', 'bis zur letzten Nachkommastelle'),
        ],
        stellen=[
            ('R/basic.R', 450, 460),
        ],
        warum='<p><code>diff()</code> arbeitet nur entlang der Spalten und braucht deshalb zweimal <code>t()</code>. Die neue Zeile zieht die Matrix ohne letzte Spalte von der Matrix ohne erste Spalte ab.</p>',
        pruefen_text='<p>Das Skript vergleicht beide Fassungen und muss <code>TRUE</code> ausgeben.</p>',
        heute='',
        heute_code=[('R/basic.R', 442, 450)],
    ),
    dict(
        id='ibnrzahlung', schritt='simulieren',
        titel='Zahlungen für IBNR-Schäden direkt in eine Matrix schreiben',
        ort='<code>sample_ibnr()</code> in <code>sicr()</code>',
        kurz='Die Zahlungen der IBNR-Schäden kommen ohne den Umweg über <code>Vectorize()</code> direkt in eine Matrix.',
        werte=[
            ('Ergebnisse', 'bleiben gleich', 'bis zur letzten Nachkommastelle'),
        ],
        stellen=[
            ('R/sicr.R', 203, 218, 'Diese beiden Hilfsfunktionen werden nicht mehr gebraucht:'),
            ('R/sicr.R', 224, 229, 'Stattdessen kommen die Zahlungen direkt in eine Matrix:'),
        ],
        warum='<p><code>Vectorize()</code> ruft die Funktion trotzdem für jeden Schaden einzeln auf. Danach muss R die Teile zusammensetzen und transponieren.</p>',
        pruefen_text=VORHER_NACHHER,
        heute='<p>aktuar3 verschiebt nur Zahlungen, die nicht 0 sind.</p>',
        heute_code=[('R/sicr.R', 981, 998)],
    ),
    dict(
        id='ibnrxl', schritt='simulieren',
        titel='XL-Indizes der IBNR-Schäden nur einmal berechnen',
        ort='<code>sample_ibnr()</code> in <code>sicr()</code>',
        kurz='sicr 1.1.1 berechnet die XL-Indizes der IBNR-Schäden in jeder Realisierung neu, obwohl sie sich nie ändern.',
        werte=[
            ('Ergebnisse', 'bleiben gleich', 'bis zur letzten Nachkommastelle'),
        ],
        stellen=[
            ('R/sicr.R', 409, 416, 'Die Berechnung für die IBNR-Schäden wandert vor die Schleife:'),
            ('R/sicr.R', 247, 259, 'In <code>sample_ibnr()</code> wird das Ergebnis nur noch übergeben:'),
        ],
        warum='<p>Zahl und Anfalljahre der IBNR-Schäden stehen vor der Simulation fest. <code>xl_cashflow()</code> hat mit <code>xl_indices_per_claim</code> schon den passenden Parameter, der bei den bekannten Schäden auch genutzt wird.</p>',
        pruefen_text=VORHER_NACHHER,
        heute='<p>aktuar3 bereitet auch Priorität, Limit und Quote vor der Schleife vor.</p>',
        heute_code=[('R/sicr.R', 939, 947)],
    ),
    dict(
        id='output', schritt='simulieren',
        titel='xl_cashflow() tut nicht, was die Warnung ankündigt',
        ort='<code>xl_cashflow()</code>',
        kurz='Bei einem ungültigen <code>output</code> kündigt die Warnung nur die künftigen Jahre an, zurück kommen aber alle.',
        werte=[
            ('Ergebnisse', 'werden berichtigt', 'nur bei ungültigem <code>output</code>'),
        ],
        stellen=[
            ('R/reinsurance.R', 310, 325),
        ],
        warum='<p><code>output == "future"</code> vergleicht, statt zuzuweisen. <code>sicr()</code> selbst ruft die Funktion nie so auf.</p>',
        pruefen_text='<p>Beide Aufrufe müssten 250 Spalten liefern. In sicr 1.1.1 sind es beim zweiten 285.</p>',
        heute='',
        heute_code=[('R/reinsurance.R', 461, 464)],
    ),
    dict(
        id='quote', schritt='verdichten',
        titel='Die Quote muss zum Anfalljahr passen',
        ort='<code>aggregate_large_claims_results()</code>, <code>compute_special_claims()</code> und <code>compute_small_claims()</code>',
        kurz='Ist <code>reinsurance</code> nicht nach Anfalljahr sortiert, rechnet sicr 1.1.1 ohne Meldung mit der Quote eines anderen Jahres.',
        werte=[
            ('Ergebnisse', 'werden berichtigt', 'nur bei unsortiertem <code>reinsurance</code>'),
        ],
        stellen=[
            ('R/aggregate_large_claims_results.R', 189, 194, 'Bei den Großschäden:'),
            ('R/special_claims.R', 347, 350, 'Bei den Special Claims:'),
            ('R/small_claims.R', 610, 613, 'Bei den Kleinschäden:'),
        ],
        warum="""<p><code>%in%</code> liefert die Quoten in der Reihenfolge der Tabelle. <code>match()</code> sucht zu jedem Anfalljahr die passende Zeile, wie es
<code>sicr()</code> und <code>xl_cashflow()</code> schon tun. <code>reinsurance_ok()</code> prüft die Reihenfolge nicht.</p>
<p>Künftiger Quotenanteil der Großschäden bei umgedrehter Tabelle (100 Realisierungen):</p>
<table><tr><th>Anfalljahr</th><th>sortiert</th><th>umgedreht, sicr 1.1.1</th><th>umgedreht, mit Änderung</th></tr>
<tr><td>1989</td><td>229.319</td><td>91.728</td><td>229.319</td></tr>
<tr><td>2006</td><td>502.094</td><td>502.094</td><td>502.094</td></tr>
<tr><td>2023</td><td>2.145.432</td><td>5.363.580</td><td>2.145.432</td></tr>
<tr><td>alle Jahre</td><td>37.004.137</td><td>58.682.255</td><td>37.004.137</td></tr></table>
<p>2006 stimmt nur, weil es in der Mitte der Tabelle steht.</p>""",
        pruefen_text='<p>Beide Summen müssten 141.470.291 sein. In sicr 1.1.1 ist die zweite 148.814.212. Anders als in der Tabelle bei Schritt 2 zählt hier die Historie mit, bei 5 Realisierungen.</p>',
        heute='<p>Alle drei Stellen nutzen dieselbe Hilfsfunktion, die bei einem fehlenden Anfalljahr abbricht.</p>',
        heute_code=[('R/reinsurance.R', 271, 280)],
    ),
    dict(
        id='kleinnull', schritt='klein',
        titel='Kleinschäden ohne Rückversicherung: Nullen statt nichts',
        ort='<code>compute_small_claims()</code>',
        kurz='Ohne Rückversicherung ist <code>small_ceded_quota_payments</code> leer statt eine Matrix mit Nullen.',
        werte=[
            ('Ergebnisse', 'werden ergänzt', 'nur ohne <code>reinsurance</code>'),
        ],
        stellen=[
            ('R/small_claims.R', 607, 615),
        ],
        warum='<p>Abgefragt wird der Text <code>"reinsurance"</code> statt des Objekts. Ein Text ist nie <code>NULL</code>, deshalb überschreibt das leere Ergebnis die vorbereiteten Nullen.</p>',
        pruefen_text='<p>sicr 1.1.1 liefert <code>NULL</code>, nach der Änderung sind es 35 Zeilen und 285 Spalten.</p>',
        heute='',
        heute_code=[('R/small_claims.R', 620, 627)],
    ),
    dict(
        id='excel', schritt='excel',
        titel='Der Excel-Export bleibt bei vielen Blättern hängen',
        ort='<code>add_sicr_worksheet()</code> und <code>add_sicr_aggr_worksheet()</code>',
        kurz='Ab vier Blättern, die mit <code>%&gt;%</code> aneinanderhängen, wird der Export nicht mehr fertig.',
        werte=[
            ('Ergebnisse', 'bleiben gleich', ''),
        ],
        stellen=[
            ('R/Excel_Output.R', 34, 38, 'In <code>add_sicr_worksheet()</code>:'),
            ('R/Excel_Output.R', 257, 261, 'In <code>add_sicr_aggr_worksheet()</code>:'),
        ],
        warum="""<p>R berechnet ein Argument erst, wenn es gebraucht wird. Jedes Blatt stößt deshalb mitten in seiner eigenen Kette den Bau des vorigen an. Ab vier Blättern
ist das zu tief verschachtelt, und R beginnt auf jeder Ebene von vorn. <code>force(workbook)</code> stellt die Mappe gleich zu Beginn fertig.</p>
<p>Die 32 Blätter der Vignette brauchen damit rund 8 Sekunden. Getestet mit openxlsx2 1.32, andere Versionen können sich anders verhalten.</p>""",
        pruefen_text='<p>Das Skript misst Mappen mit einem bis vier Blättern. Mit sicr 1.1.1 muss man es nach der dritten abbrechen.</p>',
        heute='',
        heute_code=[('R/Excel_Output.R', 34, 37)],
    ),
    dict(
        id='backtesting', schritt='plots',
        titel='Backtesting braucht mindestens ein neues Jahr',
        ort='<code>backtesting_multiyears()</code>',
        kurz='Ohne neues Jahr nach <code>last_orig_year</code> gibt es nichts zu vergleichen, sicr 1.1.1 zeichnet trotzdem ein Diagramm.',
        werte=[
            ('Ergebnisse', 'bleiben gleich', 'sobald ein neues Jahr vorliegt'),
        ],
        stellen=[
            ('R/plots.R', 1982, 1990),
        ],
        warum='<p>Die Schleife läuft über <code>1:0</code>, also rückwärts. Im Code ist die fehlende Prüfung schon als Kommentar vorgemerkt.</p>',
        pruefen_text='<p>sicr 1.1.1 liefert eine Tabelle mit den Jahren 2024 und 2023, nach der Änderung kommt eine Meldung.</p>',
        heute='',
        heute_code=[('R/plots.R', 1511, 1514)],
    ),
    dict(
        id='exact', schritt='simulieren', patch=False,
        titel='Erwartungswerte ausrechnen statt simulieren',
        ort='<code>sicr(exact = TRUE)</code> in aktuar3',
        kurz='Schadenzahlungen, Renten, IBNR und Quote lassen sich ohne Zufallszahlen ausrechnen. Nur der XL wird weiter simuliert.',
        werte=[
            ('Ergebnisse', 'andere Zahlen', 'gleicher Erwartungswert, brutto ohne Zufallsfehler'),
            ('Setzt voraus', '<a href="aufteilen.html">Änderung 8</a> und <a href="schleife.html">10</a>', 'verwendet deren Pools als Vektoren'),
        ],
        warum="""<p>Statt eine Zeile aus dem Pool zu ziehen, nimmt man den Mittelwert der Zahlungen und führt für jeden Schaden die Wahrscheinlichkeit jeder Reserveklasse
von Jahr zu Jahr weiter. Rentenzahlungen zählen mit der Überlebenswahrscheinlichkeit, ein IBNR-Schaden mit dem Durchschnitt seines Pools.</p>
<p>Beim XL geht das nicht, weil er vom ganzen Verlauf eines Schadens abhängt.</p>
<p>Der ausgerechnete Wert eignet sich auch als unabhängige Probe für die Simulation.</p>""",
    ),
    dict(
        id='cores', schritt='simulieren', umbau=True, basis="aufteilen",
        titel='Mehrere Kerne gleichzeitig rechnen lassen',
        ort='<code>sicr()</code>',
        kurz='Die Realisierungen hängen nicht voneinander ab und können deshalb gleichzeitig laufen.',
        werte=[
            ('Ergebnisse', 'andere Zufallszahlen', 'ab zwei Kernen, bei gleichem Erwartungswert'),
            ('Setzt voraus', '<a href="aufteilen.html">Änderung 8</a>', ''),
        ],
        stellen=[('DESCRIPTION', 24, 28), ('R/sicr.R', 128, 137), ('R/sicr.R', 417, 421)],
        warum="""<p>Bei gleichem <code>seed</code> soll immer dasselbe herauskommen, egal mit wie vielen Kernen. Deshalb werden die Realisierungen in feste Blöcke geteilt, und jeder
Block zieht seine eigenen Zufallszahlen.</p>
<p>Das Starten der Prozesse kostet einige Sekunden. Bei kleinem <code>n</code> ist ein Kern deshalb schneller.</p>""",
        pruefen_text='<p>Zwei und vier Kerne liefern dasselbe Ergebnis. Die beiden Summen unterscheiden sich nur durch den Zufall.</p>',
        heute='<p>aktuar3 macht außerdem weiter, wenn ein Prozess ausfällt, nimmt bei wenig Speicher weniger Kerne und zeigt auch die Zusammenfassung an. Das ist die ganze Datei:</p>',
        heute_code=[('R/parallel.R', 1, 232)],
    ),
]
