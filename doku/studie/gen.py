#!/usr/bin/env python3
"""Baut die Lernseite: index.html mit dem Überblick und je Änderung eine Anleitung <id>.html.

Eingaben: bausteine.py (Texte), funktionen.py (Notizen zur Funktionsübersicht), aenderungen/<id>.patch (die Änderung allein, gegen sicr 1.1.1),
pruefen/<id>.R (zum Nachrechnen), seite.html (Vorlage),
anleitungen.py (Schritte), demo/<id>.R (kleine Beispiele), ausgaben/ (echte Ausgaben der Skripte, geschrieben von messen/ausgaben.sh).
Der gezeigte Code kommt aus dem 1.1.1-Commit in diesem Repository und dem Patch, nichts davon ist abgetippt.
Zeilenzahlen werden aus den Patches und Ausschnitten gezählt.
Aufruf: python3 doku/studie/gen.py [docs/studie]
"""
import difflib, html, json, os, re, subprocess, sys, tempfile, urllib.parse
from anleitungen import AENDERN, DEMO, RUNDGANG
from bausteine import BALKEN, BAUSTEINE, GRUPPEN, SCHRITTE, STUFEN_AUFWAND, STUFEN_NUTZEN, WERT
from funktionen import ERSATZ, NOTIZ

HERE = os.path.dirname(os.path.abspath(__file__))
V111 = "84014856a61ba36bab255d11fbbf1dcc43a441ee"
HEUTE = "223d937f320337a5d47bc39f639ddd6d4fc1392b"  # Stand von aktuar3, aus dem die Ausschnitte unter "heute" kommen
GH = "https://github.com/56eli/aktuar3"
# derselbe Code (R/ und DESCRIPTION) wie V111 im Repository von sicr, nur für Links
SICR = "https://github.com/dskowasch/sicr/blob/c0ad2ade80dad83b1d6faec1bd4e34bd20233c92"
E = html.escape
# diese beiden fügen an derselben Stelle Zeilen ein, der zweite Patch passt dann nicht mehr
B = {b["id"]: b for b in BAUSTEINE}
NR = {i: k for k, i in enumerate((i for g in GRUPPEN for i in g[5]), 1)}
ENG = {i: f' Zusammen mit <a href="{j}.html">„{B[j]["titel"]}“</a> klappt das nicht, weil beide an derselben Stelle etwas einfügen. Den zweiten Teil dann bitte von Hand ergänzen.'
       for i, j in (("xl", "ibnrxl"), ("ibnrxl", "xl"))}


def git(*a):
    return subprocess.run(["git", "-C", HERE, *a], check=True, capture_output=True, text=True).stdout


def patch_datei(bid):
    return os.path.join(HERE, "umbau" if B[bid].get("umbau") else "aenderungen", bid + ".patch")


def versions(bid):
    """{Datei: (Zeilen vorher, Zeilen mit der Änderung)}; bricht ab, wenn der Patch nicht passt."""
    patch, basis = patch_datei(bid), B[bid].get("basis")
    files = re.findall(r"^\+\+\+ b/(\S+)", open(patch).read(), re.M)
    lies = lambda d, f: open(f"{d}/{f}").read().splitlines()
    with tempfile.TemporaryDirectory() as d:
        for f in files + (list(versions(basis)) if basis else []):
            os.makedirs(os.path.dirname(f"{d}/{f}"), exist_ok=True)
            open(f"{d}/{f}", "w").write(git("show", f"{V111}:{f}"))
        for p in ([patch_datei(basis)] if basis else []):
            subprocess.run(["patch", "-s", "-F0", "-p1", "-d", d, "-i", p], check=True)
        alt = {f: lies(d, f) for f in files}
        subprocess.run(["patch", "-s", "-F0", "-p1", "-d", d, "-i", patch], check=True)
        return {f: (alt[f], lies(d, f)) for f in files}


def umfang(bid):
    """So viele Zeilen, wie die Anleitung zeigt."""
    if bid in RUNDGANG:
        return f"{sum(bis - von + 1 for _, _, teile in RUNDGANG[bid] for _, von, bis in teile)} Zeilen Code"
    z = open(patch_datei(bid)).read().splitlines()
    plus, minus = (sum(x.startswith(c) and not x.startswith(c * 3) for x in z) for c in "+-")
    wort = lambda n, w: f"{n} {w} Zeile{'n' * (n != 1)}"
    if plus == minus:
        return wort(plus, "geänderte")
    return ", ".join([wort(plus, "neue")] * (plus > 0) + [wort(minus, "entfallene")] * (minus > 0))


