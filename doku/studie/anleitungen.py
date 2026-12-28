"""Schritte der Anleitungsseiten.

AENDERN: je Änderung ein (Überschrift, Text) für jede Stelle in bausteine.py, in derselben Reihenfolge.
DEMO:    Einleitung zum kleinen Beispiel demo/<id>.R, dessen Ausgabe in ausgaben/<id>.demo.txt steht.
RUNDGANG: für die Teile ohne Patch der ganze Code von aktuar3 in Abschnitten: (Überschrift, Text, [(Datei, von, bis), ...]).
"""

AENDERN = {
    "pause": [("Die Pause löschen", "<p>Zeile 437 entfällt. <code>flush.console()</code> in der Zeile davor bleibt stehen.</p>")],
    "quote": [
        ("Großschäden: %in% durch match() ersetzen", "<p>In <code>match()</code> stehen links die gesuchten Jahre und rechts die Spalte der Tabelle. Heraus kommt zu jedem "
         "Anfalljahr die Nummer seiner Zeile.</p>"),
        ("Special Claims: dieselbe Zeile", "<p>Nur die schließende Klammer am Ende unterscheidet sich.</p>"),
        ("Kleinschäden: dieselbe Zeile", "")],
    "exposure": [("Das Exposure sortieren", "<p>Die neue Zeile steht in <code>prepare_ibnr()</code>, bevor <code>exposure</code> zum ersten Mal verwendet wird. Danach "
                  "gibt es genau eine Zeile je Anfalljahr, aufsteigend sortiert. Ein fehlendes Anfalljahr würde zu einer Zeile mit <code>NA</code>.</p>")],
    "history": [("Die Historie nach Schadennummer zuordnen", "<p>Die Bedingung prüft, ob jede Schadennummer in <code>history</code> vorkommt. Nur dann wird umsortiert. "
                 "<code>drop = FALSE</code> sorgt dafür, dass auch bei einem einzigen Schaden eine Matrix herauskommt.</p>")],
    "rollout": [("Den Ersatzwert in type speichern", "<p>Zeile 30 weist <code>type</code> statt <code>art</code> zu. In der Warnung wird „lineaer“ zu „linear“.</p>")],
    "excel": [
        ("force() in add_sicr_worksheet()", "<p>Die Zeile muss vor der ersten anderen Verwendung von <code>workbook</code> stehen, am besten ganz am Anfang.</p>"),
        ("force() in add_sicr_aggr_worksheet()", "<p>Beide Funktionen kommen in derselben Kette vor, deshalb brauchen beide die Zeile.</p>")],
    "xl": [
        ("Vor der Schleife: Grenzwerte je Schaden berechnen", "<p><code>positive_history</code> ist die Summe der bisherigen positiven Zahlungen. <code>lowest_priority</code> ist die "
         "Priorität mal dem kleinsten Index des Schadens, höchstens aber die Priorität selbst.</p><p>Beide Werte hängen nicht vom Zufall ab und werden deshalb nur einmal "
         "berechnet.</p>"),
        ("In der Schleife: nur die übrigen Schäden rechnen", "<p><code>xl_claims</code> enthält die Nummern der Schäden, die den XL erreichen können. Nur ihre Zeilen gehen an "
         "<code>xl_cashflow()</code>. Alle anderen Zeilen der Ergebnismatrix bleiben 0.</p>")],
    "aufteilen": [
        ("sicr() ruft nur noch zwei Funktionen auf", "<p>Die neuen Zeilen kommen direkt hinter die Argumente von <code>sicr()</code>. Der bisherige Code beginnt danach und gehört ab jetzt "
         "zu <code>.sicr_prepare()</code>. Diese Funktion bekommt alle Daten, aber weder <code>n</code> noch <code>seed</code>.</p>"),
        ("Startwert und Summen-Arrays ausschneiden", "<p><code>set.seed()</code> und die Arrays für die Summen gehören zur Simulation. Sie werden hier ausgeschnitten und in Schritt 6 wieder "
         "eingefügt.</p>"),
        ("Die Vektoren für den Standardfehler ausschneiden", "<p>Auch diese beiden Zeilen ziehen um.</p>"),
        ("Die Funktion teilen", "<p>Direkt vor der Fortschrittsanzeige endet <code>.sicr_prepare()</code> mit <code>mget(ls())</code>. Das liefert alle Objekte der Funktion als Liste, auch "
         "die Hilfsfunktionen <code>sample_next_year()</code> und <code>sample_ibnr()</code>.</p><p><code>.sicr_simulate()</code> packt die Liste mit <code>list2env()</code> wieder aus. "
         "Danach folgen die ausgeschnittenen Zeilen. Der ganze Rest, also Schleife, Ausgabe und Zusammenfassung, bleibt Zeile für Zeile, wie er ist.</p>")],
    "cores": [
        ("Das Paket parallel eintragen", "<p><code>parallel</code> gehört zu R und muss nicht installiert werden.</p>"),
        ("sicr() bekommt das Argument cores", "<p>Mit <code>cores = 1</code> bleibt alles beim Alten, auch die Zufallszahlen. Ab zwei Kernen übernimmt <code>.sicr_parallel()</code>:</p>"
         "<ol><li>Die Realisierungen werden auf höchstens acht Blöcke verteilt. Die Einteilung hängt nur von <code>n</code> ab.</li>"
         "<li>Jeder Block bekommt mit <code>nextRNGStream()</code> einen eigenen Strom von Zufallszahlen.</li>"
         "<li><code>makePSOCKcluster()</code> startet die R-Prozesse, auch unter Windows. <code>clusterMap()</code> verteilt die Blöcke.</li>"
         "<li>Jeder Block liefert Mittelwert mal Blockgröße. Die Summe geteilt durch <code>n</code> ist das Gesamtergebnis.</li></ol>"
         "<p><code>on.exit()</code> beendet die Prozesse und stellt den üblichen Zufallsgenerator wieder her, auch nach einem Fehler.</p>"),
        ("Den Startwert nur setzen, wenn einer übergeben wird", "<p>Im Block ist der Strom schon eingestellt, deshalb übergibt <code>.sicr_block()</code> <code>seed = NULL</code>.</p>")],
    "n": [("n am Anfang von sicr() prüfen", "<p><code>n != round(n)</code> erkennt Kommazahlen, <code>n &lt; 1</code> die Null und negative Werte.</p>")],
    "mortality": [("Den Spaltennamen berichtigen", "<p>Der fehlende Buchstabe kommt in der Zeile zweimal vor.</p>")],
    "kleinnull": [("Die Anführungszeichen entfernen", "<p>Danach prüft <code>is.null()</code> das Objekt <code>reinsurance</code> und nicht mehr den Text.</p>")],
    "tail": [("start_of_tail prüfen", "<p>Die Prüfung muss vor der Schleife über <code>2:(start_of_tail - 1)</code> stehen.</p>")],
    "backtesting": [("Den Kommentar durch die Prüfung ersetzen", "<p><code>n_years</code> ist an dieser Stelle schon berechnet.</p>")],
    "output": [("Zuweisen statt vergleichen", "<p>Aus <code>==</code> wird <code>&lt;-</code>.</p>")],
    "renten": [("Nur bis end_of_tail suchen", "<p>Der Ausschnitt beginnt weiterhin bei Jahr 1. Deshalb stimmen die gefundenen Zeilen- und Spaltennummern auch danach, und die Renten werden in "
                "derselben Reihenfolge gezogen.</p>")],
    "cum2inc": [("Spalten direkt abziehen", "<p><code>[, -1]</code> lässt die erste Spalte weg, <code>[, -ncol(cum_triangle)]</code> die letzte. Die Differenz ist der Zuwachs je Jahr.</p>")],
    "ibnrxl": [
        ("Vor der Schleife: Indizes einmal berechnen", "<p><code>generate_xl_indices_per_claim()</code> braucht von den IBNR-Schäden nur Anfalljahr und Schadennummer, und beides steht fest.</p>"),
        ("In sample_ibnr(): fertige Indizes übergeben", "<p>Mit <code>xl_indices_per_claim</code> berechnet <code>xl_cashflow()</code> die Indizes nicht noch einmal.</p>")],
    "ibnrzahlung": [
        ("Die beiden Hilfsfunktionen löschen", "<p><code>non_vec_history()</code> und <code>vec_history()</code> werden nur an der nächsten Stelle verwendet.</p>"),
        ("Die Zahlungen in eine Matrix schreiben", "<p><code>chosen_payments</code> enthält Historie und Zukunft der gezogenen Schäden nebeneinander. Die Schleife schreibt jede Zeile um "
         "<code>shift</code> Jahre nach rechts versetzt in <code>ibnr_payments</code>. Was über das letzte Jahr hinausragt, entfällt wie bisher.</p>")],
}

