# PRD – Karten, Builds und Entwicklungen im Dungeon

**Projekt:** TheEndboss – Godot 4.7.2 (GDScript)
**Bereich:** Level-up-Karten im Dungeon (Pool, Auswahl, Seltenheiten), Zusatz-Fähigkeiten, Start-Zauber, Wegmarken, Regeln-Fenster, Enzyklopädie
**Stand:** 08.12.2026 · Version 1.1 (Entscheidungen vom 08.12. eingetragen; Etappen in Phase A und B) · Entwurf von Claude Code nach dem Gespräch mit Daniel (07./08.12.2026)
**Gilt zusammen mit:** `CLAUDE.md` im Spielordner (Regeln 1–14), `PRD_Faehigkeiten_Upgrades_Seltenheit.md`, `PRD_Faehigkeiten_Wandlung.md`, `PRD_Elemente_Zustaende.md`, `PRD_Talentbaeume_Zauber.md`, `PRD_Feuerball_Talentbaum.md`, `PRD_Staebe_Runen_Passivbaum.md`, `PRD_Freischaltungen.md`. Bei Abweichungen gilt der Code.

> **Pfade:** Code liegt unter `res://src/...`. Namen und Pfade hier sind Vorschläge. Bestehende Strukturen erweitern, Abweichungen im Etappen-Bericht nennen. **Alle Zahlen sind Startwerte**; das Balancing kommt nach Daniels Tests.

---

## 1. Anlass

Daniel (07.12.2026): Ausrüstung, Zauber, Talente und Berufungen sind umgebaut, die Karten im Dungeon aber noch sehr feuerlastig (Feuermantel, Feuerwelle, Meteorschauer). Die Auswahl soll dynamischer werden, zu allen Zaubern passen (Kettenblitz, Auren, Frost, später Arkan) und Karten für den gewählten Zauber bieten (mehr Projektile, mehr Blitzschaden, Wandelschaden). Dazu: Werte-Karten (Krit, Krit-Schaden, mehr Schaden) sinnvoll einordnen, Erfahrung als Karte mit spürbarem Bonus, alle 10 Level eine Sonderauswahl zur Spezialisierung, und der Start-Zauber soll eigene Karten bekommen und sich bei 5 und 10 Wahlen entwickeln.

### 1.1 Befund im Code (07.12.2026)

- `dungeon_abilities.tres` hat 64 Karten. Allgemeine Karten tragen Feuernamen (Glühende Macht, Weite Flammen, Glutherz, Funkenseelen, Phönixasche).
- Neue Fähigkeiten im Lauf gibt es nur in Feuer: Feuerwelle, Flammenmantel, Meteorschauer, ihre 9 Wandlungen und die Verschmelzungen Feuersturm, Glutbeben, Weltenbrand, Ewige Glut. Auch ein Lauf mit Kettenblitz bekommt nur sie angeboten.
- Karten für einen bestimmten Start-Zauber sind fast nur die Meisterkarten (selten, an den Talentbaum gebunden). Dazu `fireball_base_damage_boost` (Geltung `START_SPELL`).
- `AbilityTag` kennt Projektil, Fläche, Feuer, Aura, Bewegung, Frost, Blitz, Kette, Kanal, Begleiter, Falle. Nur „Weite Flammen“ nutzt `required_tags`.
- Die Kartenauswahl liest die **festen** Tags der Fähigkeits-Configs. Eine Wechsel-Rune ändert das Element der Treffer, nicht die Tags, nach denen Karten gezogen werden.
- `DamageBonusEffect` kann schon nach Tags filtern. Alle Schadens-, Krit- und Krit-Schaden-Boni sind **additiv** (ein Topf).
- `UpgradePoolConfig.choices_per_level_up` ist **4**.
- Der Aufsammelradius (`PickupRadiusEffect`) steht nicht mehr im Karten-Pool, aber noch im Passivbaum (`passive_tree.tres`).
- Die Runenmine hat kein Element (Tags Projektil, Fläche, Falle).
- Jeder Talentbaum hat auf Rang 4 eine **Formwahl**, die den Zauber umbaut (z. B. Sonnenfeuer, Donnerkeil, Implosion). Daraus folgt die Regel in Abschnitt 9.1.

## 2. Entscheidungen (Daniel, 07./08.12.2026)

| Frage | Entscheidung |
| --- | --- |
| Grundidee | Karten richten sich nach Tags und Element des Builds, nicht nach einzelnen Fähigkeiten. Neue Zauber bekommen die meisten Karten automatisch. |
| Werte-Karten | Bleiben, aufgeteilt in drei Ebenen (allgemein, gezielt, bedingt), dazu ein multiplikativer Topf „mehr Schaden“. |
| Aufsammelradius | Wird gestrichen, auch im Passivbaum. |
| Erfahrung | Eigene Karten mit spürbarem Bonus (Abschnitt 6). Wie EXP im Lauf und Passivpunkte zusammenhängen, wird **später** entschieden. |
| Wegmarken | Alle 10 Level eine Sonderauswahl, **zusätzlich** zum normalen Level-up. |
| Freischaltung der Wegmarken-Optionen | Über **Meilensteine**. |
| Typisches Lauf-Level | Unbekannt, Daniel testet. Bis dahin feste Wegmarken (siehe unten). |
| Start-Zauber | Bekommt eigene Karten. 5 Wahlen = Entwicklung, 10 Wahlen = Vollendung oder Verschmelzung. Die frühere Entscheidung „Feuerball bekommt keine Wandlung“ (`PRD_Faehigkeiten_Wandlung.md`, Abschnitt 2) ist damit aufgehoben. |
| Ablehnen einer Entwicklung | Wie bei den Wandlungen: für den Lauf weg. |
| Talentbaum | Muss sich sauber mit den Entwicklungen kombinieren: **Talent = Gestalt, Entwicklung = Träger** (Abschnitt 9.1). |
| Vierte Entwicklung über den Talentbaum | Erst einmal nicht. |
| Runenmine ohne Element (08.12.) | Feuer. Mit Wechsel-Rune deren Element. |
| Ersatz für den Aufsammelradius-Knoten (08.12.) | +5 % Lauftempo an derselben Stelle. |
| Wandlungen je Element (08.12.) | Eigene Namen für Frost und Blitz (Abschnitt 11). |
| Wegmarken (08.12.) | Fest auf Level 10, 20, 30, 40, 50 (Startwert, in der Config). |
| Gleichzeitig aktive Fähigkeiten (08.12.) | 4 reichen sicher, eventuell später 3. |
| Reihenfolge (08.12.) | Erst alles für **zwei Zauber** (Feuerball und Kettenblitz) bauen, dann testet Daniel; danach die übrigen fünf (Abschnitt 14). |

## 3. Ziele und Umfang

**Ziele:**
1. Jeder Start-Zauber und jedes Element bekommt eine passende, abwechslungsreiche Auswahl.
2. Ein neuer Zauber braucht nur Tags, Kennwerte, Element und seine eigenen Karten (Zauberkarten, Entwicklungen, Meisterkarten); alles andere greift automatisch.
3. Builds werden im Lauf klarer (Resonanz, Pfade), ohne festzulaufen.

**In Scope:** Abschnitte 4 bis 12.
**Out of Scope:** Zusammenhang von Bonus-EXP und Charakter-Level (offener Punkt 1), Arkan als Element (nur vorbereitet), Bossarena (Karten gibt es nur im Dungeon), neue Gegner.