def line(no, text, cls):
    code = re.sub(r"(#.*)$", r'<i>\1</i>', E(text, quote=False)) if "#" in text else E(text, quote=False)
    return f'<div class="l {cls}"><b>{no}</b><span>{code or " "}</span></div>'


def snippet(datei, von, bis, vers, basis=None):
    """Ausschnitt von..bis (Zeilen in 1.1.1), danach dieselbe Stelle mit der Änderung."""
    old, new = vers[datei]
    links, rechts, n_neu = [], [], 0
    teile = difflib.SequenceMatcher(None, old, new, autojunk=False).get_opcodes()
    dazu = [l for op, a0, _, b0, b1 in teile if op != "equal" and von - 1 <= a0 <= bis for l in new[b0:b1]]
    rand = min(len(l) - len(l.lstrip()) for l in old[von - 1:bis] + dazu if l.strip())
    for op, a0, a1, b0, b1 in teile:
        if op == "equal":
            for k in range(a0, a1):
                if von - 1 <= k < bis:
                    links.append(line(k + 1, old[k][rand:], ""))
                    rechts.append(line(b0 + k - a0 + 1, new[b0 + k - a0][rand:], ""))
        elif von - 1 <= a0 <= bis:
            links += [line(k + 1, old[k][rand:], "weg") for k in range(a0, a1)]
            rechts += [line(k + 1, new[k][rand:], "neu") for k in range(b0, b1)]
            n_neu += 1
            leer = '<div class="l leer"><b></b><span> </span></div>'
            while len(links) < len(rechts): links.append(leer)
            while len(rechts) < len(links): rechts.append(leer)
    if not n_neu:
        sys.exit(f"{datei}:{von}-{bis} zeigt keine Änderung")
    url = f"{SICR}/{datei}#L{von}-L{bis}"
    stelle = f"{datei}, Zeile {von}–{bis}"
    kopf = f"nach Änderung {NR[basis]} · {stelle}" if basis else f'sicr 1.1.1 · <a href="{url}">{stelle}</a>'
    return (f'<div class="paar"><div class="code"><div class="kopf">{kopf}</div>'
            f'<div class="z">{"".join(links)}</div></div><div class="code"><div class="kopf">mit der Änderung</div>'
            f'<div class="z">{"".join(rechts)}</div></div></div>')


def heute(datei, von, bis):
    zeilen = git("show", f"{HEUTE}:{datei}").splitlines()[von - 1:bis]
    return (f'<div class="code"><div class="kopf">aktuar3 · <a href="{GH}/blob/{HEUTE}/{datei}#L{von}-L{bis}">{datei}, Zeile {von}–{bis}</a></div>'
            f'<div class="z">{"".join(line(von + k, t, "") for k, t in enumerate(zeilen))}</div></div>')


def funktionen(commit):
    """{Name: (Datei, erste Zeile, letzte Zeile, Quelltext ohne Kommentare und Leerraum)}, ohne ineinander liegende."""
    out = {}
    for f in git("ls-tree", "-r", "--name-only", "--full-tree", commit, "R/").split():
        if not f.endswith(".R"):
            continue
        z, i = git("show", f"{commit}:{f}").splitlines(), 0
        while i < len(z):
            m, j = re.match(r"([.\w]+) <- function", z[i]), i
            if m:
                if "{" in z[i] and z[i].count("{") == z[i].count("}"):
                    pass  # einzeilig
                else:
                    while j + 1 < len(z) and not z[j].startswith("}") and not re.match(r"#'|[.\w]+ <- function", z[j + 1]):
                        j += 1
                out[m[1]] = (f, i + 1, j + 1, "".join(re.sub(r"#.*|\s+", "", x) for x in z[i:j + 1]))
            i = j + 1
    return out


