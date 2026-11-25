# PRD: Rahmen als Umrandung, mit Typen

Stand 21.11.2026, Entwurf von Claude Code nach Daniels Entscheidungen. Liegt wie die anderen PRDs
ungetrackt in `docs/`.

## 1. Anlass

Daniel (21.11.2026): „Wir haben ein Problem mit den Rahmen. Die nehmen zu viel Platz weg. Der Platz,
der verloren geht, bringt nicht die Leistung, die er nimmt.“ Heute belegen die Rahmenfelder („X“ der
Form) echte Felder im aktiven Raster (8 × 6 = 48). Das Achteck kostet 8 Felder für 4 Bonusfelder,
die Fassung 4 Felder für 1 Bonusfeld, für +10 % (voll +20 %) auf alle Werte der Items darin.

## 2. Entscheidungen (Antworten von Daniel, 21.11.2026)

| Frage | Entscheidung |
| --- | --- |
| Wie liegt ein Rahmen? | Als **Umrandung**: Er belegt im aktiven Raster keine Felder, nur seine Bonusfläche zählt. Rahmen überlappen sich nicht. Formen der Bonusflächen bleiben. |
| Grenze? | Keine Zahl. Stattdessen **Typen**: Rahmen verstärken bestimmte Werte. Ist das ganze Raster umrahmt, gibt es **+10 % auf alle Werte**. |
| Bestand im aktiven Raster | Bleibt liegen, wird zur Umrandung an derselben Stelle. |
| Was verstärkt ein Typ? | Die **Werte der Items in seiner Fläche** (nur die Werte seines Typs). |
| Woher kommt der Typ? | **Beim Herstellen gewürfelt** (Juwelier). |
| Stärke | **1 Wert +25 %, 2 Werte je +15 %**; ist die Fläche voll belegt, **+10 %** dazu (auf die Werte des Typs). |
| Voll-Bonus | **Jedes Feld** des aktiven Rasters liegt in der Fläche irgendeines Rahmens → alle Items im aktiven Raster **+10 % auf alle Werte**. |

## 3. Regeln

### 3.1 Umrandung
- Im **aktiven Raster** belegt ein Rahmen keine Felder. Nur seine Bonusfläche (die „O“ der Form, mit
  Drehung und Spiegelung wie heute) zählt: Sie muss ganz im Raster liegen und darf die Fläche keines
  anderen Rahmens berühren. Items liegen ganz normal darauf.
- Die „X“ der Form bestimmen im aktiven Raster nichts mehr (offener Punkt A: ob sie im Lager noch
  Platz belegen).
- Rahmen bekommen nie selbst einen Rahmenbonus (wie heute).

### 3.2 Typen
- Jeder hergestellte Rahmen bekommt beim Herstellen einen Typ, gewürfelt nach Gewichten aus der
  Config. Der Typ gehört zur Instanz (Spielstand), nicht zur Form.
- Ein Typ nennt **einen oder zwei Werte** (`Stats.StatKey`). Vorschlag (offener Punkt D):

| Typ | Werte | Gewicht |
| --- | --- | --- |
| Leben | Leben | 10 |
| Regeneration | Lebensregeneration | 10 |
| Wucht | Angriffsschaden | 10 |
| Eile | Bewegungstempo | 10 |
| Präzision | Krit-Chance | 10 |
| Härte | Krit-Schaden | 10 |
| Blutdurst | Lebensraub | 10 |
| Fluss | Abklingzeitverringerung | 10 |
| Krit | Krit-Chance + Krit-Schaden | 5 |
| Zähigkeit | Leben + Lebensregeneration | 5 |
| Raserei | Angriffsschaden + Krit-Schaden | 5 |
| Blutrausch | Lebensraub + Angriffsschaden | 5 |
| Tempo | Bewegungstempo + Abklingzeitverringerung | 5 |

  Zwei-Werte-Typen kommen damit in rund 24 % der Fälle.

### 3.3 Wirkung
- Ein Ausrüstungs-Item, das **ganz** in der Fläche eines Rahmens liegt, bekommt auf die Werte des
  Typs: ein Wert **+25 %**, zwei Werte **je +15 %**. Werte, die das Item nicht hat, bleiben 0.
- Ist jedes Feld der Fläche von einem Item belegt, kommen **+10 %** auf dieselben Werte dazu.
- **Voll umrahmtes Raster:** Liegt jedes Feld des aktiven Rasters in der Fläche eines Rahmens, bekommt
  jedes Ausrüstungs-Item im aktiven Raster **+10 % auf alle Werte**.
- Alle Zuschläge addieren sich (z. B. Krit-Chance in einem vollen Präzisions-Rahmen im voll
  umrahmten Raster: +25 % + 10 % + 10 % = +45 %, die übrigen Werte +10 %). Nur das aktive Raster
  zählt.

### 3.4 Bestand
- Rahmen im aktiven Raster bleiben beim Laden an ihrer Stelle und werden zur Umrandung; ihre
  bisherigen Rahmenfelder sind frei. Würden sich zwei Flächen überlappen (mit den bisherigen Regeln
  nicht möglich), wandert der zweite Rahmen ins Lager.
- Alte Rahmen haben noch keinen Typ (offener Punkt B).

## 4. Bedienung und Anzeige