---

## 4. Grundlagen (Technik, keine Karten)

### 4.1 Kennwerte je Zauber

Jeder Zauber meldet einheitliche Kennwerte, die Karten verändern können, statt dass jede Karte ihre Fähigkeit kennt:

| Kennwert (`AbilityStatKey`) | Bedeutung | Zauber heute |
| --- | --- | --- |
| `PROJECTILE_COUNT` | Geschosse je Wurf | Feuerball, Frostlanze |
| `PIERCE` | Durchschlag | Feuerball, Frostlanze |
| `CHAIN_JUMPS` | Sprünge | Kettenblitz |
| `CHAIN_RANGE` | Sprungweite | Kettenblitz |
| `AREA_RADIUS` | Fläche, Aura, Explosion | Pulsschlag, Mantel, Welle, Schauer, Runenmine |
| `TICK_RATE` | Takt von Aura und Kanal | Mantel, Glutstrahl |
| `DURATION` | Dauer von Aura, Falle, Pfütze | Runenmine, Mantel |
| `COMPANION_COUNT` | Begleiter | Glutgeister |
| `TRAP_COUNT` | gleichzeitige Fallen | Runenmine |
| `TRAVEL_SPEED` | Flugtempo | Feuerball, Frostlanze |
| `STATUS_POTENCY` | Stärke des Zustands | alle mit Element |

Die vorhandenen Formklassen in `src/domain/combat/` (`ChainShape`, `BeamShape`, `CompanionShape` …) bekommen die Kennwerte als gemeinsame Schnittstelle. Hat ein Zauber einen Kennwert nicht, wirkt eine Karte darauf nicht und wird ihm nicht angeboten (Abschnitt 4.3).

### 4.2 Wirksame Tags

Neue reine Funktion (`EffectiveTags.of(...)`, Domain): Tags einer Fähigkeit **im Lauf**, aus den Config-Tags plus

- dem Element der Wechsel-Rune (ersetzt das Element-Tag),
- Wandlungen und Entwicklungen, die ein Tag hinzufügen (in ihrer Config, z. B. Glutturm fügt Begleiter nicht hinzu, Feuerkranz fügt nichts hinzu),
- Wandelkarten (Abschnitt 8.2): Das zweite Element zählt als zusätzliches Element-Tag **nur für die Kartenauswahl** (Reaktionen).

Die Kartenauswahl, `required_tags` und alle Tag-Filter von Effekten lesen nur noch die wirksamen Tags.

### 4.3 Voraussetzungen einer Karte

`AbilityUpgradeOption` bekommt zusätzlich zu `required_tags` (mindestens ein Tag passt):

- `required_all_tags` – alle diese Tags müssen bei einer aktiven Fähigkeit vorkommen,
- `excluded_tags` – keine aktive Fähigkeit darf eines davon haben,
- `required_stat_keys` – mindestens eine aktive Fähigkeit hat diesen Kennwert,
- `required_element_count` – mindestens so viele verschiedene Elemente im Build (Reaktionen: 2).

### 4.4 Namen je Element

Karten mit Element-Bezug bekommen eine Textvorlage, z. B. `label_template = "{element_adjective} Macht"`. Die Wörter stehen je Element in der `ElementInfoConfig`:

| Element | `element_adjective` | `element_area` | Ohne Element |
| --- | --- | --- | --- |
| Feuer | Glühende | Weite Flammen | |
| Frost | Eisige | Weiter Frost | |
| Blitz | Geladene | Weites Feld | |
| ohne | wie Feuer | wie Feuer | Runenmine ohne Wechsel-Rune gilt als Feuer |

Maßgeblich ist das Element des Start-Zaubers (wirksame Tags). `validate()` prüft, dass jedes Element alle Wörter hat. Für Arkan reicht später ein neuer Eintrag.

### 4.5 Plätze in der Auswahl

Bei 4 Karten je Level-up:

| Platz | Inhalt |
| --- | --- |
| 1 | Zauberplatz: Zauberkarte (Abschnitt 9.2) oder Tag-Karte des Start-Zaubers (Abschnitt 7) |
| 2 | Elementplatz: Element-Karte (Abschnitt 8), gezielte oder bedingte Werte seines Elements |
| 3, 4 | frei: alle ziehbaren Karten (Gewichte aus 4.6) |

Ist für einen Platz nichts ziehbar, wird er frei gezogen. Relikte, die mehr Karten geben (Seherauge), fügen freie Plätze hinzu. Die Regel „nie zwei Karten derselben Familie“ (`stat_family`) gilt über alle Plätze.

### 4.6 Resonanz und Verteilung

- **Resonanz:** Das Gewicht einer Karte steigt je Tag, das sie mit dem Build teilt und das der Spieler schon gewählt hat: `weight × (1 + resonance_per_match × Treffer)`, höchstens `resonance_max_factor`. Startwerte: `resonance_per_match = 0,25`, `resonance_max_factor = 2,0`. „Gewählt“ heißt: eine Karte mit diesem Tag in `required_tags`/`required_all_tags` wurde genommen.
- **Verteilung der freien Plätze** (Startwerte, `UpgradePoolConfig`): 40 % allgemeine Werte (Ebene 1), 30 % gezielte und bedingte Werte (Ebenen 2 und 3), 30 % neue Fähigkeiten und Mechanik-Karten. Ersatzkarten wie bisher nur, wenn nichts anderes ziehbar ist.
- Pfade (Abschnitt 10.2) verstärken die Resonanz ihrer Tags und nehmen fremde Karten aus dem Pool.

### 4.7 Zwei Töpfe für Schaden

- **„erhöht“** (additiv, wie heute): alle `DamageBonusEffect`, einmal summiert.
- **„mehr“** (multiplikativ, neu): `MoreDamageEffect`; jeder Bonus wird einzeln multipliziert. Nur epische und legendäre Karten, Pfade, Schlüsselsteine und Pakte.
- Kartentext nennt den Topf ausdrücklich: „+10 % **erhöhter** Schaden“ / „20 % **mehr** Schaden“. Das Regeln-Fenster erklärt den Unterschied.
- `UpgradeLimits` bekommt eine Obergrenze für den Mehr-Topf (`max_more_damage_factor`, Startwert 3,0).

### 4.8 Gestrichen: Aufsammelradius

- `PickupRadiusEffect` raus aus `passive_tree.tres`; der Knoten wird zu **+5 % Lauftempo** (gleiche Stelle). Der Effekt selbst bleibt, solange ihn Relikte oder Tests brauchen; sonst entfernen.
- Save-Migration: Ist der Knoten gewählt, bleibt der Punkt beim Ersatzknoten (gleiche Knoten-ID, neue Wirkung).

---

## 5. Werte-Karten

### 5.1 Ebene 1 – allgemein (gibt es schon)

Bleiben mit ihren Werten. Neu sind nur die Namen je Element (4.4).