def uebersicht():
    """Alle Funktionen von 1.1.1 nach Dateien, daneben, was heute daraus geworden ist."""
    alt, neu = funktionen(V111), funktionen(HEUTE)
    link = lambda c, f, n: f'<a href="{SICR if c == V111 else f"{GH}/blob/{c}"}/{f[0]}#L{f[1]}-L{f[2]}"><code>{n}</code></a>'
    seite = {}  # Funktion -> Bausteine auf dieser Seite, die sie ändern
    for b in BAUSTEINE:
        if b.get("patch", True) and not b.get("umbau"):
            for datei, (z, _) in versions(b["id"]).items():
                for von in re.findall(r"^@@ -(\d+),(\d+)", patch_teil(b["id"], datei), re.M):
                    mitte = int(von[0]) + 3
                    for n, f in alt.items():
                        if f[0] == datei and f[1] <= mitte <= f[2]:
                            seite.setdefault(n, {})[b["id"]] = b["titel"]
    zeilen, datei, gleich = [], None, 0
    for n, f in alt.items():
        if f[0] != datei:
            datei = f[0]
            zeilen.append(f'<tr class="datei"><th colspan="3">{datei}</th></tr>')
        ziel = ERSATZ.get(n, n)
        if n in neu and neu[n][3] == f[3]:
            gleich += 1
            rechts = "unverändert"
        elif n not in NOTIZ:
            sys.exit(f"funktionen.py: Notiz für {n} fehlt")
        else:
            rechts = link(HEUTE, neu[ziel], ziel) + " " + E(NOTIZ[n], quote=False)
        hier = "".join(f'<a href="{i}.html">{t}</a>' for i, t in seite.get(n, {}).items())
        zeilen.append(f"<tr><td>{link(V111, f, n)}</td><td>{rechts}</td><td>{hier}</td></tr>")
    if set(NOTIZ) - set(alt) or any(n in neu and neu[n][3] == alt[n][3] for n in NOTIZ):
        sys.exit("funktionen.py: Notiz für eine unbekannte oder unveränderte Funktion")
    return (f"<p>In der ersten Spalte stehen alle {len(alt)} Funktionen von sicr 1.1.1, daneben, was in aktuar3 aus ihnen geworden ist. "
            f"{gleich} davon sind bis auf Kommentare unverändert.</p>"
            '<table class="karte"><tr><th>sicr 1.1.1</th><th>aktuar3 heute</th><th>Anleitung</th></tr>' + "".join(zeilen) + "</table>")


def patch_teil(bid, datei):
    """Der Teil des Patches, der eine Datei betrifft."""
    p = open(os.path.join(HERE, "aenderungen", bid + ".patch")).read()
    return next(t for t in p.split("diff --git ") if t.startswith(f"a/{datei} "))


def stufe(n, namen, art):
    """Nutzen oder Aufwand als vier Punkte und als Wort."""
    return f'<span class="stufe {art}"><i aria-hidden="true">{"●" * n}<u>{"●" * (4 - n)}</u></i>{namen[n - 1]}</span>'


def kopf(b):
    nutzen, gewinn, aufwand, fazit = WERT[b["id"]]
    w = {k: (x, t) for k, x, t in b["werte"]}
    felder = [("Nutzen", stufe(nutzen, STUFEN_NUTZEN, "nutzen"), gewinn),
              ("Aufwand", stufe(aufwand, STUFEN_AUFWAND, "aufwand"), umfang(b["id"]))] + [(k, *v) for k, v in w.items()]
    werte = "".join(f'<div><dt>{k}</dt><dd><b>{x}</b>{t}</dd></div>' for k, x, t in felder)
    return f'''<header id="anfang"><p class="ort">{SCHRITTE[b["schritt"]]} · {b["ort"]}</p><h1>{NR[b["id"]]}. {b["titel"]}</h1><p class="kurz">{b["kurz"]}</p>
{f'<p class="fazit"><b>Lohnt sich das?</b> {fazit}</p>' if fazit else ""}</header>
<dl class="werte">{werte}</dl>'''


def lies(*teile):
    p = os.path.join(HERE, *teile)
    return open(p).read().rstrip("\n") if os.path.exists(p) else ""


def konsole(kopf, text):
    return f'<div class="code"><div class="kopf">{kopf}</div><pre>{E(text)}</pre></div>' if text else ""


