# PRD – Talentbäume der neuen Zauber (Build-Vielfalt, Teil 6 von 6)

**Projekt:** TheEndboss – Godot 4.7.2 (GDScript)
**Bereich:** Talente (Mastery) je Zauber, Kill-Zählung je Zauber, Talente-Screen
**Stand:** 03.12.2026 · Version 1.1 (beide Fragen beantwortet) · Entwurf von Claude Code nach dem Gespräch mit Daniel
**Setzt voraus:** PRD 2 (Kettenblitz, Pulsschlag) für Block A; PRD 5 Block A (vier weitere Zauber) für Block B.
**Gilt zusammen mit:** `CLAUDE.md` im Spielordner (Regeln 1–14), `PRD_Staebe_Runen_Passivbaum.md`, `PRD_Elemente_Zustaende.md`. Bei Abweichungen gilt der Code.

> **Pfade:** Code liegt unter `res://src/...`. Namen und Pfade hier sind Vorschläge. Bestehende Strukturen erweitern, Abweichungen im Etappen-Bericht nennen. Alle Zahlen sind Startwerte; das Balancing kommt später.
> **Budget (Daniel, 03.12.2026):** Neues zählt vorerst nicht zur gemessenen Spielerstärke (Faktoren 1, Gewichte 0). Die vier Grenzen in `balancing_ladder.tres` werden nicht angefasst, der Budget-Test bleibt nach jeder Etappe grün.

---

## 0. Entscheidungen (Daniel)

| Thema | Entscheidung |
|---|---|
| Talente für neue Zauber | **Ja, sie bekommen eigene Talentbäume** (03.12.2026). Das ersetzt „nur der Feuerball bekommt Talente“ vom 24.11.2026. |
| Regeln des Baums (aus dem Feuerball-Baum, 24./25.11.2026) | Eine Wahl je Rang; Pfeile als Voraussetzung; Umskillen kostet Gold; Ränge werden über Kills **mit diesem Zauber** frei. |
| Ränge | **Acht Ränge** je neuem Baum, wie beim Feuerball (03.12.2026). |
| Boss-Kampf | Talente wirken **vorerst nicht** im Boss-Kampf, wie heute beim Feuerball (03.12.2026). |
| Dopplungen | Kein Talent wiederholt, was eine Rune, ein Kunstwerk, eine Karte oder ein Schlüsselknoten schon tut. |

**Von mir festgelegt:** Dieses PRD schreibt die Bäume für **Kettenblitz und Pulsschlag** vollständig aus (Block A). Für Frostlanze, Glutstrahl, Glutgeister und Runenmine legt es Aufbau und Richtung der drei Wege fest (Block B); ihre einzelnen Talente schreibe ich aus, wenn die Zauber spielbar sind, weil sich erst dann zeigt, was ihnen fehlt.

---

## 1. Ziel

1. **Jeder Zauber wächst mit, wenn man ihn spielt.** Kills mit einem Zauber schalten seine Ränge frei, wie beim Feuerball.
2. **Jeder Baum hat eine Formwahl.** Wie Sonnenfeuer, Splitterglut und Glutsamen beim Feuerball gibt es in jedem Baum einen Rang, der den Zauber umbaut, und danach einen Rang, der diese Form vertieft.
3. **Kein Zauber ist auf Dauer der schwächere.** Ohne Talente blieben die neuen Zauber hinter dem Feuerball zurück.

---

## 2. Ist-Stand (gelesen am 03.12.2026)