| Familie | Wirkung | Normal / Selten / Episch / Legendär |
| --- | --- | --- |
| Glühende / Eisige / Geladene Macht | erhöhter Schaden | 2 / 5 / 9 / 20 % |
| Scharfes Auge | Krit-Chance | 3 / 5 / 8 / 15 Punkte |
| Tödliche Wucht | Krit-Schaden | 10 / 15 / 25 / 40 Punkte |
| Weite Flammen / Weiter Frost / Weites Feld | Fläche (Aura, Fläche) | 2 / 5 / 9 / 20 % |
| Schnelle Füße | Lauftempo | 2 / 5 / 9 / 20 % |
| Schnellzauber | Abklingzeit | 10 %, höchstens 5 Wahlen |
| Grundschaden erhöhen | Grundschaden des Start-Zaubers | +0,5, höchstens 2 Wahlen |
| Glutherz, Verschnaufpause, Funkenseelen, Phönixasche | Überleben | unverändert |

### 5.2 Ebene 2 – gezielt (neu)

Nur für ein Tag oder Element, dafür etwa doppelt so stark wie Ebene 1. Erscheint nur, wenn der Build das Tag hat (`required_tags`). Bekommt die Resonanz.

| Familie | Gilt für | Normal / Selten / Episch / Legendär |
| --- | --- | --- |
| Feuerkraft / Frostkraft / Sturmkraft | erhöhter Schaden eines Elements | 4 / 10 / 18 / 35 % |
| Geschosswucht | erhöhter Projektilschaden | 4 / 10 / 18 / 35 % |
| Kettenstärke | erhöhter Kettenschaden | 4 / 10 / 18 / 35 % |
| Aurenglut | erhöhter Aura-Schaden | 4 / 10 / 18 / 35 % |
| Geisterkraft | erhöhter Begleiterschaden | 4 / 10 / 18 / 35 % |
| Fallenkunde | erhöhter Fallenschaden | 4 / 10 / 18 / 35 % |
| Strahlkraft | erhöhter Kanalschaden | 4 / 10 / 18 / 35 % |
| Präzise Geschosse / Präzise Ketten / Präzise Fallen | Krit-Chance je Tag | 6 / 10 / 16 Punkte (ohne Legendär) |
| Glutfokus | Krit-Schaden für Kanal | 20 / 30 / 50 Punkte |
| Zweitruf | Abklingzeit nur für Zusatz-Fähigkeiten | 15 %, höchstens 4 Wahlen |
| Ausdauer | Dauer von Aura, Falle, Zuständen | 10 / 20 / 35 % |
| Taktwerk | Takttempo von Aura und Kanal | 8 / 15 / 25 % |
| Flugwind | Flugtempo von Projektilen | 10 / 20 / 35 % |

### 5.3 Ebene 3 – bedingt (neu)

| Karte | Seltenheit | Wirkung | Voraussetzung |
| --- | --- | --- | --- |
| Spannungsspitze | Selten | +15 Punkte Krit-Chance gegen Geschockte | Blitz |
| Sprödbruch | Selten | +50 Punkte Krit-Schaden gegen Eingefrorene | Frost |
| Schwelbrand | Selten | +20 % erhöhter Schaden gegen Brennende | Feuer |
| Funkenzünder | Episch | Kritische Treffer legen den Zustand doppelt so stark auf | ein Element |
| Hinrichtung | Selten | +30 % erhöhter Schaden gegen Gegner unter 30 % Leben | – |
| Auftakt | Episch | Der erste Treffer auf jeden Gegner ist kritisch | – |
| Lebensfunke | Selten | Lebensraub doppelt bei kritischen Treffern | – |

### 5.4 Mehr-Schaden (neu, multiplikativ)

| Karte | Seltenheit | Wirkung | Preis |
| --- | --- | --- | --- |
| Engführung | Episch | 30 % mehr Schaden | ein Geschoss bzw. ein Begleiter bzw. eine Falle weniger (mindestens 1); nur mit solchen Kennwerten |
| Gläserne Macht | Legendär | 40 % mehr Schaden | 20 % weniger maximales Leben |
| Reinheit | Episch | 25 % mehr Schaden | nur, solange alle aktiven Fähigkeiten dasselbe Element haben (`excluded_tags` sinngemäß: kein zweites Element) |

---

## 6. Erfahrungs-Karten (neu)

Jede EXP-Karte tut etwas Spürbares. **Bonus-EXP zählt vorerst wie normale EXP**; ob sie über das Charakter-Level auch Passivpunkte bringen soll, entscheidet Daniel später (offener Punkt 1). Diese Karten kommen deshalb in die letzte Etappe.

| Karte | Seltenheit | Wirkung | Grenzen |
| --- | --- | --- | --- |
| Wissbegier | Normal | +15 % EXP; ab jetzt eine Karte mehr je Level-up (4 → 5) | 1 Wahl, `max_choices` beachten |
| Aufstiegswelle | Selten | Jedes Level-up löst eine Druckwelle im Element des Start-Zaubers aus (Umkreis 220, 300 % des Grundschadens) und heilt 10 % des Lebens | 1 Wahl |
| Gelehrter | Selten | +10 % EXP; jedes weitere Level-up im Lauf gibt dauerhaft +1 % erhöhten Schaden | 1 Wahl |
| Überschwang | Episch | EXP über das Level-up hinaus wird zu einem Schub: +1 % erhöhter Schaden je 10 % des Überschusses, 10 s | 1 Wahl |
| Seelenlese | Episch | Elite und Schatzgoblin geben dreifache EXP | 1 Wahl |
| Wettlauf | Episch | +40 % EXP; EXP-Kugeln verschwinden nach 6 s | 1 Wahl |
| Erleuchtung | Legendär | Die nächsten 3 Level-ups bieten je eine Karte eine Seltenheit höher an (Legendär bleibt Legendär) | 1 Wahl |
| Erfahrung (Ersatzkarte, umgebaut) | Normal | Sofort 50 EXP und +2 % erhöhter Schaden | unbegrenzt, wie bisher nur als Ersatz |

---

## 7. Mechanik-Karten je Tag (neu)

Regel gegen Dopplung mit Runen: Gibt es eine Rune mit derselben Mechanik (Abpraller, Durchbohren, Zielsuche, Sog, Kettenzündung …), gibt die Karte die Mechanik **schwächer** und wirkt **doppelt**, wenn die Rune im Stab steckt. Die Namen sind eigene (Abschnitt 12).