Grundlage: Skill `ui-ux-pro-max`. Verbindlich daraus: Ziehen darf nicht der einzige Weg sein (eine
Bedienung mit einem Klick muss es geben), und alles Klickbare zeigt beim Darüberfahren eine
Rückmeldung, ohne dass etwas Wichtiges nur per Hover erreichbar ist. Für „ein Element unter anderen
greifen“ hatte die Datenbank keinen Treffer; der Griff unten ist allgemeine Praxis.

- **Umrandung:** eine Linie (ca. 3 px) auf den Kanten um die Bonusfläche in der Farbe des Typs, die
  Fläche leicht getönt. Eine volle Fläche leuchtet (z. B. kräftigere Linie).
- **Griff:** ein kleines Abzeichen mit dem Symbol des Typs (Lucide) an der oberen linken Ecke der
  Fläche, immer über den Items. Darüberfahren hebt die ganze Umrandung hervor und zeigt den
  Infokasten (Typ, Bonus, „Fläche 3 / 4 belegt“). Ziehen am Griff verschiebt den Rahmen (Drehen und
  Spiegeln wie bei Items), **Klick** nimmt ihn auf und ein weiterer Klick legt ihn ab (die
  Alternative zum Ziehen), **Umschalt + Klick** legt ihn ins Lager, wie bei Items.
- **Vorschau beim Ablegen:** die Umrandung an der Zielstelle, grün oder rot (Fläche außerhalb oder
  überlappt).
- **Statuszeile** unter dem aktiven Raster: „In Rahmen: 36 / 48 Felder“; ist alles umrahmt:
  „Raster voll umrahmt: +10 % auf alle Werte“ hervorgehoben.
- **Infokasten eines Items:** je Zuschlag eine Zeile („Präzisions-Rahmen: Krit-Chance +25 % (voll
  +35 %)“, „Raster voll umrahmt: +10 %“).
- **Juwelier:** Rahmen-Rezepte sagen „Typ wird beim Herstellen gewürfelt“ mit den Chancen; das
  Ergebnis nennt den Typ.
- **Regeln-Fenster (Regel 12):** Rahmen, Typen mit Chancen und der Voll-Bonus.
- Akzentfarben je Typ (Regel 14 sinngemäß) in der Config, Text nur mit 4,5 : 1 Kontrast.

## 5. Config und Spielstand

- `FrameTypeDef` (Resource): `id`, Name, ein oder zwei Werte, Gewicht, Farbe, Symbol.
  `FrameTypeConfig` mit der Liste und den Zahlen `single_stat_bonus` (0,25), `double_stat_bonus`
  (0,15), `complete_bonus` (0,10), `full_grid_bonus` (0,10). `FrameDef.item_bonus` und
  `complete_item_bonus` entfallen.
- Spielstand: neues Schema mit `frame_types: Dictionary[instance_id, type_id]` und Migration
  (Punkt B). Die Platzierung im Raster bleibt, wie sie ist.

## 6. Balancing (Regel 13)

Rahmen kosten keinen Platz mehr; ein voll umrahmtes Raster gibt jedem Item mindestens +10 %. Die
Referenzfiguren der Balancing-Leiter enthalten bisher keine Rahmen (zu prüfen). Offener Punkt C: Die
Referenzfigur „Endgear“ bekommt ein voll umrahmtes Raster mit passenden Typen; ist der
`PowerBudget`-Test dann rot, werden die Prozentwerte der Rahmen gesenkt, nie die Grenze.

## 7. Etappen

Jede Etappe: Tests zuerst, `tools/check.ps1` grün, Commit (Logik und Szenen getrennt), Bericht,
**Stopp bis „weiter“**.

1. **Typen und Würfeln:** `FrameTypeDef`/`FrameTypeConfig` mit Validierung, Würfeln beim Herstellen
   im Juwelier (RNG von außen), Spielstand mit Migration. Im Spiel noch nichts zu sehen außer dem Typ
   in der Meldung nach dem Herstellen.
2. **Umrandung im Raster:** Platzierungsregeln im aktiven Raster (keine belegten Felder, Flächen ohne
   Überlappung, ganz im Raster), Bestand beim Laden. Sichtbar: Items lassen sich auf die alten
   Rahmenfelder legen; die Optik der Rahmen ist noch die alte.
3. **Wirkung:** Bonus nach Typ, volle Fläche, voll umrahmtes Raster; Endwerte und Infokasten der
   Items.
4. **Ansicht und Bedienung:** Umrandung, Griff, Ziehen und Klicken, Vorschau, Statuszeile.
5. **Juwelier und Regeln-Fenster:** Chancen im Rezept, Ergebnis, Regeln-Seite, Patchnotes.
6. **Balancing:** Referenzfigur mit Rahmen, Budget-Test, NOTES.

## 8. Offene Punkte (Empfehlung jeweils zuerst)

- **A Lager und Taschen:** Rahmen belegen dort weiter ihre ganze Form wie heute (einfach, Lager ist
  nur Ablage) – oder nur ihre Bonusfläche.
- **B Alte Rahmen ohne Typ:** bekommen beim Laden einen gewürfelten Typ (fester Zufall aus der
  Instanz-Nummer, also bei jedem Laden derselbe) – oder einen eigenen Typ „Alle Werte“ mit der
  alten Wirkung (+10 %, voll +20 % auf alle Werte), der nicht mehr hergestellt wird.
- **C Balancing:** Referenzfigur „Endgear“ bekommt Rahmen wie in Kapitel 6.
- **D Typ-Liste und Gewichte** wie in 3.2 (Namen, Paare, Gewichte frei änderbar in der Config).