| Bereich | Heute | Datei |
|---|---|---|
| Baum | `MasteryPoolConfig.trees: Array[AbilityMasteryTreeDef]`, heute ein Eintrag. Je Baum `ability_id`, Ränge, Bild, `glyph_layout`. | `mastery/mastery_pool_config.gd`, `fireball_mastery.tres` |
| Rang | `MasteryRankDef`: `required_kills` (kumulativ, mit der Fähigkeit des Baums) und 1 bis 4 Optionen. Der Spielstand merkt sich den Index der gewählten Option. | `mastery_rank_def.gd` |
| Option | `MasteryNodeDef`: ID, Name, Beschreibung, Form (rund = Wert, eckig = neues Verhalten), `required_node_ids`, `effects: Array[AbilityUpgradeEffect]`, Stärke-Faktoren. | `mastery_node_def.gd` |
| Feuerball | Acht Ränge (200 / 1.000 / 2.000 / 3.500 / 5.500 / 8.000 / 11.500 / 15.000 Kills), darunter die Formwahl (Sonnenfeuer, Splitterglut, Glutsamen), ihre Vertiefung und die Meisterkarte. | `fireball_mastery.tres` |
| Zählung | `ability_mastery` im Spielstand; Kills zählen über `AbilityHit.source_ability_id`. `boss_run_booking.gd` bucht Boss-Kills auf den Feuerball. | `save_data.gd`, `game_state.gd` |
| Wirkung | Talente wirken im Dungeon, vor den Karten des Laufs. Im Boss-Kampf wirken sie nicht. | `ability_stats.gd` |
| Umskillen | `respec_gold_cost` im `MasteryPoolConfig`. | `mastery_pool_config.gd` |

---

## 3. Scope

**In Scope:** Kill-Zählung je Zauber ab PRD 2; Talente-Screen mit einem Baum je Zauber; vollständige Bäume für Kettenblitz und Pulsschlag (je 8 Ränge, 20 Talente); Aufbau und Wege der vier weiteren Bäume; je Baum eine Meisterkarte je Form; Regeln-Fenster, Enzyklopädie.

**Out of Scope:** Änderungen am Feuerball-Baum; Talente im Boss-Kampf (Daniels Entscheidung, Abschnitt 0); die einzelnen Talente der vier Bäume aus Block B.

---

## 4. Regeln für alle neuen Bäume

- **Acht Ränge** mit den Schwellen 200 / 1.000 / 2.000 / 3.500 / 5.500 / 8.000 / 11.500 / 15.000 Kills mit diesem Zauber (wie beim Feuerball).
- **Aufbau:** Rang 1 zwei Werte-Talente · Rang 2 drei Talente, die je einen der drei Wege eröffnen · Rang 3 drei Talente · **Rang 4 Formwahl** (drei eckige Talente, die den Zauber umbauen) · Rang 5 je Form eine Vertiefung (nur wählbar mit ihrer Form) · Rang 6 drei freie Talente · Rang 7 die Meisterkarte (einzige Option, gilt mit der Freischaltung als gewählt) · Rang 8 eines von zwei Schluss-Talenten.
- Eine Wahl je Rang. Umskillen kostet das Gold aus `respec_gold_cost`, je Baum.
- Kills zählen für den Zauber, dessen Treffer getötet hat (`source_ability_id`); Brand-Kills für den Zauber, der entzündet hat. Ein **ausgelöster** Zweitzauber (PRD 5) zählt für seinen eigenen Baum.
- Talente wirken auf ihren Zauber, egal ob er Start-Zauber oder gebundener Zweitzauber ist.
- Talente bestehen aus `AbilityUpgradeEffect`-Klassen; neue Klassen stehen je Baum in der Etappe. `power_dps_factor` und `power_ehp_factor` bleiben 1 (Budget vertagt; die Messung bleibt beim Feuerball).
- **Meisterkarten** werden wie die drei des Feuerballs gebaut (Korona, Splitterregen, Flächenbrand): seltene Level-up-Karte im Dungeon, nur im Pool, wenn die passende Form **und** der Rang „Meisterkarte“ gewählt sind (`required_mastery_nodes`), **zwei Stufen** (`max_picks_per_run = 2`, Stufe 2 über `later_stack_effects`). Sie entstehen in derselben Etappe wie ihre Form, samt Eintrag im Regeln-Fenster und in der Enzyklopädie.
- Jeder Baum bekommt die Akzentfarbe seines Zaubers (Regel 14) und ein eigenes `glyph_layout`.
- Prüfung jedes Talents: gegen viele gleichzeitige Treffer (Kettenblitz mit Verzweigung, später Glutstrahl-Takte) und gegen Dopplung mit Runen, Karten, Kunstwerken, Schlüsselknoten und Meisterschaften. Etappe 0 macht die Dopplungs-Prüfung am Code.