| Tag | Karte | Seltenheit | Wirkung (Stufe 1, höchstens Wahlen) |
| --- | --- | --- | --- |
| Projektil | Mehrfachschuss | Selten | +1 Geschoss (nur wo `PROJECTILE_COUNT`), 2 Wahlen. Ersetzt `can_receive_extra_projectiles`. |
| Projektil | Bohrschuss | Normal | +1 Durchschlag, 3 Wahlen |
| Projektil | Prellschuss | Selten | Geschosse prallen einmal ab (mit Rune Abpraller: zweimal), 1 Wahl |
| Projektil | Spürsinn | Selten | Geschosse lenken leicht zum nächsten Gegner (mit Rune Zielsuche: stark), 1 Wahl |
| Projektil | Prallsplitter | Episch | Beim Aufprall 3 Splitter mit je 25 %, 1 Wahl |
| Kette | Weiterleitung | Normal | +1 Sprung, 3 Wahlen |
| Kette | Fernsprung | Normal | +20 % Sprungweite, 3 Wahlen |
| Kette | Gabelung | Episch | Der erste Sprung teilt sich in zwei, 1 Wahl |
| Kette | Kettenwucht | Selten | Jeder Sprung +6 % erhöhter Schaden statt Abzug, 1 Wahl |
| Kette | Rückkopplung | Selten | Der letzte Sprung springt zu dir zurück und heilt 0,5 % des Lebens je getroffenem Gegner, 1 Wahl |
| Aura | Zweite Schicht | Episch | Ein zweiter Ring außen mit 50 % Schaden, 1 Wahl |
| Aura | Vergeltung | Selten | Trifft dich ein Gegner, entlädt die Aura sofort einen Takt (höchstens 1 je Sekunde), 1 Wahl |
| Aura | Zähe Luft | Normal | Gegner in der Aura 15 % langsamer, 2 Wahlen |
| Fläche | Bebenecho | Selten | Flächentreffer wiederholen sich nach 0,5 s mit 30 %, 1 Wahl |
| Fläche | Wirbelsog | Selten | Flächentreffer ziehen Gegner 30 px zur Mitte (mit Rune Sog: 60 px), 1 Wahl |
| Kanal | Aufladung | Selten | Je 0,5 s am selben Ziel +5 % erhöhter Schaden, höchstens +40 %, 1 Wahl |
| Kanal | Breiter Strahl | Normal | +30 % Breite, 2 Wahlen |
| Kanal | Strahlteilung | Episch | Bei Tod des Ziels teilt sich der Strahl kurz auf 2 Gegner, 1 Wahl |
| Begleiter | Verstärkung | Selten | +1 Begleiter, 2 Wahlen |
| Begleiter | Elementerbe | Selten | Begleiter legen den Zustand des Start-Zaubers mit +25 % auf, 1 Wahl |
| Begleiter | Glutzerfall | Selten | Begleiter explodieren beim Erlöschen (Umkreis 60, 80 %), 1 Wahl |
| Falle | Fallenvorrat | Normal | +1 gleichzeitige Falle, 3 Wahlen |
| Falle | Funkenstrecke | Selten | Zündet eine Falle, zünden Fallen im Umkreis 80 mit (mit Rune Kettenzündung: Umkreis 140), 1 Wahl |
| Falle + Bewegung | Minenleger | Episch | Jeder Blink legt eine Falle am Startpunkt, 1 Wahl |

Mehrfachschuss gilt für alle Projektil-Zauber; die Feuerball-Ausnahme (`can_receive_extra_projectiles`) entfällt. Obergrenzen der Talentbäume (z. B. 15 Lanzen je Wurf) bleiben.

## 8. Element-Karten, Reaktionen, Wandel (neu)

### 8.1 Element-Karten

| Element | Karte | Seltenheit | Wirkung |
| --- | --- | --- | --- |
| Feuer | Langer Brand | Normal | Brand +1 s, 3 Wahlen |
| Feuer | Flugfeuer | Selten | Stirbt ein Brennender, springt sein Brand auf 2 Gegner im Umkreis 100 über |
| Feuer | Aschenexplosion | Episch | Stirbt ein Gegner am Brand, explodiert er (Umkreis 70, 150 % des Brand-Takts × 10) |
| Frost | Klirrende Kälte | Normal | +15 % Kälteaufbau, 3 Wahlen |
| Frost | Tiefschlaf | Selten | Einfrieren hält 0,5 s länger, 2 Wahlen |
| Frost | Splittertod | Episch | Eingefrorene zersplittern beim Tod: Scherben mit 40 % des tödlichen Treffers auf 3 Gegner |
| Frost | Frostbiss | Selten | Eingefrorene nehmen 20 % erhöhten Schaden |
| Blitz | Starkstrom | Normal | +15 % Schockstärke, 3 Wahlen |
| Blitz | Kurzschluss | Episch | Stirbt ein Geschockter, entlädt er einen Blitz auf 2 Gegner (60 % des tödlichen Treffers) |
| Blitz | Stromfluss | Selten | Schock springt beim Auflegen auf 1 Gegner im Umkreis 80 über (halbe Stärke) |

Abgleich mit Talenten: Splittertod und Kurzschluss sind keine Talente des Frostlanzen- bzw. Kettenblitz-Baums (Splitterkette verlangt einen Treffer der Lanze, Eisgeburt eine Lanze aus dem Toten). Sie gelten für jede Quelle des Elements.

### 8.2 Reaktionen (legendär)

Nur mit zwei Elementen im Build (`required_element_count = 2`): Wechsel-Rune, Zusatz-Fähigkeit eines anderen Elements, Wandelkarte oder Schlüsselstein Zauberbund.

| Karte | Elemente | Wirkung |
| --- | --- | --- |
| Thermoschock | Feuer + Frost | Ein Feuertreffer auf einen Eingefrorenen zerschmettert ihn: Flächenschaden (Umkreis 90, 200 % des Treffers); das Einfrieren endet |
| Plasma | Feuer + Blitz | Schock trägt den Brand weiter: Wer einen Geschockten berührt (Umkreis 40), fängt Feuer |
| Supraleiter | Frost + Blitz | Ketten springen zwischen Eingefrorenen ohne Reichweitenlimit und ohne Abzug |

### 8.3 Wandelkarten (episch, höchstens eine je Lauf)

Für den Rest des Laufs werden 40 % des Schadens des Start-Zaubers zum anderen Element; die Treffer legen beide Zustände (den zweiten mit 40 % Stärke). Das zweite Element zählt für die Kartenauswahl (4.2).

| Karte | Von → Nach |
| --- | --- |
| Kalte Glut | Feuer → Frost |
| Glühender Draht | Feuer → Blitz |
| Tauwetter | Frost → Feuer |
| Frostfunke | Frost → Blitz |
| Brennender Sturm | Blitz → Feuer |
| Eisiges Feuer | Blitz → Frost |

---

## 9. Start-Zauber: Zauberrang, Entwicklung, Vollendung

### 9.1 Regel: Talent = Gestalt, Entwicklung = Träger

- **Talentbaum = Gestalt.** Er legt fest, *was ein Wurf ist* (Formwahl auf Rang 4, Vertiefung, Meisterkarte). Dauerhaft am Account.
- **Entwicklung = Träger.** Sie legt fest, *wer, wann oder wo geworfen wird*. Nur im Lauf.
- **Jeder Wurf eines Trägers hat die volle Talent-Gestalt.** Eine Entwicklung ändert nie Größe, Form oder Trefferwirkung eines einzelnen Wurfs; sie erzeugt Würfe oder verlegt sie.
- **Drei Träger-Arten je Zauber:** **Quelle** (etwas anderes wirft mit), **Rhythmus** (wann und wie gebündelt), **Ort** (der Wurf entsteht woanders). Ein künftiger Zauber bekommt dieselben drei.

| Zusammenspiel | Regel |
| --- | --- |
| Wert-Talente (rund) | wirken auf jeden Wurf jedes Trägers |
| Talente mit „nur Haupt“ (Sturmlauf, Verankert, Eingegraben, Nachschub …) | nur auf deinen eigenen Wurf |
| Kills durch Träger-Würfe | tragen die `source_ability_id` des Zaubers, zählen für seinen Talentbaum |
| Meisterkarten | zählen zum Zauberrang |
| Zweitzauber und Auslöser | bekommen keine Entwicklung |
| Obergrenzen | Träger-Würfe zählen in die bestehenden Grenzen (15 Lanzen je Wurf, 3 Eiswände, 12 Geister …) |
| Talent-Rang 4 nicht erreicht | Die Entwicklung wirkt ohne Form |
| Zauberkarten (9.2) | nur Werte (rund); sie dürfen Werte von Talenten stapeln, aber keine Mechanik wiederholen |