def schritte(b):
    """[(Überschrift, Text, Code)] der Anleitung."""
    bid = b["id"]
    demo = lies("ausgaben", bid + ".demo.txt")
    beispiel = (f"<p>{DEMO[bid]}</p>" if DEMO.get(bid) else "") + konsole("Beispiel in der Konsole", demo)
    if bid in RUNDGANG:
        return [("Die Idee", b["warum"], beispiel)] + [
            (t, text, "".join(heute(*x) for x in teile)) for t, text, teile in RUNDGANG[bid]]
    skript = konsole(f'{bid}.R · <a download="{bid}.R" href="data:text/plain;charset=utf-8,{E(urllib.parse.quote(lies("pruefen", bid + ".R")))}">herunterladen</a>',
                     lies("pruefen", bid + ".R"))
    vorher, nachher = lies("ausgaben", bid + ".vorher.txt"), lies("ausgaben", bid + ".nachher.txt")
    speichern = "_vorher.rds" in skript
    out = []
    if vorher:
        titel = "Ergebnis vor der Änderung speichern" if speichern else VORHER.get(bid, "Den Fehler zeigen")
        out.append((titel, "<p>Das Skript speichert das Ergebnis von sicr 1.1.1 in einer Datei. Der erste Lauf vergleicht es nur mit sich selbst.</p>" if speichern
                    else b["pruefen_text"], skript + konsole("Ausgabe mit sicr 1.1.1", vorher)))
    out.append(("Ursache und Lösung" if not b.get("umbau") else "Die Idee", b["warum"], beispiel))
    vers, texte = versions(bid), AENDERN[bid]
    if len(texte) != len(b["stellen"]):
        sys.exit(f"anleitungen.py: {bid} braucht {len(b['stellen'])} Schritte")
    gezeigt = 0
    for (t, text), s in zip(texte, b["stellen"]):
        code = snippet(s[0], s[1], s[2], vers, b.get("basis"))
        gezeigt += len(re.findall(r'class="l (?:weg|neu)"', code))
        out.append((t, text, code))
    z = open(patch_datei(bid)).read().splitlines()
    if gezeigt != sum(x[:1] in ("+", "-") and x[:3] not in ("+++", "---") for x in z):
        sys.exit(f"{bid}: die Ausschnitte zeigen {gezeigt} geänderte Zeilen, der Patch hat mehr")
    fertig = "<p>Im Quellordner von sicr neu installieren und R neu starten:</p><pre>devtools::install()</pre>"
    if bid == "cum2inc":
        out.append(("Neu installieren", fertig, ""))
    else:
        fertig += ("<p>Dasselbe Skript muss jetzt wieder <code>TRUE</code> ausgeben, weil das neue Ergebnis mit dem gespeicherten übereinstimmt.</p>" if speichern
                   else "<p>Danach das Skript noch einmal ausführen.</p>" if vorher else b["pruefen_text"])
        out.append(("Neu installieren und prüfen", fertig, ("" if vorher else skript) + konsole("Ausgabe mit der Änderung", nachher)))
    return out


VORHER = {"pause": "Die Wartezeit messen", "excel": "Die Zeit je Blatt messen", "cum2inc": "Beide Fassungen vergleichen"}


def anleitung(b):
    bid = b["id"]
    teile = schritte(b)
    html_teile = "".join(f'<section class="schritt" id="s{k}"><div class="text"><h2><span>{k}</span>{t}</h2>{text}</div><div class="quelle">{code}</div></section>'
                         for k, (t, text, code) in enumerate(teile, 1))
    mehr = ""
    if bid not in RUNDGANG:
        patch = open(patch_datei(bid)).read()
        vor = f' Vorher muss <a href="{b["basis"]}.html">Änderung {NR[b["basis"]]}</a> eingebaut sein.' if b.get("basis") else ""
        mehr = f'''<details><summary>Fertiger Patch statt Handarbeit</summary><p><a download="{bid}.patch" href="data:text/plain;charset=utf-8,{E(urllib.parse.quote(patch))}">Patchdatei herunterladen</a>
und im Quellordner von sicr 1.1.1 einspielen: <code>git apply {bid}.patch</code>.{vor}{ENG.get(bid, "")}</p><pre>{E(patch)}</pre></details>
<details><summary>So sieht es in aktuar3 aus</summary>{b["heute"]}{"".join(heute(*h) for h in b["heute_code"])}</details>'''
    folge = list(NR)
    k = folge.index(bid)
    nachbar = lambda j, pfeil: f'<a href="{folge[j]}.html">{pfeil.format(f"{j + 1}. {B[folge[j]]['titel']}")}</a>' if 0 <= j < len(folge) else "<span></span>"
    return (kopf(b) + html_teile + f'{f'<div class="ende">{mehr}</div>' if mehr else ""}'
            f'<p class="nachbarn">{nachbar(k - 1, "← {}")}{nachbar(k + 1, "{} →")}</p>'), [t for t, _, _ in teile]