---

## 5. Block A: Kettenblitz

Wege: **Kette** (viele Ziele), **Einschlag** (ein Ziel), **Ladung** (Bewegung und Rhythmus).

| Rang | Talent | Form | Voraussetzung | Wirkung (Startwerte) |
|---|---|---|---|---|
| 1 | Hochspannung | rund | – | +10 % Schaden |
| 1 | Weitsprung | rund | – | +25 % Sprungradius |
| 2 | Leitfähig | rund | – | Ein Sprung auf einen geschockten Gegner verliert keinen Schaden |
| 2 | Erdung | rund | – | Der erste Einschlag macht 25 % mehr Schaden, jeder Sprung 10 % weniger |
| 2 | Statik | eckig | – | In Bewegung lädst du dich auf: je 100 px gelaufen +4 % Schaden für den nächsten Wurf, höchstens +20 % |
| 3 | Rückschlag | eckig | Leitfähig | Am Ende der Kette springt der Blitz zum ersten Ziel zurück und trifft es mit 50 % |
| 3 | Nachzucken | eckig | Erdung | Getroffene Gegner zucken nach 1 s noch einmal mit 20 % des Treffers |
| 3 | Entladung | eckig | Statik | Mit voller Ladung trifft der erste Einschlag sicher kritisch |
| 4 | **Wanderfunke** | eckig | – | Die Kette springt langsamer (0,15 s je Sprung), dafür ohne feste Zahl: Jeder Sprung macht 10 % weniger, sie endet unter 20 % |
| 4 | **Donnerkeil** | eckig | – | Der Blitz springt nicht mehr. Jeder Sprung, den er hätte, schlägt mit 50 % im ersten Ziel ein |
| 4 | **Gewitterwand** | eckig | – | Der Blitz springt nicht mehr. Er durchschlägt als Linie alle Gegner hinter dem Ziel bis zur Reichweite, jeder nimmt 70 % |
| 5 | Dauerläufer | rund | Wanderfunke | Sprünge auf geschockte Gegner zählen nicht als Sprung (kein Abzug) |
| 5 | Hammerschlag | rund | Donnerkeil | Jeder weitere Einschlag eines Wurfs hat 10 Punkte mehr Krit-Chance als der davor |
| 5 | Breite Front | rund | Gewitterwand | Die Linie ist doppelt so breit, und Schock aus ihr hält doppelt so lang |
| 6 | Kettenreaktion | eckig | – | Stirbt ein Gegner durch einen Treffer der Kette, hat sie einen Sprung mehr, höchstens +3 je Wurf |
| 6 | Überlast | rund | – | +20 % Schaden gegen Gegner mit mehr als 80 % Leben |
| 6 | Restladung | rund | – | Nach einem Wurf ohne Krit ist die nächste Abklingzeit 15 % kürzer |
| 7 | Meisterkarte | eckig | – | Schaltet eine seltene Level-up-Karte passend zur Form frei: Endlosfunke (Wanderfunke springt auch auf schon getroffene Gegner; Stufe 2: jeder Sprung verliert nur 7 % statt 10 %) · Weltendonner (Donnerkeil trifft zusätzlich im Umkreis 90; Stufe 2: Umkreis 130 und 25 % mehr Schaden im Umkreis) · Sturmwand (Gewitterwand geht in beide Richtungen; Stufe 2: Gegner in der Wand nehmen 85 % statt 70 %) |
| 8 | Sturmlauf | eckig | – | Nach einem Blink ist der nächste Wurf sofort bereit |
| 8 | Auge des Sturms | eckig | – | Im Stand hat die Kette einen Sprung mehr |