DEMO = {
    "quote": "Die Tabelle ist absteigend sortiert, gesucht sind die Quoten für 2021, 2022 und 2023:",
    "exposure": "Dieselbe Technik mit drei Anfalljahren:",
    "history": "Zwei Schäden in vertauschter Reihenfolge:",
    "rollout": "Der Vergleich nach der Zuweisung in sicr 1.1.1:",
    "excel": "Ohne <code>force()</code> beginnt das zweite Blatt, bevor das erste fertig ist:",
    "xl": "Ein Schaden mit einer Rückzahlung von 50.000. Seine positiven Zahlungen reichen nicht bis zur Priorität, er wird ausgelassen:",
    "aufteilen": "So arbeiten <code>mget(ls())</code> und <code>list2env()</code> zusammen:",
    "cores": "Blöcke und Zufallsströme:",
    "n": "", "mortality": "", "kleinnull": "", "tail": "", "backtesting": "", "output": "",
    "renten": "", "cum2inc": "Zwei Schäden mit drei kumulierten Jahren:",
    "ibnrzahlung": "Eine Zahlungsreihe um zwei Jahre verschieben:",
    "schleife": "So ziehen drei Schäden gleichzeitig aus zwei Pools:",
    "exact": "Ein Pool mit vier Zeilen. Der Mittelwert ergibt sich ohne Ziehen, eine Million Ziehungen kommen ihm nur nahe:",
}