### 9.2 Zauberrang und Zauberkarten

- Jeder Start-Zauber hat **4 Zauberkarten** (Geltung des Zaubers, z. B. `Scope.FIREBALL`), Seltenheit Normal, je höchstens 3 Wahlen. Jede Wahl und jede Stufe einer Meisterkarte erhöht den **Zauberrang** um 1.
- Die Fähigkeitsleiste zeigt den Rang als Punkte unter dem Zauber (5 kleine, ab Rang 5 ein Rahmen in Entwicklungsfarbe, ab Rang 10 Vollendungsfarbe).
- Zauberkarten stehen auf dem Zauberplatz (4.5); `fireball_base_damage_boost` wird zur Zauberkarte „Großes Kaliber“ (Geltung `START_SPELL` entfällt).

| Zauber | Zauberkarten (Stufe 1, jede Stufe gleich) |
| --- | --- |
| Feuerball | **Großes Kaliber** +12 % erhöhter Schaden · **Zwillingsschuss** +1 Feuerball · **Hitzekern** +15 % Explosionsradius · **Eilfeuer** −8 % Abklingzeit |
| Kettenblitz | **Volle Ladung** +12 % erhöhter Schaden · **Zweig** +1 Startziel · **Funkenbogen** +15 % Sprungweite · **Blitzweg** +1 Sprung |
| Pulsschlag | **Pulswucht** +12 % erhöhter Schaden · **Pulsweite** +10 % Radius · **Pulstakt** −8 % Abklingzeit · **Pulsglut** +15 % Zustandsstärke |
| Frostlanze | **Eisspitze** +12 % erhöhter Schaden · **Doppellanze** +1 Lanze · **Kältehauch** +12 % Kälteaufbau · **Eisbohrer** +1 Durchschlag |
| Glutstrahl | **Strahlhitze** +12 % erhöhter Schaden · **Fernstrahl** +10 % Reichweite · **Vorglühen** +15 % schnelleres Aufheizen · **Strahlglut** +15 % Zustandsstärke |
| Glutgeister | **Glutbiss** +12 % erhöhter Schaden · **Geisterruf** +1 Geist · **Jagdtrieb** +10 % Tempo · **Glutleben** +15 % Lebensdauer |
| Runenmine | **Sprengkraft** +12 % erhöhter Schaden · **Runenvorrat** +1 Mine · **Scharfmachen** −15 % Zeit bis scharf · **Sprengradius** +10 % Radius |

### 9.3 Ablauf

| Zauberrang | Angebot |
| --- | --- |
| 5 | Das nächste Level-up bietet die **3 Entwicklungen** des Zaubers an (neue Seltenheit `EVOLUTION`, wie das Wandlungs-Angebot). Ablehnen: für den Lauf weg. |
| 10 | Das nächste Level-up bietet **die Vollendung** der gewählten Entwicklung **und** jede bereite **Verschmelzung des Start-Zaubers** an (eine Zusatz-Fähigkeit seines Elements auf Stufe 5, Tabelle 9.5). Entweder-oder; ohne Entwicklung nur die Verschmelzung. |

- Reihenfolge, wenn mehreres bereit ist: Wegmarke (eigenes Fenster, Abschnitt 10) → Verschmelzung/Vollendung des Start-Zaubers → Entwicklung → Wandlung einer Zusatz-Fähigkeit. Eins pro Level-up, wie in `PRD_Faehigkeiten_Wandlung.md` 3.3.
- Entwicklung, Vollendung und Verschmelzung des Start-Zaubers zählen nicht zu `max_legendary_per_run`.

### 9.4 Die Entwicklungen

Je Zelle: **Entwicklung (Rang 5)** → *Vollendung (Rang 10)*. Abgleich mit den Talenten in 12.2.

**Feuerball** (Formen: Sonnenfeuer, Splitterglut, Glutsamen)

| Quelle | Rhythmus | Ort |
| --- | --- | --- |
| **Feuerkranz:** 2 Glutkugeln kreisen um dich (Umkreis 70) und werfen bei jedem Wurf einen Feuerball mit 50 % mit, zum nächsten Gegner der Kugel. → *Sonnensystem:* 4 Kugeln, 70 %. | **Salvenfeuer:** Alle 3 s 5 Würfe in 0,6 s; insgesamt etwa 30 % mehr Würfe als ohne. → *Trommelfeuer:* 8 Würfe, jeder +6 % mehr Schaden als der davor. | **Himmelsfeuer:** Jeder dritte Wurf fällt zusätzlich von oben auf den Gegner mit dem meisten Leben in 450 px, mit 100 %. → *Feuerregen:* jeder Wurf. |

**Kettenblitz** (Formen: Wanderfunke, Donnerkeil, Gewitterwand)

| Quelle | Rhythmus | Ort |
| --- | --- | --- |
| **Blitzkugel:** Eine Kugel wandert langsam (60 px/s) zur größten Gegnergruppe. Jeder Wurf startet zusätzlich an ihr mit 60 %. → *Plasmakugeln:* 3 Kugeln. | **Dauerentladung:** Doppelt so oft, je 55 % Schaden. → *Sturmgewitter:* dreimal so oft, je 45 %, jeder Wurf an einem anderen Startziel. | **Leiterbahn:** Stirbt ein getroffener Gegner innerhalb von 3 s, startet aus ihm ein Kettenblitz mit 40 % (höchstens 3 je Sekunde). → *Kaskade:* Diese Ketten lösen selbst Leiterbahnen aus (höchstens 6 je Sekunde). |

**Pulsschlag** (Formen: Feuerwalze, Implosion, Zwillingspuls)

| Quelle | Rhythmus | Ort |
| --- | --- | --- |
| **Pulsstein:** Alle 5 s setzt du einen Stein (höchstens 3), der bei jedem Wurf mit 50 % mitpulst (Feuerwalze: in deine Laufrichtung). → *Steinkreis:* 5 Steine; stehst du im Kreis, 80 %. | **Schrittpuls:** Je 150 px gelaufen ein Puls; im Stand ein Grundtakt mit doppelter Abklingzeit. → *Marschtakt:* Ein Blink löst sofort 2 Pulse aus. | **Fernpuls:** Jeder zweite Wurf entsteht an der größten Gegnergruppe in 400 px statt bei dir. → *Pulsregen:* Jeder Wurf bei dir mit 100 % und an der Gruppe mit 60 %. |

**Frostlanze** (Formen: Eisspeer-Fächer, Gletscher, Frostkern)

| Quelle | Rhythmus | Ort |
| --- | --- | --- |
| **Eisspiegel:** Ein Spiegel schwebt neben dir und wirft jede Lanze aus seinem Winkel mit 50 % auf dasselbe Ziel. → *Spiegelsaal:* 3 Spiegel. | **Kältestau:** Lanzen werden gesammelt; alle 4 s fliegen alle (höchstens 6) auf verschiedene Ziele, je 110 %. → *Lanzenwall:* bis 12, je 130 %. | **Eisregen:** Jede dritte Lanze fällt zusätzlich von oben auf den Gegner mit der meisten Kälte. → *Blizzard:* jede Lanze. |

**Glutstrahl** (Formen: Prisma, Schweißbrenner, Leuchtfeuer)