def leiste(hier=None, teile=()):
    """Navigation: auf den Anleitungen zuerst deren Schritte, darunter überall alle Änderungen."""
    oben = "" if not hier else "<h2><a href=\"#anfang\">Auf dieser Seite</a></h2><ul>" + "".join(
        f'<li><a href="#s{k}">{k}. {t}</a></li>' for k, t in enumerate(teile, 1)) + "</ul>"
    ziel = "index.html" if hier else ""
    return oben + "".join(f'<h2><a href="{ziel}#{g}">{titel}</a></h2><ul>' + "".join(
        f'<li><a href="{i}.html"{" class=hier" if i == hier else ""}>{NR[i]}. {B[i]["titel"]}</a></li>' for i in ids) + "</ul>"
        for g, titel, _, _, _, ids in GRUPPEN)


def main(ordner):
    if len(NR) != len(B) or set(NR) != set(B) or set(WERT) != set(B):
        sys.exit("GRUPPEN, WERT und BAUSTEINE passen nicht zusammen")
    pakete = "".join(f'<tr><td><a href="#{g}">{titel}</a></td><td>{nutzen}</td><td>{aufwand}</td></tr>' for g, titel, _, nutzen, aufwand, _ in GRUPPEN)
    lang = max(x for _, x in BALKEN)
    balken = "".join(f'<div><dt>{n}</dt><dd><i style="width:{100 * x / lang:.1f}%"></i><b>{str(x).replace(".", ",")} s{f" (−{100 - 100 * x / lang:.0f} %)" if x < lang else ""}</b></dd></div>'
                     for n, x in BALKEN)
    gruppen = "".join(
        f'''<section class="gruppe" id="{g}"><h2>{titel}</h2>{f'<p class="kurz">{text}</p>' if text else ""}<table class="rang"><tr><th></th><th>Änderung</th><th>Nutzen</th><th>Aufwand</th>'''
        "<th></th></tr>" + "".join(
            f'<tr><td>{NR[i]}</td><td><a href="{i}.html">{B[i]["titel"]}</a></td><td>{stufe(WERT[i][0], STUFEN_NUTZEN, "nutzen")}</td>'
            f'<td>{stufe(WERT[i][2], STUFEN_AUFWAND, "aufwand")}</td><td>{WERT[i][1]}</td></tr>' for i in teile)
        + "</table></section>\n" for g, titel, text, _, _, teile in GRUPPEN)
    vorlage = lies("seite.html")
    a, z = vorlage.index("<!--UEBERBLICK-->"), vorlage.index("<!--ENDE-->")
    start = vorlage[a:z].replace("%%PAKETE%%", pakete).replace("%%BALKEN%%", balken).replace("%%GRUPPEN%%", gruppen).replace("%%KARTE%%", uebersicht())
    os.makedirs(ordner, exist_ok=True)

    def schreibe(name, kopfzeile, nav, inhalt, bid):
        out = vorlage[:a] + inhalt + vorlage[z:]
        for k, v in {"%%SEITE%%": kopfzeile, "%%NAV%%": nav, "%%IDS%%": "[]" if bid else json.dumps(list(NR)),
                     "%%ANFANG%%": "index.html" if bid else "#anfang", "%%START%%": "index.html" if bid else ""}.items():
            out = out.replace(k, v)
        out = re.sub(r"(\d) (s|ms|%)(?=[ .,)<])", "\\1\u00a0\\2", out)  # Zahl und Einheit nicht trennen
        if re.search(r"%%[A-Z]+%%", out):
            sys.exit(f"{name}: Platzhalter übrig")
        open(os.path.join(ordner, name), "w").write(out)

    schreibe("index.html", "Von sicr 1.1.1 zu aktuar3: Was sich lohnt", leiste(), start, None)
    for bid in NR:
        inhalt, teile = anleitung(B[bid])
        schreibe(bid + ".html", f'{B[bid]["titel"]} – sicr 1.1.1', leiste(bid, teile), inhalt, bid)
        print(bid, umfang(bid), len(teile), "Schritte")


main(sys.argv[1] if len(sys.argv) > 1 else "docs/studie")