In der Arena gibt es Talente nicht (Abschnitt 0); „Gewitterwand“ und „Donnerkeil“ sind deshalb reine Dungeon-Formen.

---

## 6. Block A: Pulsschlag

Wege: **Druck** (Gegner bewegen), **Kern** (Schaden in der Mitte), **Trotz** (einstecken und zurückschlagen).

| Rang | Talent | Form | Voraussetzung | Wirkung (Startwerte) |
|---|---|---|---|---|
| 1 | Glutdruck | rund | – | +10 % Schaden |
| 1 | Weiter Atem | rund | – | +12 % Radius |
| 2 | Schubwelle | eckig | – | Der Puls stößt Gegner 40 px weg |
| 2 | Kernhitze | rund | – | In der inneren Hälfte macht der Puls 20 % mehr Schaden |
| 2 | Taktgefühl | eckig | – | Jeder dritte Puls ist um die Hälfte größer |
| 3 | Brandung | eckig | Schubwelle | Gestoßene Gegner, die gegen andere prallen, nehmen beide 30 % des Treffers |
| 3 | Randglut | rund | Kernhitze | Der Rand macht 75 % statt 50 % Schaden |
| 3 | Dornenschlag | eckig | Taktgefühl | Trifft dich ein Gegner, löst das sofort einen Puls mit halbem Schaden aus, höchstens einen je Sekunde |
| 4 | **Feuerwalze** | eckig | – | Der Puls ist kein Kreis mehr, sondern ein Halbkreis in Laufrichtung mit 60 % mehr Reichweite |
| 4 | **Implosion** | eckig | – | Der Puls läuft von außen nach innen, zieht Gegner 50 px zur Mitte, und Gegner in der inneren Hälfte nehmen 50 % mehr |
| 4 | **Zwillingspuls** | eckig | – | Jeder Wurf sind zwei Pulse im Abstand von 0,25 s mit je 60 % Schaden |
| 5 | Rollende Glut | rund | Feuerwalze | Die Walze hinterlässt 2 s lang brennenden Boden (20 % des Treffers je Sekunde) |
| 5 | Schwerpunkt | rund | Implosion | Je Gegner in der inneren Hälfte +4 % Schaden, höchstens +40 % |
| 5 | Dreiklang | rund | Zwillingspuls | Jeder vierte Wurf hat einen dritten Puls |
| 6 | Nachdruck | eckig | – | Getroffene Gegner sind 1,5 s lang 20 % langsamer |
| 6 | Glutstau | eckig | – | Jeder Puls, der nichts trifft, macht den nächsten 15 % stärker, höchstens +45 % |
| 6 | Zähes Feuer | rund | – | Jeder getroffene Gegner heilt dich um 0,2 % deines Lebens, höchstens 2 % je Puls |
| 7 | Meisterkarte | eckig | – | Schaltet eine seltene Level-up-Karte passend zur Form frei: Lawine (die Walze geht doppelt so weit; Stufe 2: sie stößt Gegner bis ans Ende mit) · Schwarzes Loch (die Implosion hält Gegner 0,5 s in der Mitte fest; Stufe 2: 1 s und 25 % mehr Schaden an Festgehaltenen) · Vielklang (jeder Puls des Zwillingspulses ist um ein Viertel größer als der davor; Stufe 2: und macht 15 % mehr Schaden als der davor) |
| 8 | Standhaft | eckig | – | Je Gegner im Radius nimmst du 2 % weniger Schaden, höchstens 20 % |
| 8 | Letzter Schlag | eckig | – | Unter 35 % Leben pulst du 25 % schneller |

„Glutstau“ zählt im Dungeon nur Pulse, die ausgelöst wurden; ohne Gegner im Radius pulst der Zauber dort nicht (PRD 2), der Zuschlag kommt also von Pulsen, deren Ziele vorher sterben oder weglaufen. „Nachdruck“ und Unterkühlung multiplizieren sich nicht, es gilt die stärkere Verlangsamung. „Brandung“ nutzt den Aufprall des Feuerball-Talents (`EnemyImpact`), „Rollende Glut“ die Feuerpfützen (`EmberPuddleField`).