| Quelle | Rhythmus | Ort |
| --- | --- | --- |
| **Glutturm:** Alle 6 s setzt du einen Turm (höchstens 2), der 5 s lang deinen Strahl mit 60 % auf ein eigenes Ziel wirft (eigene Hitze). → *Turmkette:* 3 Türme; die Linien zwischen ihnen machen je Takt 20 %. | **Hitzestöße:** 1 s an, 0,5 s aus; jeder Stoß beginnt mit voller Hitze. → *Dauerglut:* Stöße von 2 s, die Hitze bleibt in den Pausen. | **Glutsäule:** Alle 3 s bricht unter dem Ziel 1 s lang ein Strahl aus dem Boden (Leuchtfeuer: kreist um das Ziel). → *Säulenfeld:* 3 Säulen, die zu neuen Zielen wandern. |

**Glutgeister** (Formen: Geisterschwarm, Koloss, Irrlichter)

| Quelle | Rhythmus | Ort |
| --- | --- | --- |
| **Geisterhort:** Ein fester Hort an der Stelle des ersten Rufs ruft alle 5 s einen zusätzlichen Geist (höchstens 3, nicht in der Höchstzahl; Koloss: ein kleiner Koloss mit 1 Geist). → *Geisterburg:* 2 Horte, Geister am Hort +30 % erhöhter Schaden. | **Ansturm:** Alle Geister stoßen gleichzeitig im Takt mit +40 %, dazwischen kreisen sie. → *Sturmangriff:* Jeder dritte Ansturm trifft doppelt. | **Seelenbindung:** Ein Geist bindet sich an den Gegner mit dem meisten Leben (Elite zuerst) und stößt ihn doppelt so oft; stirbt der, springt die Bindung. → *Geisterketten:* 3 Bindungen. |

**Runenmine** (Formen: Springmine, Glyphenkreis, Zeitbombe)

| Quelle | Rhythmus | Ort |
| --- | --- | --- |
| **Runenträger:** Ein kleiner Golem läuft zur größten Gegnergruppe und legt dort jede zweite Mine. → *Pioniertrupp:* 2 Golems, jede Mine. | **Minenteppich:** Alle 5 s 4 Minen auf einmal in einer Linie in Laufrichtung; gleich viele Minen pro Zeit. → *Sperrgürtel:* zwei Linien links und rechts. | **Leichenrune:** Stirbt ein Gegner durch eine Mine, liegt an seiner Stelle eine neue scharfe Mine mit 50 % (höchstens 3 je Sekunde). → *Kettenfeld:* 80 %, und diese Minen lösen selbst Leichenrunen aus. |

### 9.5 Verschmelzungen des Start-Zaubers (Rang 10)

| Start-Zauber | mit (Stufe 5) | Verschmelzung | Wirkung |
| --- | --- | --- | --- |
| Feuerball | Welle | **Glutring** | Jede Welle wirft rundum 8 Feuerbälle mit Gestalt (je 60 %) |
| Kettenblitz | Mantel | **Gewitterkrone** | Jeder Takt des Mantels löst einen Kettenblitz mit Gestalt aus (50 %) |
| Pulsschlag | Welle | **Schockfront** | Jeder Puls schickt eine Welle in Laufrichtung |
| Frostlanze | Mantel | **Dornenmantel** | Jeder Takt des Mantels schießt eine Lanze mit Gestalt auf den kältesten Gegner |
| Glutstrahl | Mantel | **Sonnenkorona** | Jeder Takt des Mantels schickt kurze Strahlen (je 1 Takt) auf alle Gegner im Mantel |
| Glutgeister | Schauer | **Feuerdrachen** | Die Geister stürzen als Meteore ein (Einschlag mit Gestalt, Umkreis des Schauers) |
| Runenmine | Welle | **Minenwelle** | Die Welle legt alle 120 px eine Mine hinter sich ab |

Die Zusatz-Fähigkeit hat das Element des Start-Zaubers (Abschnitt 11). Die Verschmelzung ersetzt beide; die Zusatz-Fähigkeit ist danach nicht mehr aktiv und gibt ihren Platz frei.

---

## 10. Wegmarken alle 10 Level (neu)

### 10.1 Ablauf

- Auf Level 10, 20, 30 usw. öffnet sich **vor** dem normalen Level-up ein eigenes Fenster: eigener Rahmen, Zeitlupe, eigener Sound. Es zeigt 3 Optionen. Ablehnen ist nicht möglich (eine Option muss gewählt werden).
- Level 10: **Pfade**. Level 20: **Schlüsselsteine**. Ab Level 30: **Pakte**.
- Angeboten werden nur freigeschaltete Optionen, die zum Build passen (wirksame Tags). Sind es weniger als 3, füllt **Vielseitigkeit** auf (+10 % erhöhter Schaden, −5 % Abklingzeit).
- Wegmarken liegen fest auf Level 10, 20, 30, 40 und 50 (`WaypointConfig.levels`, Startwert); 40 und 50 bieten wieder Pakte. Nach Daniels Tests zum Lauf-Level wird die Liste angepasst.

### 10.2 Pfade (Level 10)

Ein Pfad gibt einen Dauerbonus, verdoppelt die Resonanz seiner Tags und nimmt Karten aus dem Pool, die keine seiner Tags und kein Element des Builds haben (allgemeine Werte bleiben).

| Pfad | Tags | Wirkung | Freischaltung (Meilenstein, Startwerte) |
| --- | --- | --- | --- |
| Sturmschütze | Projektil | +2 Geschosse, Geschosse prallen einmal ab | frei |
| Kettenmeister | Kette | Jeder Sprung +8 % erhöhter Schaden statt Abzug | 1.000 Kills mit dem Kettenblitz |
| Hüter | Aura | Im Stand doppelter Aura-Radius | Einen Lauf mit einem Mantel auf Stufe 5 beenden |
| Beschwörer | Begleiter, Falle | +2 Begleiter bzw. Fallen, sie übernehmen das Element | 500 Kills durch Begleiter oder Fallen |
| Glutseele | Feuer | Brand doppelt so stark; wer am Brand stirbt, explodiert klein | frei |
| Winterherz | Frost | Kälte doppelt so stark; Eingefrorene explodieren beim Tod in Kälte | 500 Kills an eingefrorenen Gegnern |
| Sturmseele | Blitz | Schock doppelt so stark; Geschockte entladen beim Tod einen kleinen Blitz | 500 Kills an geschockten Gegnern |

### 10.3 Schlüsselsteine (Level 20)

| Schlüsselstein | Voraussetzung | Wirkung | Freischaltung |
| --- | --- | --- | --- |
| Gewitterherz | Kette | Ketten springen unbegrenzt, verlieren aber 15 % je Sprung | Pfad Kettenmeister einmal gewählt |
| Permafrost | Frost | Eingefrorene bleiben bis zum Tod eingefroren (Elite halb so lang, Dungeon-Bosse nie) | Pfad Winterherz einmal gewählt |
| Avatar | – | Alle Zusatz-Fähigkeiten haben 30 % mehr Schaden | frei |
| Zauberbund | – | Ein zweiter Start-Zauber aus deinen Fertigkeits-Runen wird zusätzlich aktiv (mit 60 % Schaden, ohne Zauberrang) | Mit 3 verschiedenen Start-Zaubern je einen Lauf beendet |
| Kritischer Fokus | – | Keine Krits mehr; jeder Punkt Krit-Chance gibt 3 Punkte Krit-Schaden als mehr Schaden auf jeden Treffer | 10.000 kritische Treffer |