RUNDGANG = {
    "schleife": [
        ("Die Pools hintereinander ablegen", "<p>Alle Pools stehen in einem Vektor, sortiert nach Abwicklungsjahr und Reserveklasse. <code>start</code> und <code>size</code> sagen, wo ein Pool "
         "beginnt und wie viele Zeilen er hat.</p><p><code>next_pool</code> hält für jede Zeile fest, aus welchem Pool der Schaden im nächsten Jahr zieht. In <code>next_pool_open</code> steht "
         "0, wenn er dann abgeschlossen ist.</p>", [("R/sampling_preparation.R", 17, 60)]),
        ("Feste Werte je Schaden und Jahr vorbereiten", "<p>Das Abwicklungsjahr eines Schadens steht für jedes Kalenderjahr fest, zufällig ist nur die Reserveklasse. Deshalb werden der Pool der "
         "Reserveklasse 0 und der Tail-Faktor einmal für alle Schäden und Jahre berechnet.</p>", [("R/sicr.R", 418, 443)]),
        ("Zufallszahlen ziehen und Ereignisse finden", "<p><code>runif()</code> zieht für jeden Schaden und jedes Jahr eine Zahl, in derselben Reihenfolge wie sicr 1.1.1.</p>"
         "<p><code>event_cells</code> sind die Fälle, in denen ein abgeschlossener Schaden eine Zahlung, eine Rente oder eine neue Reserveklasse zieht. Nur diese Schäden müssen neben den offenen "
         "verfolgt werden.</p>", [("R/sicr.R", 588, 610)]),
        ("Die Schäden Jahr für Jahr weiterführen", "<p>Am Anfang des Jahres kommen die wieder auflebenden Schäden dazu. Dann ziehen alle verfolgten Schäden gleichzeitig ihre Zeile. Wer danach "
         "abgeschlossen ist, fällt aus <code>claims</code> heraus.</p>", [("R/sicr.R", 611, 634)]),
        ("Zahlungen und neue Renten einsammeln", "<p>Übrig bleiben nur Ziehungen mit einer Zahlung oder einer Rente. <code>cells</code> ist die Nummer des Feldes in einer Matrix mit einer "
         "Zeile je Schaden und einer Spalte je Jahr.</p>", [("R/sicr.R", 635, 656)]),
        ("Neue Renten gemeinsam abwickeln", "<p><code>roll_out_annuity()</code> bekommt alle neuen Renten einer Realisierung auf einmal. Hat ein Schaden mehrere, werden sie in der "
         "<code>while</code>-Schleife nacheinander addiert.</p>", [("R/sicr.R", 684, 716)]),
        ("Aktive Renten abwickeln", "<p>Der erste Teil läuft einmal vor der Schleife. In jeder Realisierung bleibt eine Zufallszahl je Rente, und <code>findInterval()</code> liefert das "
         "Todesjahr für alle Renten gleichzeitig.</p>", [("R/annuity_functions.R", 345, 374)]),
        ("Den XL nur für mögliche Schäden rechnen", "<p><code>.xl_rows()</code> wählt die Schäden aus, die die Priorität erreichen können. <code>.xl_future()</code> kumuliert nur deren künftige "
         "Zahlungen und beginnt beim Stand am Ende der Historie, der einmal vorab berechnet wurde.</p><p><code>.xl_layer()</code> wendet Priorität und Limit an.</p>",
         [("R/reinsurance.R", 310, 325), ("R/reinsurance.R", 398, 421), ("R/reinsurance.R", 427, 449)]),
        ("IBNR-Schäden vorbereiten", "<p>Anfalljahre, Vertrag, Indizes und mögliche Vorgängerschäden stehen fest und werden einmal zusammengestellt.</p>", [("R/sicr.R", 917, 956)]),
        ("IBNR-Schäden ziehen", "<p>Jeder IBNR-Schaden übernimmt die Zahlungen eines früheren Schadens. Verschoben und indexiert werden nur Zahlungen, die nicht 0 sind.</p>", [("R/sicr.R", 962, 1016)]),
        ("Alles zusammensetzen", "<p>Diese Funktion ersetzt die Schleife von sicr 1.1.1. Die Matrix <code>gross</code> wird nur einmal angelegt. Jede Realisierung schreibt ihre Zahlungen hinein, "
         "addiert sie zu den Summen und setzt am Ende genau diese Felder wieder auf 0.</p><p>Die Zweige mit <code>series</code>, <code>exact</code> und <code>detailed_export</code> gehören zu "
         "anderen Funktionen und können beim ersten Umbau entfallen.</p>", [("R/sicr.R", 726, 912)]),
    ],
    "exact": [
        ("Die Bestandteile zusammensetzen", "<p>Bekannte Schäden, aktive Renten, künftige Renten und IBNR werden getrennt ausgerechnet und addiert. Das Ergebnis hat dieselbe Form wie die "
         "Mittelwerte der Simulation.</p>", [("R/exact.R", 1, 22)]),
        ("Mit welcher Wahrscheinlichkeit eine Rente gezahlt wird", "<p>Die Matrix enthält je Rente die Wahrscheinlichkeit, bis zu einem Jahr gestorben zu sein. Der Abstand zum letzten Jahr ist die "
         "Wahrscheinlichkeit, dass noch gezahlt wird.</p>", [("R/exact.R", 23, 29)]),
        ("Mittelwerte je Pool berechnen", "<p><code>payment</code> ist die mittlere Zahlung eines Pools. <code>transition</code> gibt an, mit welcher Wahrscheinlichkeit ein Schaden danach in welcher "
         "Reserveklasse steht. <code>annuity</code> ist die mittlere Rentenzahlung für 130 Jahre.</p>", [("R/exact.R", 30, 59)]),
        ("Wahrscheinlichkeiten Jahr für Jahr weiterrechnen", "<p>Jeder Schaden beginnt mit Wahrscheinlichkeit 1 in seiner heutigen Reserveklasse. In jedem Jahr ist die erwartete Zahlung die "
         "Wahrscheinlichkeit jeder Reserveklasse mal der mittleren Zahlung ihres Pools. Danach ergibt <code>transition</code> die Wahrscheinlichkeiten für das nächste Jahr.</p>",
         [("R/exact.R", 60, 92)]),
        ("Aktive Renten", "<p>Jede Zahlung wird mit ihrer Wahrscheinlichkeit multipliziert und je Schaden summiert.</p>", [("R/exact.R", 93, 107)]),
        ("IBNR-Schäden", "<p>Statt einen früheren Schaden zu ziehen, bildet man den Durchschnitt über alle möglichen. Jeder wird vorher auf das Anfalljahr des IBNR-Schadens verschoben und "
         "indexiert.</p>", [("R/exact.R", 108, 137)]),
        ("Den simulierten XL verbessern", "<p>Liegen die simulierten Bruttozahlungen eines Schadens über dem ausgerechneten Wert, ist meist auch sein XL-Anteil zu hoch. <code>.xl_correction()</code> "
         "rechnet diesen Teil des Zufallsfehlers heraus. Deshalb reichen für das Netto 600 statt 10.000 Realisierungen fast aus.</p><p>Die zehn Gruppen verhindern, dass ein Schaden mit "
         "sich selbst korrigiert wird. Das würde das Ergebnis bei kleinem <code>n</code> verzerren.</p>", [("R/exact.R", 138, 186)]),
    ],
}