---

## 7. Block B: Vier weitere Bäume

Aufbau wie in Abschnitt 4. Festgelegt sind die drei Wege und die drei Formen des vierten Rangs; die übrigen Talente folgen in einer Version 2 dieses PRDs, sobald die Zauber aus PRD 5 spielbar sind.

| Zauber | Weg 1 | Weg 2 | Weg 3 | Die drei Formen (Rang 4) |
|---|---|---|---|---|
| **Frostlanze** | Kälte (schneller einfrieren) | Scherben (Zersplittern) | Wucht (ein schwerer Treffer) | **Eisspeer-Fächer:** drei dünne Lanzen mit je 45 % · **Gletscher:** die Lanze bleibt als Eiswand 3 s stehen und hält Gegner auf · **Frostkern:** kein Durchschlag, dafür explodiert sie und füllt allen Getroffenen Kälte |
| **Glutstrahl** | Hitze (schneller aufheizen) | Schwenk (Ziele wechseln ohne Verlust) | Standfest (Vorteile im Stillstand) | **Prisma:** der Strahl hat immer zwei Nebenstrahlen mit je 35 % · **Schweißbrenner:** halbe Reichweite, doppeltes Aufheizen · **Leuchtfeuer:** der Strahl dreht sich von selbst langsam im Kreis um die Figur |
| **Glutgeister** | Meute (mehr und schneller) | Opfer (Explosionen beim Erlöschen) | Wächter (Schutz für die Figur) | **Schwarm:** doppelt so viele, halb so starke Geister · **Koloss:** ein einziger großer Geist mit dem Schaden aller · **Irrlichter:** Geister schießen aus der Ferne, statt zu stoßen |
| **Runenmine** | Sprengkraft (größer, härter) | Minenfeld (mehr, schneller scharf) | Köder (Gegner anlocken und binden) | **Springmine:** die Mine springt den nächsten Gegner im Umkreis an · **Glyphenkreis:** jede fünfte Mine legt einen Ring aus vier kleinen Minen · **Zeitbombe:** zündet erst nach 3 s, dafür mit 250 % |

---

## 8. Talente-Screen und Optik

Vor den UI-Etappen den Skill `ui-ux-pro-max` verwenden.
- Der Talente-Screen bekommt links eine Leiste mit einem Eintrag je Zauber, dessen Fertigkeits-Rune der Spieler besitzt (andere als „???“). Jeder Eintrag zeigt Kills und den nächsten Rang.
- Jeder Baum hat seine Akzentfarbe, ein eigenes Hintergrundmotiv und eigene gezeichnete Zeichen je Talent.
- **Formwahl sichtbar machen:** Über einem Talent des vierten Rangs zeigt eine kleine, laufende Vorschau, wie der Zauber danach aussieht (wie `steady_hand_view`, nur als Vorschau).
- Jede Form hat im Kampf ein eigenes, hochwertiges Aussehen (eigene Shader und Partikel, nicht der umgefärbte Grundzauber). Leistung wie in PRD 2 gemessen.
- Am Laufende erscheint der Hinweis auf einen neuen Rang je Zauber, wie heute beim Feuerball.

---

## 9. Regeln-Fenster, Enzyklopädie, Dev-Werkzeuge

- **Regeln-Fenster (Regel 12):** Die Seite `TALENTS` zeigt je Zauber Ränge, Schwellen und Optionen; nicht erreichte Ränge wie heute.
- **Enzyklopädie:** je Zauber eine Seite im Kapitel der Talente; ohne Rune „???“. 
- **Dev-Werkzeuge:** Kills je Zauber setzen; alle Ränge eines Baums freischalten.
- **CHANGELOG** je spielersichtbarer Änderung.

---

## 10. Etappen