„Zauberbund“ heißt bewusst nicht „Zweitzauber“: Zweitzauber sind die an Runen gebundenen Zauber (`PRD_Zauber2_Ausloeser_Runenwoerter.md`).

### 10.4 Pakte (ab Level 30)

| Pakt | Wirkung |
| --- | --- |
| Opfer | Eine gewählte Karte mit allen Stufen aufgeben; eine andere wird auf ihre legendäre Seltenheit gehoben (gleiche Familie) |
| Erzwungene Verschmelzung | Zwei Zusatz-Fähigkeiten verschmelzen, auch wenn sie nicht auf Stufe 5 sind |
| Lebenspakt | 60 % mehr Schaden, Heilung halbiert |
| Krönung | Die Meisterkarte der gewählten Form des Start-Zaubers auf Stufe 2, ohne Talent-Rang 7 |

Pakte sind frei; jeder Pakt höchstens einmal je Lauf.

### 10.5 Meilensteine

- Neue Config `WaypointUnlockConfig` mit je Option einer Bedingung (`UnlockConditionDef`: Kills je Quelle, Kills an Zustand, beendete Läufe mit Bedingung, Krit-Zähler). Die Zähler kommen aus `AccountStats` und der Kill-Zählung je Zauber (Talentbäume).
- Fehlende Zähler (Kills an Eingefrorenen/Geschockten, Krits, Pfad gewählt) werden in `AccountStats` ergänzt, mit Schema-Version und Migration.
- Freischaltung zeigt einen Hinweis wie bei Dungeons (`DungeonUnlockHint` als Vorbild); die Enzyklopädie listet gesperrte Optionen mit Bedingung.

---

## 11. Zusatz-Fähigkeiten: Form mal Element

Mantel, Welle und Schauer werden zu **Formen**; ihr Element kommt vom Start-Zauber (wirksame Tags; ohne Element, also Runenmine ohne Wechsel-Rune: Feuer).

| Form | Feuer (gibt es) | Frost (neu) | Blitz (neu) |
| --- | --- | --- | --- |
| Mantel (Aura) | Flammenmantel | Eismantel: Kälte statt Brand | Statikfeld: Schock statt Brand |
| Welle (Fläche) | Feuerwelle | Eiswelle | Donnerwelle |
| Schauer | Meteorschauer | Hagelsturm | Gewitterwolke |

| Verschmelzung | Feuer | Frost | Blitz |
| --- | --- | --- | --- |
| Mantel + Welle | Feuersturm | Eissturm | Gewittersturm |
| Schauer + Welle | Glutbeben | Gletscherbeben | Donnerbeben |
| Sturm + Schauer | Weltenbrand | Weltenwinter | Weltengewitter |
| Phönixasche + Glutherz | Ewige Glut (elementunabhängig) | | |

- Mechanik, Stufen und Werte bleiben je Form gleich; es wechseln Element der Treffer, Zustand, Name, Optik (`ElementLook`) und Kartenbild.
- Die 9 Wandlungen behalten ihre Mechanik und bekommen je Element einen eigenen Namen (geprüft wie in 12.1):

| Form | Feuer (gibt es) | Frost | Blitz |
| --- | --- | --- | --- |
| Mantel | Aufheizen | Erstarren | Aufladen |
| Mantel | Leichenzünder | Leichenfrost | Leichenfunke |
| Mantel | Glutpanzer | Frostpanzer | Blitzpanzer |
| Welle | Druckwelle | Frostschub | Donnerstoß |
| Welle | Nachhall | Eisecho | Donnerhall |
| Welle | Herzschlag | Frostpuls | Stromstoß |
| Schauer | Weltenbrecher | Eisbrocken | Himmelsspeer |
| Schauer | Sternenregen | Graupelschauer | Blitzregen |
| Schauer | Glutkrater | Frostkrater | Spannungsfeld |
- Technik: `FormElementVariantDef` je Form und Element (Name, Beschreibung, Look, Kartenbild). Die IDs der Optionen bleiben (`fire_wave`, `flame_cloak`, `unlock_meteor_shower`), damit Saves, Zähler und Verschmelzungen weiter stimmen; nur die Anzeige wechselt.
- `Scope.FIREWAVE` usw. bleiben; die Tags der Formen-Configs verlieren `FIRE` und bekommen das Element zur Laufzeit.

---

## 12. Namen und Dopplungs-Prüfung

### 12.1 Namen

Geprüft am 08.12.2026 gegen alle `display_name`, `label`, `notable_name`, `name` in `src/**/*.tres` (595 Namen: Karten, Talente, Runen, Runenwörter, Berufungen, Passivbaum, Stab-Eigenschaften, Rahmen, Verderbnis). Ersetzt wurden:

| Erster Vorschlag | Vergeben in | Neuer Name |
| --- | --- | --- |
| Abpraller | Rune | Prellschuss |
| Zielsuche | Rune | Spürsinn |
| Durchbohren | Rune | Eisbohrer (Zauberkarte) |
| Sog, Strudel, Mahlstrom | Rune, Runenwort | Wirbelsog |
| Schnellfeuer | Rune | Eilfeuer |
| Kettenzündung | Rune | Funkenstrecke |
| Überladung | Rune | Kurzschluss |
| Opferglut | Rune | Glutzerfall |
| Erstschlag | Verderbnis-Bonus | Auftakt |
| Feuerring | Rune | Glutring |
| Fokus | Passivbaum | Engführung |
| Glaskanone | Passivbaum | Gläserne Macht |
| Taktgeber | Passivbaum | Taktwerk |
| Frostmantel | Berufung | Eismantel |
| Funkenflug | Berufung | Flugfeuer |
| Zündfunke | Berufung | Funkenzünder |
| Überfluss | Berufung | Überschwang |
| Kugelblitz | Runenwort | Blitzkugel |
| Salve | Stab-Eigenschaft | Zwillingsschuss |
| Seelenernte | Stab-Eigenschaft | Seelenlese |
| Weite, Wucht | Rahmen, Passivbaum | Pulsweite, Pulswucht |
| Aufheizen | Mantel-Wandlung | Vorglühen |
| Hochspannung, Weitsprung, Leitfähig | Kettenblitz-Talente | Spannungsspitze, Fernsprung, Stromfluss |
| Brennpunkt, Rückenwind | Feuerball-Talente | Glutfokus, Flugwind |
| Nachbeben | Runenmine-Talent | Bebenecho |
| Blutdurst, Blutpakt | Passivbaum, Runen | Lebensfunke, Lebenspakt |
| Rudelkraft | ähnlich Rune Rudel | Geisterkraft |

Neuer Test `test_unique_display_names.gd`: Alle Namen aus Karten, Talenten, Runen, Runenwörtern, Berufungen, Passivbaum und Stab-Eigenschaften sind eindeutig (Ausnahmen in einer Liste, z. B. gleiche Familie in mehreren Seltenheiten).

### 12.2 Entwicklungen gegen Talente

Die erste Fassung der Entwicklungen (Chat 07.12.) doppelte Talent-Formen und ist ersetzt:

| Verworfen | Dopplung mit | Ersetzt durch |
| --- | --- | --- |
| Riesenball | Sonnenfeuer | Salvenfeuer |
| Flammenschrot | Rune Mehrfachprojektile | Himmelsfeuer |
| Himmelsblitz | Donnerkeil | Leiterbahn |
| Stromnetz | Gewitterwand | Dauerentladung |
| Gezeiten | Implosion | Schrittpuls |
| Resonanzkern | Glutstau | Pulsstein |
| Pulsfeld | Rollende Glut, Zwillingspuls | Fernpuls |
| Gletscherspeer | Gletscher | Eisspiegel |
| Splitterlanze | Splitterglut, Eisspeer-Fächer | Kältestau |
| Flammenwerfer | Schweißbrenner | Hitzestöße |
| Zwillingsstrahl, Reflektor | Prisma, Gegenlicht, Übersprung | Glutturm, Glutsäule |
| Glutwölfe, Feuerwächter, Feuervögel | Geisterschwarm, Irrlichter | Geisterhort, Ansturm, Seelenbindung |
| Runenwall, Haftmine, Sternrune | Glyphenbann, Springmine, Glyphenkreis | Runenträger, Minenteppich, Leichenrune |

Etappe 0 wiederholt die Prüfung am Code (auch gegen Runen-Texte, Kunstwerke, Relikte) und meldet Funde im Etappen-Bericht.

---

## 13. Offene Punkte

1. **Bonus-EXP und Charakter-Level:** Später. Bis dahin zählt Bonus-EXP wie normale EXP.
2. **Aktive Fähigkeiten von 4 auf 3:** nach Daniels Tests.
3. **Liste der Wegmarken-Level:** nach Daniels Tests zum typischen Lauf-Level.

---

## 14. Etappen

Jede Etappe: Tests grün (`tools/run_tests.ps1`), `tools/check.ps1`, CHANGELOG-Eintrag, Etappen-Bericht.

### Phase A: Grundlagen und zwei Zauber (Feuerball, Kettenblitz)

Am Ende von Phase A ist ein Lauf mit Feuerball und einer mit Kettenblitz vollständig spielbar: Feuer- und Blitz-Karten, beide Zauberränge, Blitz-Formen, Wegmarken. **Danach Stopp; Daniel testet.**

| Etappe | Inhalt | Prüfung |
| --- | --- | --- |
| A0 | Dopplungs- und Namensprüfung am Code; Test `test_unique_display_names.gd` | Bericht mit Funden |
| A1 | Grundlagen: Kennwerte (4.1), wirksame Tags (4.2), Voraussetzungen (4.3), Element-Namen (4.4), Plätze (4.5), Resonanz (4.6), Mehr-Topf (4.7); Aufsammelradius-Knoten wird Lauftempo (4.8) | Tests je Regel; Wechsel-Rune ändert gezogene Karten |
| A2 | Werte-Karten Ebene 1 bis 3 und Mehr-Topf (5), soweit Feuer, Blitz, Projektil, Kette oder ohne Element | Zahlen aus der Config nachgerechnet |
| A3 | Mechanik-Karten für Projektil, Kette, Aura, Fläche (7); Element-Karten Feuer und Blitz (8.1); Mehrfachschuss für alle Projektile | Je Karte ein Test; Obergrenzen |
| A4 | Zauberrang, Zauberkarten, Angebote bei 5 und 10 (9.2, 9.3); Entwicklungen und Vollendungen von Feuerball und Kettenblitz (9.4) | Ablauf-Tests; je Talent-Form × Entwicklung ein Test |
| A5 | Blitz-Formen (11): Statikfeld, Donnerwelle, Gewitterwolke, ihre Wandlungen und Verschmelzungen; Optik | Bilder, Aufnahmen |
| A6 | Verschmelzungen Glutring und Gewitterkrone (9.5); Reaktion Plasma (8.2); Wandelkarten Glühender Draht und Brennender Sturm (8.3) | Tests; Optik |
| A7 | Wegmarken (10) mit Sturmschütze, Kettenmeister, Hüter, Glutseele, Sturmseele, Gewitterherz, Avatar, Kritischer Fokus, Zauberbund und allen Pakten; Meilensteine, `AccountStats`-Migration | Tests; Bilder in 1920×1080 und 1280×720 |
| A8 | Regeln-Fenster (Regel 12), Enzyklopädie, Kartenbilder, Prüfliste für Daniel | **Stopp, Daniel testet** |

### Phase B: die übrigen fünf Zauber und Frost (nach Daniels Test)

| Etappe | Inhalt | Prüfung |
| --- | --- | --- |
| B1 | Änderungen aus Daniels Test | nach Absprache |
| B2 | Zauberränge, Entwicklungen und Vollendungen von Pulsschlag, Frostlanze, Glutstrahl, Glutgeistern, Runenmine; Mechanik-Karten Kanal, Begleiter, Falle (7) | wie A4 |
| B3 | Frost: Element-Karten (8.1), Werte für Frost, Frost-Formen (11) mit Wandlungen und Verschmelzungen | wie A5 |
| B4 | Übrige Verschmelzungen des Start-Zaubers (9.5), Reaktionen Thermoschock und Supraleiter, übrige Wandelkarten | wie A6 |
| B5 | Übrige Wegmarken-Optionen (Beschwörer, Winterherz, Permafrost) | wie A7 |
| B6 | Regeln-Fenster, Enzyklopädie, Prüfliste | **Daniels Blick** |
| B7 | EXP-Karten (6), nach Entscheidung zu offenem Punkt 1 | Tests |

## 15. Tests (Auswahl)

- Kettenblitz-Lauf: Keine Feuer-only-Karte (z. B. Langer Brand) wird angeboten; Geladene Macht statt Glühende Macht.
- Kettenblitz mit Wechsel-Rune Feuer: Element-Platz zieht Feuer-Karten.
- `required_all_tags`, `excluded_tags`, `required_element_count` je ein positiver und ein negativer Fall.
- Resonanz: Nach zwei Kettenkarten ist das Gewicht einer Kettenkarte × 1,5; nie über `resonance_max_factor`.
- Mehr-Topf: 30 % und 40 % mehr ergeben Faktor 1,82; erhöhter Schaden bleibt additiv.
- Zauberrang: 5 Wahlen → nächstes Level-up bietet genau die 3 Entwicklungen; Ablehnen → nie wieder im Lauf; Rang 10 ohne Entwicklung → nur Verschmelzung.
- Feuerkranz mit Splitterglut: Würfe der Kugeln zerfallen in Splitter; Kills zählen für den Feuerball-Baum.
- Kältestau mit Gletscher: höchstens 3 Wände, die älteste schmilzt.
- Talent „nur Haupt“ wirkt nicht auf Träger-Würfe.
- Wegmarke Level 10 öffnet vor dem Level-up; gesperrte Pfade erscheinen nicht; weniger als 3 → Vielseitigkeit.
- Formen mal Element: Kettenblitz-Lauf bietet Statikfeld statt Flammenmantel an; Save mit `flame_cloak` lädt unverändert.

## 16. Abnahme

- Ein Lauf mit jedem der 7 Start-Zauber zeigt eine Auswahl, die zu ihm passt, und erreicht Rang 5 und 10.
- Jede Kombination aus Talent-Form und Entwicklung läuft ohne Fehler und sichtbar sinnvoll (Prüfliste je Zauber, 9 Kombinationen je Zauber).
- Regeln-Fenster und Enzyklopädie erklären Zauberrang, Entwicklung, Wegmarken, „erhöht“ und „mehr“.
- Daniel hat Optik und Spielgefühl in Etappe 6 und 10 abgenommen.