Jede Etappe: Tests zuerst (rot sehen), dann umsetzen, `powershell -File tools/check.ps1` grün, ein Commit je Zweck (Logik und Szenen getrennt), Bericht (fertig / bewusst anders / offene Fragen), Stopp bis „weiter“.

| Nr. | Block | Inhalt | Prüfschritt |
|---|---|---|---|
| 0 | – | Lesen: Feuerball-Baum, Zählung, Screen; Dopplungs-Prüfung aller Talente aus 5 und 6 | Liste im Bericht |
| 1 | A | Kill-Zählung je Zauber (auch Boss-Kills), mehrere Bäume im `MasteryPoolConfig`, Talente wirken auf Start- und Zweitzauber | Tests: Kills landen beim richtigen Baum; Brand-Kill beim entzündenden Zauber; Feuerball unverändert |
| 2 | A | Talente-Screen mit Leiste je Zauber | Bilder in 1920×1080 und 1280×720 |
| 3 | A | Kettenblitz Ränge 1 bis 3 | Je Talent ein Test, aus der Config nachgerechnet |
| 4 | A | Kettenblitz Ränge 4 bis 8 mit drei Formen, Vertiefungen, Meisterkarten | Je Form Tests; Wanderfunke endet unter 20 %; Karten erscheinen nur mit ihrer Form |
| 5 | A | Pulsschlag Ränge 1 bis 3 | wie 3 |
| 6 | A | Pulsschlag Ränge 4 bis 8 | wie 4; Dornenschlag höchstens einmal je Sekunde |
| 7 | A | Optik der sechs Formen, Vorschau im Screen, Regeln-Fenster, Enzyklopädie, CHANGELOG | Bilder, Aufnahmen, Bildzeit; **Daniels Blick** |
| 8 | B | Version 2 dieses PRDs: alle Talente der vier Bäume ausschreiben und Daniel vorlegen | Freigabe durch Daniel |
| 9–12 | B | Je Zauber ein Baum (Frostlanze, Glutstrahl, Glutgeister, Runenmine) | wie 3 und 4 |
| 13 | B | Optik der zwölf Formen, Regeln-Fenster, Enzyklopädie | wie 7 |

---

## 11. Akzeptanzkriterien

1. Kills mit Kettenblitz und Pulsschlag schalten Ränge in ihrem eigenen Baum frei; der Feuerball-Baum ist unverändert.
2. Jeder der beiden Bäume hat acht Ränge, eine Formwahl mit drei sichtbar verschiedenen Formen und je Form eine Vertiefung und eine Meisterkarte.
3. Je Rang ist genau eine Option wählbar; Umskillen kostet Gold.
4. Der Talente-Screen zeigt je besessenem Zauber einen Baum mit eigener Akzentfarbe.
5. Die gemessene Stärke aller Referenzfiguren ist unverändert, der Budget-Test grün.
6. Nach Block B hat jeder der sieben Zauber einen Baum.

---

## 12. Annahmen (von Claude Code getroffen, bitte widersprechen, wenn etwas nicht passt)

| Nr. | Annahme | Warum |
|---|---|---|
| A3 | Dieselben Kill-Schwellen wie beim Feuerball. | Vorläufig, wie dort. |
| A4 | Die Talente der vier Zauber aus PRD 5 schreibe ich erst aus, wenn die Zauber spielbar sind. | Gute Talente beheben, was einem Zauber fehlt; das weiß man erst nach dem Spielen. |
| A5 | Kills werden schon ab PRD 2 je Zauber gezählt. | Sonst ginge der Fortschritt zwischen PRD 2 und PRD 6 verloren. |

---

## 13. Offene Fragen an Daniel

Keine. Beide Fragen sind am 03.12.2026 beantwortet (Abschnitt 0): Talente vorerst nicht im Boss-Kampf, acht Ränge. Die Talente der vier Bäume aus Block B legt Version 2 dieses PRDs zur Freigabe vor (Etappe 8).
