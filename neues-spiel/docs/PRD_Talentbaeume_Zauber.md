# PRD – Talentbäume der neuen Zauber (Build-Vielfalt, Teil 6 von 6)

**Projekt:** TheEndboss – Godot 4.7.2 (GDScript)
**Bereich:** Talente (Mastery) je Zauber, Kill-Zählung je Zauber, Talente-Screen
**Stand:** 05.12.2026 · **Version 2** (Block B ausgeschrieben; vorläufig freigegeben durch Claude Code im Auftrag, Daniels Prüfung steht aus) · Version 1.1 vom 03.12.2026: Entwurf von Claude Code nach dem Gespräch mit Daniel
**Setzt voraus:** PRD 2 (Kettenblitz, Pulsschlag) für Block A; PRD 5 Block A (vier weitere Zauber) für Block B.
**Gilt zusammen mit:** `CLAUDE.md` im Spielordner (Regeln 1–14), `PRD_Staebe_Runen_Passivbaum.md`, `PRD_Elemente_Zustaende.md`. Bei Abweichungen gilt der Code.

> **Pfade:** Code liegt unter `res://src/...`. Namen und Pfade hier sind Vorschläge. Bestehende Strukturen erweitern, Abweichungen im Etappen-Bericht nennen. Alle Zahlen sind Startwerte; das Balancing kommt später.
> **Budget (Daniel, 03.12.2026):** Neues zählt vorerst nicht zur gemessenen Spielerstärke (Faktoren 1, Gewichte 0). Die vier Grenzen in `balancing_ladder.tres` werden nicht angefasst, der Budget-Test bleibt nach jeder Etappe grün.
>
> **Änderungen in Version 2 (05.12.2026, Etappe 8):** Abschnitt 7 schreibt die Bäume von Frostlanze, Glutstrahl, Glutgeistern und Runenmine aus (je 20 Talente und drei Meisterkarten) samt Dopplungs-Prüfung (7.5); fünf Formen sind gegen Dopplungen mit Runen geschärft (7.0, letzter Punkt), der Schwarm heißt Geisterschwarm. Abschnitt 10 präzisiert die Etappen 9 bis 13. Angepasst: Abschnitte 0, 3, 5 (Hinweis auf die Umsetzung der Abschnitte 5 und 6), 11, 12, 13. **Daniel hat die Spielentscheidungen für die Nacht an Claude Code übertragen; Version 2 gilt als vorläufig freigegeben durch Claude Code im Auftrag, Daniels Prüfung steht aus.**

---

## 0. Entscheidungen (Daniel)

| Thema | Entscheidung |
|---|---|
| Talente für neue Zauber | **Ja, sie bekommen eigene Talentbäume** (03.12.2026). Das ersetzt „nur der Feuerball bekommt Talente“ vom 24.11.2026. |
| Regeln des Baums (aus dem Feuerball-Baum, 24./25.11.2026) | Eine Wahl je Rang; Pfeile als Voraussetzung; Umskillen kostet Gold; Ränge werden über Kills **mit diesem Zauber** frei. |
| Ränge | **Acht Ränge** je neuem Baum, wie beim Feuerball (03.12.2026). |
| Boss-Kampf | Talente wirken **vorerst nicht** im Boss-Kampf, wie heute beim Feuerball (03.12.2026). |
| Dopplungen | Kein Talent wiederholt, was eine Rune, ein Kunstwerk, eine Karte oder ein Schlüsselknoten schon tut. |

**Von mir festgelegt:** Dieses PRD schreibt die Bäume für **Kettenblitz und Pulsschlag** vollständig aus (Block A). Für Frostlanze, Glutstrahl, Glutgeister und Runenmine legte Version 1 Aufbau und Richtung der drei Wege fest (Block B); **Version 2 (05.12.2026) schreibt ihre Talente aus** (Abschnitt 7), nachdem die Zauber im Code spielbar sind. Daniel hat dafür die Spielentscheidungen für die Nacht übertragen; seine Prüfung steht aus.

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

**In Scope:** Kill-Zählung je Zauber ab PRD 2; Talente-Screen mit einem Baum je Zauber; vollständige Bäume für Kettenblitz und Pulsschlag (je 8 Ränge, 20 Talente); vollständige Bäume für Frostlanze, Glutstrahl, Glutgeister und Runenmine (Version 2, Abschnitt 7); je Baum eine Meisterkarte je Form; Regeln-Fenster, Enzyklopädie.

**Out of Scope:** Änderungen am Feuerball-Baum; Talente im Boss-Kampf (Daniels Entscheidung, Abschnitt 0); eigene gezeichnete Zeichen je Talent (offen seit Etappe 7, eigene Aufgabe).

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

> **Umgesetzt (Etappen 3, 4, 7):** Die Tabellen in den Abschnitten 5 und 6 sind der Text von Version 1. Im Spiel gilt, was in `docs/migration/NOTES.md` steht: Überlast, Kernhitze und Schwerpunkt sind ersetzt, Implosion und Dauerläufer angepasst, Schwarzes Loch hält nur, was der Mittelschlag trifft (Tabelle der Etappe 0 und „Bewusst anders“ der Etappen 4 und 6). Block B baut auf diesem Stand auf.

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

## 7. Block B: Vier weitere Bäume (Version 2, ausgeschrieben am 05.12.2026)

> **Stand:** Version 2 dieses Abschnitts, geschrieben von Claude Code in Etappe 8. **Vorläufig freigegeben durch Claude Code im Auftrag** (Daniel hat die Spielentscheidungen für die Nacht vom 03.12. an Claude Code übertragen), **Daniels Prüfung steht aus.** Die Etappen 9 bis 13 setzen diesen Abschnitt so um; was Daniel später ändert, gilt ab dann.
> Grundlage: die vier Zauber, wie sie seit PRD 5 im Code stehen (`frost_lance_config.tres`, `ember_beam_config.tres`, `ember_spirits_config.tres`, `rune_mine_config.tres`), und die Block-A-Bäume, wie sie umgesetzt sind (NOTES, PRD 6 Etappen 3 bis 7). Wege und Formen aus Version 1 bleiben; fünf Formen sind gegen Dopplungen geschärft (7.0, letzter Punkt).

### 7.0 Gemeinsame Regeln für Block B

- **Aufbau und Schwellen** wie in Abschnitt 4: 200 / 1.000 / 2.000 / 3.500 / 5.500 / 8.000 / 11.500 / 15.000 Kills mit diesem Zauber; 2 / 3 / 3 / 3 / 3 / 3 / 1 / 2 Optionen, zusammen 20 Talente je Baum. Rang 3 verlangt seinen Weg aus Rang 2 (Pfeil), Rang 4 eines der drei Talente aus Rang 3, Rang 5 seine Form, Rang 6 eine Vertiefung, Rang 7 eine Wahl in Rang 6, Rang 8 die Meisterkarte (wie beim Feuerball und in Block A).
- **Rang 1 bleibt ein Werte-Rang** (Abschnitt 4): je Baum ein „+10 % Schaden“ wie Glutkraft, Hochspannung, Glutdruck und ein Wert, der nur diesen Zauber betrifft. Danach ist kein Talent mehr „+x % Schaden“; die wenigen übrigen Werte-Talente ändern spürbar, wie der Zauber sich spielt (Sternfächer: mehr Lanzen im Ziel; Kühler Kopf: schneller laufen beim Strahlen; Runenzirkel und Dichtes Feld: größeres Minenfeld; Langlebig: weniger Lücken in der Geisterzahl).
- **IDs:** `lance_…`, `beam_…`, `spirits_…`, `mine_…` (wie `chain_…`, `pulse_…`), in der Tabelle in Klammern. Bäume `frost_lance_mastery.tres`, `ember_beam_mastery.tres`, `ember_spirits_mastery.tres`, `rune_mine_mastery.tres` im `MasteryPoolConfig` nach dem Pulsschlag; je Baum eine eigene Talent-Sammlung am `AbilityEffectTally` und an `EffectiveAbilityStats` (wie `ChainLightningTalents`/`PulseTalents`) und eine eigene Text-Resource an `UpgradeStrengthTexts` (958/1000 Zeilen).
- **Nur im Dungeon** (Abschnitt 0). Im Boss-Kampf ändert kein Talent etwas.
- **Zweitzauber:** Ein ausgelöster Zauber (PRD 5, 5.2: eine Lanze, 1 s Strahl, ein Geist für 6 s, eine Mine am Ziel) bekommt die Talente seines Baums. Er hat keine Abklingzeit, kennt das Leben der Figur nicht und wirft nicht im Rhythmus der Figur: Talente mit Abklingzeit, Leben, Blink, Stand oder Bewegung der Figur wirken nur am Hauptzauber (Spalte „Zweitzauber“: „nur Haupt“).
- **Wurf und Treffer** wie in PRD 5, 4.5 (Lanze: Schuss; Strahl: jede volle Sekunde; Geister: Angriffstakt; Mine: Legen).
- **Takt und Nebentakt:** „Takt“ ist beim Glutstrahl sein gewöhnlicher Takt (150 ms, eigener Krit-Wurf, PRD 5); „Schaden von n Takten“ ist nur eine Menge. **Nebentakt** heißt: Schaden mit Elementfaktor, aber `is_minor_tick` – zählt nicht als Treffer für Auslöser, Widerhall, Meisterschaften und Stapel der Kunstwerke, gesammelte Schadenszahl (wie Nachzucken, Feuerpfützen, Nebenstrahlen von Streulicht). Ob ein Nebentakt kritisch sein kann und einen Zustand auflegt, steht beim Talent; ohne Angabe: kein Krit, kein Zustand. Alles andere ist ein voller Treffer.
- **Kälte ohne Schaden** (Reifbahn, Frostkern, Frostkaskade): Treffer mit 0 Schaden tragen sonst das Element NONE (Entscheidung aus PRD Elemente); diese drei tragen Frost und legen nur Kälte auf. (*) Die Kälte-Formel (`StatusParams.for_hit`, `EnemyChill`) ist für diese Version nicht gelesen: Etappe 9 rechnet „Kälte eines Lanzentreffers“ vom Schaden, den der Lanzentreffer an diesem Gegner gehabt hätte, und prüft das zuerst am Code.
- **(*) vor der Umsetzung am Code prüfen:** Festhalten ohne Dungeon-Bosse (gibt es eine Unterscheidung in `EnemyTalentMarks`?), Laufziel der Lockrune in `DungeonEnemy.move`, Erbe für die Kugeln der Irrlichter, Zugriff der Sammelgeister auf EP- und Gold-Kugeln, Kälte ohne Schaden. Alles in 7.5 ist an Namen und Texten der Configs geprüft, nicht am Code.
- **Obergrenzen:** Was je Treffer oder je Takt etwas auslöst, hat eine Grenze je Wurf oder je Sekunde (in der Tabelle genannt). Ketten aus Talenten lösen sich nie selbst noch einmal aus.
- **Wechsel-Runen:** Frost-Talente der Frostlanze (Kälte, Einfrieren, Zersplittern) brauchen das Element Frost. Mit Blitzwechsel (und Frostwechsel an anderen Zaubern) zeigt der Talente-Screen bei ihnen „Wirkt nicht mit …“ (`TalentElementHint` erweitern); sie tun dann nichts, der Rest wirkt.
- **Meisterkarten:** wie in Block A selten, zwei Stufen (`max_picks_per_run` 2, Stufe 2 über `later_stack_effects`), nur im Pool mit der Form **und** `<baum>_meisterkarte`, nur mit dem Zauber als **Start-Zauber**. Neue Geltungen ans Ende von `AbilityUpgradeOption.Scope`: `FROST_LANCE` = 12, `EMBER_BEAM` = 13, `EMBER_SPIRITS` = 14, `RUNE_MINE` = 15.
- **Stärke:** `power_dps_factor`/`power_ehp_factor` 1, keine Gewichte; die vier Grenzen in `balancing_ladder.tres` bleiben unberührt.
- **Farben der Glyphe** (Regel 14, Vorschlag, Etappe 13 prüft mit `ui-ux-pro-max`; gewählt / wählbar): Frostlanze Eisweiß `(0.75, 0.92, 1)` / Eisblau `(0.45, 0.75, 1)`, Hintergrund Nachtblau; Glutstrahl Weißglut `(1, 0.93, 0.75)` / Orangerot `(1, 0.45, 0.2)`; Glutgeister Geisterorange `(1, 0.6, 0.3)` / Nebelviolett `(0.72, 0.58, 0.95)`; Runenmine Bernsteinrot `(0.85, 0.3, 0.15)` / Patina `(0.45, 0.8, 0.65)`. So bleibt jeder Baum vom Feuerball (Orange / Hellorange), Kettenblitz (Gelb / Hellblau) und Pulsschlag (Rosenrot) getrennt; Glutstrahl und Glutgeister unterscheiden sich vom Feuerball über die zweite Farbe.
- **Fünf Formen gegen Dopplung geschärft** (Abschnitt 0: kein Talent wiederholt eine Rune): Der **Eisspeer-Fächer** fächert nicht auseinander (das ist Mehrfachprojektile), sondern läuft im Ziel zusammen. Der **Frostkern** explodiert nicht in Schaden (Glutbersten, Wintergrab), sondern in Kälte. Das **Prisma** unterscheidet sich von Streulicht durch eigene Hitze je Nebenstrahl. Der **Schweißbrenner** ist ein kurzer Kegel, nicht nur schnelleres Aufheizen (Bündelung). Der **Schwarm** heißt **Geisterschwarm** und wächst mit Kills, statt fest mehr Geister zu haben (Rudel, Geisterschar); „Schwarm“ ist außerdem schon ein Dungeon-Modifikator.

### 7.1 Frostlanze – Wege Kälte, Scherben, Wucht

| Rang | Talent (ID) | Form | Voraussetzung | Wirkung (Startwerte) | Zweitzauber |
|---|---|---|---|---|---|
| 1 | Eisdorn (`lance_eisdorn`) | rund | – | +10 % Schaden | ja |
| 1 | Klirrkälte (`lance_klirrkaelte`) | rund | – | Die Lanze füllt 25 % mehr Kälte (Faktor 2,0 → 2,5) | ja |
| 2 | Reifbahn (`lance_reifbahn`) | eckig | – | Gegner, deren Kreis höchstens 40 px neben der Bahn liegt und die die Lanze nicht trifft, bekommen 25 % der Kälte eines Lanzentreffers (ohne Schaden; einmal je Lanze und Gegner) | ja |
| 2 | Glaseis (`lance_glaseis`) | eckig | – | Gegner, die die Frostlanze eingefroren hat, zersplittern auch am nächsten vollen Treffer jeder anderen Quelle (Karte, Kunstwerk, Zweitzauber), mit 60 % dieses Treffers; Nebentakte und Brand-Takte nicht | ja |
| 2 | Eisnagel (`lance_eisnagel`) | eckig | – | Das erste Ziel jeder Lanze steht 0,8 s still (Elite 0,4 s, Dungeon-Bosse nie (*)), höchstens einmal je 3 s je Gegner | ja |
| 3 | Schockfrost (`lance_schockfrost`) | eckig | Reifbahn | Friert ein Treffer der Lanze einen Gegner ein, frieren alle Gegner im Umkreis 90 mit ein, die mindestens 50 % Kälte tragen und nicht geschützt sind. Mitgefrorene lösen keinen weiteren Schockfrost aus | ja |
| 3 | Splitterkette (`lance_splitterkette`) | eckig | Glaseis | Treffen Scherben einen anderen eingefrorenen Gegner, zersplittert auch er (seine Scherben rechnen vom selben Treffer), höchstens 4 weitere je Lanze | ja |
| 3 | Nachsetzen (`lance_nachsetzen`) | eckig | Eisnagel | Stirbt das erste Ziel einer Lanze innerhalb von 1 s nach dem Treffer (durch was auch immer), ist die laufende Abklingzeit um die Hälfte kürzer; einmal je Wurf | nur Haupt |
| 4 | **Eisspeer-Fächer** (`lance_faecher`) | eckig | – | Statt einer Lanze fliegen drei dünne Lanzen im Bogen auf dasselbe Ziel und treffen es kurz nacheinander (Abstand 0,1 s), je 45 % Schaden, ohne Durchschlag. Jede füllt Kälte; friert eine das Ziel ein, zersplittert es an der nächsten. Mit Mehrfachprojektilen oder Feuerring wird jede Lanze zu einem Fächer, höchstens 15 Lanzen je Wurf | ja |
| 4 | **Gletscher** (`lance_gletscher`) | eckig | – | Am Ende ihrer Bahn (Reichweite oder letzter Durchschlag) bleibt die Lanze 3 s als Eiswand quer zur Flugrichtung stehen (120 px lang, 24 px breit). Gegner, deren Kreis sie berührt, stehen still (Elite auch, Dungeon-Bosse nicht (*)) und nehmen alle 0,5 s 15 % des Treffers als Nebentakt, der Kälte auflegt (anders als Feuerpfützen, die keinen Brand legen; kein Krit). Höchstens 3 Wände, die älteste schmilzt | ja |
| 4 | **Frostkern** (`lance_frostkern`) | eckig | – | Kein Durchschlag. Beim ersten Treffer platzt die Lanze in Kälte: Alle anderen Gegner im Umkreis 110 bekommen die volle Kälte eines Lanzentreffers, aber keinen Schaden. Das Ziel nimmt den Treffer wie gewohnt (auch Zersplittern) | ja |
| 5 | Sternfächer (`lance_sternfaecher`) | rund | Eisspeer-Fächer | Fünf statt drei Lanzen im Fächer (Obergrenze 25 je Wurf) | ja |
| 5 | Bruchkante (`lance_bruchkante`) | rund | Gletscher | Schmilzt die Eiswand, zerspringt sie: Jeder Gegner, den sie gerade festhält, zersplittert, als wäre er eingefroren (60 % des Lanzentreffers, mit allen Talenten des Zersplitterns) | ja |
| 5 | Kernsplitter (`lance_kernsplitter`) | rund | Frostkern | Jeder eingefrorene Gegner im Umkreis des Frostkerns zersplittert wie bei einem direkten Treffer (Schaden vom Treffer am Ziel), höchstens 6 je Wurf | ja |
| 6 | Ewiges Eis (`lance_ewiges_eis`) | rund | – | Für Kälte der Frostlanze endet der Schutz nach dem Auftauen nach 2 s statt 4 s | ja |
| 6 | Dampfstoß (`lance_dampfstoss`) | eckig | – | Trifft die Lanze als Frost einen brennenden Gegner, löscht sie den Brand: Er nimmt sofort den ganzen restlichen Brandschaden auf einmal, +50 % (wie ein Brand-Takt ohne Elementfaktor; Kill zählt für die Frostlanze) | ja |
| 6 | Frostsaat (`lance_frostsaat`) | eckig | – | Jedes Zersplittern lässt 5 s lang einen Eiskristall am Ort liegen; der erste Gegner, der ihn berührt, friert sofort ein (wenn nicht geschützt; Elite halb so lang). Höchstens 3 Kristalle, der älteste vergeht | ja |
| 7 | Meisterkarte (`lance_meisterkarte`) | eckig | – | Schaltet die seltene Karte der Form frei (siehe unten) | – |
| 8 | Eisgeburt (`lance_eisgeburt`) | eckig | – | Stirbt ein eingefrorener Gegner, fliegt aus ihm eine Lanze mit 50 % zum nächsten Gegner (eigener Krit-Wurf, ohne Form, kein Wurf), höchstens 2 je Sekunde; sie löst keine Eisgeburt aus | ja |
| 8 | Notfrost (`lance_notfrost`) | eckig | – | Unter 35 % Leben friert jede Lanze ihr erstes Ziel sofort ein, wenn es nicht geschützt ist (Elite halb so lang) | nur Haupt |

**Meisterkarten (Geltung `FROST_LANCE`):** **Polarwind** (Fächer): Zersplittert das Ziel, fliegen die übrigen Lanzen des Fächers zum nächsten Gegner weiter; Stufe 2: jede Lanze 60 % statt 45 %. · **Eiskerker** (Gletscher): Statt einer Wand schließt sich ein Eisring (Umkreis 90) um das Ziel; wer ihn berührt oder in ihm steht, steht still; Stufe 2: Takt 30 % statt 15 %. · **Frostkaskade** (Frostkern): Friert die Kälte des Frostkerns einen Gegner ein, platzt er ein Bild später selbst wie ein kleiner Frostkern (Umkreis 70), höchstens 4 je Wurf; Stufe 2: Umkreis 110, höchstens 6.

**Zusammenspiel:**
- Runen: Die Formen ändern die Lanze, die die Projektil-Runen sehen. **Sog** zieht mit jeder Lanze (auch des Fächers). **Zeitzünder**: Die Lanze steckt, beim Explodieren wirkt die Form (Gletscher-Wand am Ort, Frostkern platzt mit der Explosion). **Durchbohren** tut mit Fächer und Frostkern nichts (kein Durchschlag; Text der Rune sagt es nicht, der Talente-Screen schon). **Glutbersten** explodiert zusätzlich wie bisher.
- Runenwörter: **Wintergrab** (Frostwechsel → Glutbersten) und Frostkern füllen beide Kälte, jede für sich (sie addieren sich). **Jägerinstinkt** und **Querschläger** brauchen Durchschlag bzw. Abprallen und gehen mit Gletscher, nicht mit Fächer/Frostkern. **Gewitterzelle** (mit Blitzwechsel) schaltet den Kälte- und Scherben-Weg ab (kein Frost).
- Berufung **Frostweber**: Jedes Zersplittern ist ein Auftauen, Splitterkette, Kernsplitter, Glaseis und Bruchkante lösen also Scherbenregen aus (Regen löst nie Splitterkette aus). Schockfrost, Frostkern, Frostkaskade und Notfrost füllen den **Eispanzer**, er bleibt bei 4 je Sekunde. **Langer Winter** verlängert auch Mitgefrorene. **Eisbrecher** (+15 % gegen Eingefrorene) und Eisnagel sind getrennt: Festgenagelte gelten nicht als eingefroren.
- Zweitzauber: Die gebundene Lanze bekommt die Form (ein Fächer, eine Wand, ein Frostkern). Als Auslöser für Feuer-Hauptzauber (Krit-Auslöser) macht Dampfstoß den Brand des Hauptzaubers zu einem Schlag.

### 7.2 Glutstrahl – Wege Hitze, Schwenk, Standfest

| Rang | Talent (ID) | Form | Voraussetzung | Wirkung (Startwerte) | Zweitzauber |
|---|---|---|---|---|---|
| 1 | Glutfaden (`beam_glutfaden`) | rund | – | +10 % Schaden | ja |
| 1 | Fernglut (`beam_fernglut`) | rund | – | +15 % Reichweite (380 → 437), mit Bündelung multipliziert | ja |
| 2 | Überhitzen (`beam_ueberhitzen`) | eckig | – | Bei voller Hitze (+100 %) steigt sie weiter bis +150 %, eine Stufe (+10 %) je 1 s statt je 0,5 s | ja (der gebundene Strahl erreicht es in 1 s nicht) |
| 2 | Übersprung (`beam_uebersprung`) | rund | – | Wechselt der Strahl das Ziel (auch weil es stirbt), behält er die Hälfte seiner Hitze | ja |
| 2 | Verankert (`beam_verankert`) | eckig | – | Stehst du 0,5 s still, kommt der Takt 20 % schneller (150 → 125 ms), bis du dich bewegst | nur Haupt |
| 3 | Glutausbruch (`beam_glutausbruch`) | eckig | Überhitzen | Erreicht der Strahl an einem Ziel die volle Hitze, bricht sie einmal je Ziel aus: alle Gegner im Umkreis 90 um das Ziel nehmen den Schaden von 5 Takten (mit Hitze) als vollen Treffer mit eigenem Krit-Wurf | ja |
| 3 | Streifglut (`beam_streifglut`) | eckig | Übersprung | Gegner, die die Linie zwischen dir und dem Ziel berühren (Breite 24), nehmen je Takt 30 % eines Takts ohne Hitze als Nebentakt (kein Krit, Zustand des Strahls), höchstens 6 Gegner je Takt | ja |
| 3 | Festbrennen (`beam_festbrennen`) | eckig | Verankert | Im Stand hält der Strahl sein Ziel: es ist 40 % langsamer, solange er es trifft (die stärkere Verlangsamung gilt, wie bei Nachdruck) | nur Haupt |
| 4 | **Prisma** (`beam_prisma`) | eckig | – | Zwei Nebenstrahlen mit je 35 % auf die zwei Gegner, die dem Ziel am nächsten sind (in Reichweite der Figur). Anders als Streulicht heizt **jeder Nebenstrahl auf eigenes Ziel und eigene Hitze** auf. Nebenstrahlen sind Nebentakte wie bei Streulicht (eigener Krit-Wurf, legen den Zustand des Strahls auf); mit Streulicht höchstens 4 Nebenstrahlen | ja |
| 4 | **Schweißbrenner** (`beam_schweissbrenner`) | eckig | – | Der Strahl wird zur Stichflamme: halbe Reichweite (190), ein Kegel von 30° zum Ziel, doppeltes Aufheizen (Stufe je 0,25 s). Jeder Gegner im Kegel nimmt den Takt mit der Hitze des Ziels; am Ziel wie bisher, die übrigen als Nebentakte wie Streulicht (eigener Krit-Wurf, Zustand), höchstens 8 je Takt | ja |
| 4 | **Leuchtfeuer** (`beam_leuchtfeuer`) | eckig | – | Der Strahl löst sich vom Ziel und kreist um dich (eine Runde in 2 s, mit Abklingzeitverringerung kürzer wie der Takt), volle Reichweite. Jeder Gegner, den er überstreicht, nimmt einen vollen Treffer mit dem Schaden von 5 Takten (ohne Hitze, eigener Krit-Wurf), höchstens einmal je Runde. Er brennt, solange ein Gegner in Reichweite ist; du bist nicht langsamer | eine halbe Runde |
| 5 | Brechung (`beam_brechung`) | rund | Prisma | Drei statt zwei Nebenstrahlen (mit Streulicht höchstens 5) | ja |
| 5 | Vorgewärmt (`beam_vorgewaermt`) | rund | Schweißbrenner | Wechselt der Brenner auf einen Gegner, der schon im Kegel war, behält er die volle Hitze (mit Übersprung sonst die Hälfte) | ja |
| 5 | Gegenlicht (`beam_gegenlicht`) | rund | Leuchtfeuer | Ein zweiter Strahl kreist gegenüber | ja |
| 6 | Hitzeschild (`beam_hitzeschild`) | rund | – | Bei voller Hitze nimmst du 15 % weniger Schaden (im selben Faktor wie Glaskern und Standhaft) | nur Haupt |
| 6 | Kühler Kopf (`beam_kuehler_kopf`) | rund | – | Beim Strahlen bist du 10 % statt 20 % langsamer | nur Haupt |
| 6 | Funkenhitze (`beam_funkenhitze`) | eckig | – | Jeder kritische Takt am Ziel bringt sofort eine Stufe Hitze (+10 %), höchstens 2 je Sekunde; Nebenstrahlen und Kegel nicht | ja |
| 7 | Meisterkarte (`beam_meisterkarte`) | eckig | – | Schaltet die seltene Karte der Form frei (siehe unten) | – |
| 8 | Funkenschritt (`beam_funkenschritt`) | eckig | – | Nach einem Blink beginnt der Strahl am nächsten Ziel mit voller Hitze (einmal je Blink) | nur Haupt |
| 8 | Wärmequelle (`beam_waermequelle`) | eckig | – | Jede volle Sekunde, die der Strahl dasselbe Ziel hält, heilt dich um 0,5 % deines Lebens, bei voller Hitze um 1 % (mit Leuchtfeuer: je Sekunde mit mindestens einem Treffer 0,5 %) | nur Haupt |

**Meisterkarten (Geltung `EMBER_BEAM`):** **Spektrum** (Prisma): Die Nebenstrahlen haben die beiden Elemente, die der Strahl nicht hat (beim Feuer-Strahl Frost und Blitz, mit Brechung der dritte wieder Feuer), und legen deren Zustand auf; Stufe 2: Nebenstrahlen 50 % statt 35 %. · **Plasmaflamme** (Schweißbrenner): Hitze bis +200 % (mit Überhitzen +250 %); Stufe 2: Mit dem Schweißbrenner bist du nicht langsamer. · **Feuermühle** (Leuchtfeuer): Überstrichene Gegner werden 40 px in Drehrichtung gestoßen (kein Aufprall); Stufe 2: eine Runde in 1,5 s statt 2 s.

**Zusammenspiel:**
- Runen: **Bündelung** beschleunigt das Aufheizen weiter (mit Schweißbrenner multipliziert, Reichweiten-Abzug auch für den Kegel); mit Leuchtfeuer heizt nichts, Bündelung kürzt dort nur die Reichweite (Hinweis im Talente-Screen). **Streulicht** und Prisma zählen zusammen (Obergrenze oben). Wechsel-Runen ändern das Element des Strahls; Spektrum nimmt dann die zwei übrigen.
- Glutstrahl-Regel „ein Takt je Sekunde ist ein Treffer“ (PRD 5, Nachbesserung 2) bleibt; Glutausbruch und Leuchtfeuer machen volle Treffer, haben aber je Ziel bzw. je Runde eine Grenze.
- Berufungen: **Pyromant** – Glutausbruch und Leuchtfeuer sind volle Feuer-Treffer und legen Brand wie jeder Treffer. **Sturmrufer**: Donnerschlag zählt Takte (je Sekunde gedeckelt, unverändert).
- Kunstwerk **Schmelzpunkt** und Hitze stapeln getrennt (Stapel je Treffer, Hitze je Zeit).
- Zweitzauber: Der gebundene Strahl brennt 1 s und erreicht keine volle Hitze (höchstens +20 %, mit Schweißbrenner +40 %): Überhitzen und Glutausbruch greifen dort nicht, Karten des Laufs ohnehin nicht. Prisma, Schweißbrenner und Streifglut wirken voll. Gebundenes Leuchtfeuer: eine halbe Runde um die Figur.

### 7.3 Glutgeister – Wege Meute, Opfer, Wächter

| Rang | Talent (ID) | Form | Voraussetzung | Wirkung (Startwerte) | Zweitzauber |
|---|---|---|---|---|---|
| 1 | Glutkrallen (`spirits_glutkrallen`) | rund | – | +10 % Schaden | ja |
| 1 | Langlebig (`spirits_langlebig`) | rund | – | Geister leben ein Drittel länger (12 → 16 s, mit Opferglut 6 → 8 s) | ja (6 → 8 s) |
| 2 | Jagdfieber (`spirits_jagdfieber`) | eckig | – | Tötet ein Stoß sein Ziel, kommt der nächste Angriffstakt 25 % früher (einmal je Takt) | ja |
| 2 | Brandopfer (`spirits_brandopfer`) | eckig | – | Jeder Stoß kostet den Geist 1 s Lebensdauer und macht dafür 40 % mehr Schaden | ja |
| 2 | Schutzgeist (`spirits_schutzgeist`) | eckig | – | Stöße an Gegnern, die höchstens 100 px von dir entfernt sind, stoßen sie 50 px von dir weg | ja |
| 3 | Weiterjagen (`spirits_weiterjagen`) | eckig | Jagdfieber | Tötet ein Stoß sein Ziel, stürzt sich der Geist sofort auf den nächsten Gegner im Umkreis 120 und stößt noch einmal mit 50 % (einmal je Geist und Takt, löst kein weiteres Weiterjagen aus) | ja |
| 3 | Trauerglut (`spirits_trauerglut`) | eckig | Brandopfer | Erlischt ein Geist, machen alle übrigen 5 s lang 15 % mehr Schaden; stapelt bis 3, jeder Stapel mit eigener Zeit | ja |
| 3 | Geisterwacht (`spirits_geisterwacht`) | rund | Schutzgeist | Je lebendem Geist (auch ausgelösten) nimmst du 3 % weniger Schaden, höchstens 15 % | nur Haupt |
| 4 | **Geisterschwarm** (`spirits_schwarm`) | eckig | – | Jeder Geist macht 60 % Schaden. Dafür ruft jeder Kill eines Geists einen weiteren Geist für 6 s, höchstens so viele wie deine Geister (Obergrenze 12 zusammen); der Schwarm wächst im Gedränge | ja |
| 4 | **Koloss** (`spirits_koloss`) | eckig | – | Ein einziger großer Geist mit dem Schaden aller (Zahl der Geister × Stoß, mit den Preisen von Rudel), sein Stoß trifft alle Gegner im Umkreis 50 um das Ziel. Mehr Geister (Rudel, Geisterschar, Erbe) machen ihn stärker statt zahlreicher. Lebensdauer und Neubildung wie ein Geist | der ausgelöste Geist ist ein kleiner Koloss mit 1 Geist |
| 4 | **Irrlichter** (`spirits_irrlichter`) | eckig | – | Die Geister stürzen sich nicht, sondern schießen aus ihrer Bahn um dich je Takt eine Glutkugel (Tempo 500), die das erste Ziel trifft; Umkreis +25 % (320 → 400). Mit Erbe zählen die Kugeln als Geschosse wie bisher die Stöße (*) | ja |
| 5 | Übermacht (`spirits_uebermacht`) | rund | Geisterschwarm | Jeder Stoß auf einen Gegner, den in diesem Takt schon ein anderer Geist getroffen hat, macht 15 % mehr je Treffer davor, höchstens +60 % | ja |
| 5 | Stampfen (`spirits_stampfen`) | rund | Koloss | Der Stoß des Koloss trifft im Umkreis 80 statt 50 und stößt Getroffene 40 px weg | ja |
| 5 | Zwielicht (`spirits_zwielicht`) | rund | Irrlichter | Tötet eine Kugel ihr Ziel, fliegt sie zum nächsten Gegner weiter und trifft ihn mit 60 % (einmal je Kugel) | ja |
| 6 | Sammelgeister (`spirits_sammelgeister`) | rund | – | Geister sammeln EP- und Gold-Kugeln im Umkreis 80 um sich auf (sie fliegen zu dir wie mit dem Magneten) | ja |
| 6 | Feuertaufe (`spirits_feuertaufe`) | eckig | – | Der erste Stoß eines neu gebildeten Geists macht 200 % (auch nach Wiederkehr und für Geister des Schwarms) | ja |
| 6 | Glutfährte (`spirits_glutfaehrte`) | eckig | – | Gegner, die ein Geist auf seinem Sturz durchquert (Linie Geist → Ziel, Breite 30), nehmen 30 % eines Stoßes als Nebentakt (kein Krit, Brand wie ein Stoß); mit Irrlichtern zieht die Kugel die Fährte. Höchstens 4 Gegner je Sturz | ja |
| 7 | Meisterkarte (`spirits_meisterkarte`) | eckig | – | Schaltet die seltene Karte der Form frei (siehe unten) | – |
| 8 | Geistersprung (`spirits_geistersprung`) | eckig | – | Nach einem Blink stoßen alle Geister sofort auf die Gegner am Zielpunkt (der Takt wird vorgezogen, einmal je Blink) | nur Haupt |
| 8 | Letztes Geleit (`spirits_letztes_geleit`) | eckig | – | Unter 35 % Leben heilt jeder Stoß dich um 0,5 % deines Lebens, höchstens 3 % je Takt | nur Haupt |

**Meisterkarten (Geltung `EMBER_SPIRITS`):** **Funkenmeer** (Geisterschwarm): Erlischt ein Geist, zerfällt er in zwei Funken, die je einen Stoß mit 50 % auf die nächsten Gegner machen; Stufe 2: Der Schwarm darf dreimal so viele Geister rufen wie du hast (Obergrenze 16). · **Titan** (Koloss): Der Koloss erlischt nicht mehr (Opferglut und Wiederkehr lassen ihn weiter explodieren und sofort neu stehen); Stufe 2: +25 % Schaden. · **Lichterbrut** (Irrlichter): Jede Kugel, die trifft, lässt für 3 s ein kleines Irrlicht am Ort, das jeden Takt eine Kugel mit 30 % schießt, höchstens 4; Stufe 2: 5 s, 45 %, höchstens 6.

**Zusammenspiel:**
- Runen: **Rudel** und **Geisterschar** geben mehr Geister (beim Koloss mehr Schaden), **Opferglut** kürzt die Lebensdauer (Brandopfer kürzt weiter, Trauerglut und Feuertaufe lohnen sich damit mehr). Langlebig verlängert proportional.
- Berufung **Seelenrufer**: **Erbe** wirkt auf Stöße wie bisher; bei Irrlichtern sind die Kugeln Geschosse (Durchbohren, Glutbersten, Schnelle Geschosse); beim Koloss explodiert mit Glutbersten jeder Stoß im Umkreis. **Wiederkehr** und **Rascher Atem** machen Feuertaufe häufiger. **Weiter Ruf** gilt für Irrlichter zusätzlich.
- Schlüsselknoten **Herdenführer**: Alle Treffer aus diesem Baum (Fährte, Weiterjagen, Kugeln, Funken, Lichterbrut) tragen `SOURCE_EMBER_SPIRITS` und zählen als Begleiter.
- Kunstwerk **Glutorbit** (Steine kreisen um dich) und Irrlichter (schießen aus der Bahn) bleiben getrennt.
- Zweitzauber: Der ausgelöste Geist (6 s) nimmt die Form an; Geisterwacht zählt ihn mit, Geistersprung und Letztes Geleit nicht (nur Haupt). Ein ausgelöster Geisterschwarm ruft für Kills keine weiteren Geister, wenn die Obergrenze erreicht ist.

### 7.4 Runenmine – Wege Sprengkraft, Minenfeld, Köder

| Rang | Talent (ID) | Form | Voraussetzung | Wirkung (Startwerte) | Zweitzauber |
|---|---|---|---|---|---|
| 1 | Schwarzpulver (`mine_schwarzpulver`) | rund | – | +10 % Schaden | ja |
| 1 | Stolperdraht (`mine_stolperdraht`) | rund | – | Kontaktkreis der Minen +50 % (22 → 33) | ja |
| 2 | Hohlladung (`mine_hohlladung`) | eckig | – | Der Gegner, der die Mine durch Berührung auslöst, nimmt doppelten Schaden (bei Zündung durch Höchstzahl, Kette oder Zeit: keiner) | ja |
| 2 | Minenwurf (`mine_minenwurf`) | eckig | – | Die Mine landet nicht unter dir, sondern bis 120 px weit zum nächsten Gegner hin | ja (liegt schon am Ziel) |
| 2 | Lockrune (`mine_lockrune`) | eckig | – | Scharfe Minen locken Gegner im Umkreis 140 an: Sie laufen auf die nächste Mine zu statt auf dich (auch Fernkämpfer; Dungeon-Bosse nicht) (*) | ja |
| 3 | Nachbeben (`mine_nachbeben`) | eckig | Hohlladung | 0,5 s nach der Explosion bebt der Boden im 1,5-fachen Umkreis noch einmal mit 40 % (eigener Krit-Wurf, voller Treffer) | ja |
| 3 | Nachschub (`mine_nachschub`) | eckig | Minenwurf | Zündet eine Mine durch Berührung, ist die nächste sofort gelegt (die Abklingzeit endet), höchstens einmal je Sekunde | nur Haupt |
| 3 | Fesselrune (`mine_fesselrune`) | eckig | Lockrune | Gegner, die die Explosion überleben, stehen 1 s still (Elite 0,5 s, Dungeon-Bosse nicht) | ja |
| 4 | **Springmine** (`mine_springmine`) | eckig | – | Scharfe Minen springen den nächsten Gegner im Umkreis 160 an (300 px/s) und explodieren bei Berührung; ohne Gegner in Reichweite bleiben sie liegen | ja |
| 4 | **Glyphenkreis** (`mine_glyphenkreis`) | eckig | – | Jedes fünfte Legen legt zusätzlich einen Ring aus vier kleinen Minen (Abstand 70, je 40 % Schaden, Umkreis 60, eigene Obergrenze 8, zählen nicht zur Höchstzahl) | eine Mine ohne Ring |
| 4 | **Zeitbombe** (`mine_zeitbombe`) | eckig | – | Minen zünden nicht bei Berührung, sondern 3 s nach dem Legen, mit 250 % Schaden; Kettenzündung zündet sie früher | ja |
| 5 | Doppelsprung (`mine_doppelsprung`) | rund | Springmine | Nach der Explosion springt die Mine noch einmal zum nächsten Gegner im Umkreis 160 und explodiert dort mit 60 % | ja |
| 5 | Runenzirkel (`mine_runenzirkel`) | rund | Glyphenkreis | Jedes dritte statt jedes fünfte Legen legt den Ring | nur Haupt |
| 5 | Pechfalle (`mine_pechfalle`) | rund | Zeitbombe | Gegner im Umkreis einer tickenden Zeitbombe sind 30 % langsamer (die stärkere Verlangsamung gilt) | ja |
| 6 | Fernzünder (`mine_fernzuender`) | eckig | – | Liegt eine scharfe Mine 3 s unberührt, zündet sie, sobald ein Gegner im doppelten Explosionsumkreis ist (Zeitbombe: wirkt nicht) | ja |
| 6 | Minenläufer (`mine_minenlaeufer`) | rund | – | Läufst du über eine eigene Mine, bist du 1,5 s lang 25 % schneller (sie zündet nicht) | nur Haupt |
| 6 | Dichtes Feld (`mine_dichtes_feld`) | rund | – | +2 Minen gleichzeitig (6 → 8) | nur Haupt |
| 7 | Meisterkarte (`mine_meisterkarte`) | eckig | – | Schaltet die seltene Karte der Form frei (siehe unten) | – |
| 8 | Letzte Reserve (`mine_letzte_reserve`) | eckig | – | Unter 35 % Leben ist jede neue Mine sofort scharf und macht 25 % mehr Schaden | nur Haupt |
| 8 | Eingegraben (`mine_eingegraben`) | eckig | – | Stehst du 0,5 s still, legst du Minen 30 % schneller, bis du dich bewegst | nur Haupt |

**Meisterkarten (Geltung `RUNE_MINE`):** **Bombardement** (Springmine): Jede Springmine teilt sich beim Sprung in zwei, die verschiedene Gegner anspringen, je 60 %; Stufe 2: je 80 %. · **Glyphenbann** (Glyphenkreis): Gegner im Inneren eines Rings stehen still, bis eine Mine des Rings zündet (höchstens 2 s); Stufe 2: kleine Minen 60 % statt 40 %. · **Zweitzündung** (Zeitbombe): Nach der Explosion legt die Zeitbombe an derselben Stelle einmal eine neue mit 50 %; Stufe 2: mit 100 %.

**Zusammenspiel:**
- Runen: Die Flächen-Runen wirken auf jede Explosion dieses Baums (auch Nachbeben, kleine Minen, Doppelsprung). **Strudel** zieht wie bisher zur Mitte; Lockrune ist kein Zug, sondern ein Laufziel – zieht Strudel, gilt der Zug. **Kettenzündung** zündet auch Zeitbomben und kleine Minen (die Kette bleibt eine Breitensuche, jede Mine einmal). **Pulsieren** verkürzt das Legen und damit auch die Zahl bis zum Ring. **Verweilen** legt an jeder Explosion Boden wie bisher.
- Runenwörter: **Mahlstrom** (Strudel → Sammellinse) und **Weltenherz** (Ausdehnung → Verweilen → Pulsieren) wirken auf alle Explosionen und Böden des Baums.
- Berufung **Runenmeister**: Fünfter Platz und Wortgewalt geben mehr Flächen-Runen; keine eigene Regel mit den Talenten.
- Lockrune, Minenwurf und Fernzünder lösen das Problem aus PRD 5 Etappe 4 („Fernkämpfer laufen selten auf Minen“) auf drei Wegen; jeder Weg hat genau eine Antwort.
- Zweitzauber: Die ausgelöste Mine liegt am Ziel und nimmt die Form an (springt, tickt); Glyphenkreis zählt nur das Legen des Hauptzaubers.

### 7.5 Dopplungs-Prüfung Block B

Geprüft gegen Runen (Unterstützung, Auslöser, auslösende), Runenwörter, Verderbnis-Boni, Kunstwerke, Karten (`label` in `dungeon_abilities.tres`), Schlüsselknoten, Meisterschaften, Berufungen, Stabeigenschaften, Relikte, Feuerball- und Block-A-Talente (Namen und Texte aus den `.tres`, gelesen am 05.12.2026). Alle Zeilen sind an Namen und Texten der Configs geprüft, nicht am Code; was an Mechanik angenommen ist, steht mit „(*)“ in 7.0 bis 7.4.

| Talent | Ähnlich zu | Entscheidung |
|---|---|---|
| Eisspeer-Fächer (Form) | Rune Mehrfachprojektile (Fächer auseinander) | **geschärft:** läuft im Ziel zusammen (Einfrieren und Zersplittern am selben Ziel) |
| Frostkern (Form) | Rune Glutbersten, Runenwort Wintergrab, Rune Zeitzünder | **geschärft:** platzt in Kälte ohne Schaden; Schaden erst mit Kernsplitter über Zersplittern |
| Prisma (Form) | Rune Streulicht | **geschärft:** eigene Hitze je Nebenstrahl, kein Preis; zusammen gedeckelt |
| Schweißbrenner (Form) | Rune Bündelung | **geschärft:** Kegel statt Strahl; doppeltes Aufheizen bleibt (Daniels Form), multipliziert mit Bündelung |
| Schwarm → Geisterschwarm (Form) | Rune Rudel, Seelenrufer Geisterschar; Dungeon-Modifikator „Schwarm“ | **geschärft und umbenannt:** wächst mit Kills auf Zeit, statt fest mehr Geister |
| Eisnagel, Gletscher, Eiskerker, Fesselrune, Glyphenbann | Karte Schwarzes Loch (Festhalten) | bleibt: dieselbe Mechanik (`EnemyTalentMarks`) an anderen Zaubern, wie Brandung den Aufprall nutzt |
| Schockfrost | Sturmrufer Sturmfront (Schock springt über), Feuerball Lauffeuer | bleibt: nur Gegner mit halber Kälte, springt nicht weiter |
| Splitterkette, Kernsplitter | Frostweber Scherbenregen | bleibt: Regen zählt Auftauen/Tod, Splitterkette zersplittert Eingefrorene; Regen löst keine Splitterkette aus |
| Ewiges Eis | Frostweber Langer Winter | bleibt: Gegenrichtung (kürzerer Schutz statt längeres Eis) |
| Glaseis | Frostweber Eisbrecher (+15 % gegen Eingefrorene), Scherbenregen | bleibt: macht andere Quellen zu Auslösern des Zersplitterns, kein Schadenszuschlag |
| Frostsaat | Feuerball-Form Glutsamen (Pfütze je Treffer) | bleibt: Falle, die einfriert, kein Schaden |
| Bruchkante | Frostweber Scherbenregen | bleibt: an das Schmelzen der Wand gebunden |
| Vorgewärmt | Übersprung (eigener Baum) | bleibt: Vertiefung der Form, volle statt halbe Hitze nur im Kegel |
| Eisgeburt | Feuerball-Kunstwerk Glutsprung, Relikt Seelenkette (*) | bleibt: Quelle ist ein eingefrorener Toter, Grenze 2 je Sekunde |
| Notfrost, Letztes Geleit, Letzte Reserve | Letzte Glut, Letzter Schlag, Letzter Funke, Letzte Bastion (alle unter x % Leben) | bleibt: dieselbe Schwelle 35 % wie Letzter Schlag; „Am Abgrund“ macht sie dauerhaft, das ist gewollt |
| Überhitzen, Plasmaflamme | Rune Bündelung | bleibt: Höchstwert statt Tempo |
| Verankert, Eingegraben | Ruhige Hand, Auge des Sturms, Ruhepol | bleibt: gemeinsame Regel „im Stand“ (seit 0,5 s nicht bewegt, wie Ruhige Hand) |
| Festbrennen, Pechfalle | Nachdruck, Gegenwind, Unterkühlung | bleibt: die stärkere Verlangsamung gilt |
| Hitzeschild, Geisterwacht | Standhaft, Karte Glutpanzer, Glaskern | bleibt: multipliziert im Schadensfaktor der Figur |
| Funkenhitze | Meisterschaft Geduld, Kunstwerk Krit-Glut | bleibt: Krit gibt Hitze, nicht Krit-Chance oder Abklingzeit |
| Wärmequelle | Zähes Feuer, Verderbnis Blutquell | bleibt: Heilung je Sekunde am Ziel statt je Gegner oder Kill |
| Glutkrallen | Seelenrufer Seelenband (+10 % Begleiter) | bleibt (wie Hochspannung neben Aufgeladen): Rang-1-Wert jedes Baums |
| Langlebig | Rune Opferglut (kürzer) | bleibt: Gegenrichtung, proportional |
| Jagdfieber, Nachsetzen, Nachschub | Restladung, Meisterschaft Zweite Chance, Kunstwerk Krit-Glut | bleibt: an Kills bzw. Berührung gebunden |
| Brandopfer, Trauerglut, Feuertaufe | Opferglut, Wiederkehr | bleibt: ergänzen das Erlöschen, explodieren selbst nicht |
| Weiterjagen, Zwielicht | Kunstwerk Glutsprung, Erbe + Durchbohren | bleibt: einmal je Geist bzw. Kugel |
| Übermacht | Kunstwerk Schmelzpunkt, Feuerball-Talent Brennpunkt | bleibt: zählt nur innerhalb eines Takts, verfällt sofort |
| Sammelgeister | Relikt Magnetstein, Aufsammelradius | bleibt: sammelt am Ort der Geister, nicht um die Figur; löst Funkenseelen aus (gewollt) |
| Glutfährte, Streifglut | Kunstwerk Phasenglut (Spur), Gewitterwand (Linie) | bleibt: Takte auf der Linie, gedeckelt |
| Lichterbrut | Kunstwerk Spiegelbild, Glutorbit | bleibt |
| Funkenmeer | Karte Funkenseelen (Funken aus EP-Kugeln) | bleibt: Funken aus erlöschenden Geistern |
| Hohlladung | Meisterschaft Volltreffer (+20 % erstes Ziel eines Geschosses) | bleibt: Minen sind keine Geschosse; ×2 nur am Auslöser |
| Nachbeben | Zwillingspuls, Karte Nachhall | bleibt: zweiter Schlag am selben Ort |
| Zeitbombe (Form) | Rune Zeitzünder | bleibt (Daniels Form): Zeitzünder passt nur zu Geschossen, beide treffen sich nie |
| Lockrune | Strudel, Sog, Aschenwirbel (Zug) | bleibt: Laufziel statt Zug; Zug gewinnt |
| Fernzünder, Minenwurf | – | ohne Überschneidung |
| Dampfstoß, Reifbahn, Klirrkälte, Koloss, Irrlichter, Leuchtfeuer, Gegenlicht, Feuermühle, Spektrum, Springmine, Doppelsprung, Bombardement, Glyphenkreis, Runenzirkel, Zweitzündung, Stolperdraht, Dichtes Feld, Minenläufer, Kühler Kopf, Fernglut, Übersprung, Glutausbruch, Funkenschritt, Geistersprung, Schutzgeist, Stampfen, Titan, Polarwind, Eiskerker, Frostkaskade, Sternfächer, Brechung | – | ohne Überschneidung |
| Fluchtspeer, Fluchtmine (Entwurf: Lanze beim Blink, Mine am Blink-Startpunkt) | Blink-Auslöser mit gebundenem Zauber | **verworfen**, ersetzt durch Eisgeburt und Letzte Reserve |
| Messerscharf, Splitterflug, Permafrost, Fächerflamme (Entwurf: reine Werte) | – | **verworfen** (nur Zahlen), ersetzt durch Glaseis, Frostsaat, Bruchkante, Vorgewärmt |

**Namen:** Alle 88 neuen Namen (je Baum 19 Talente ohne „Meisterkarte“, dazu 12 Karten) sind per Skript gegen alle `display_name`, `notable_name`, `label`, `name`, `title` und `term` der Configs geprüft: Keiner gleicht einem vorhandenen, keiner steckt in einem vorhandenen, und kein vorhandener Name steckt in einem neuen – außer Elementen, Zuständen, Tags und Begriffen, die nie verdeckt werden (Frost, Feuer, Brand, Schock, Kette, Falle, Sprung, Schutz, Weite), und zwei Fällen, die Etappe 13 gegen das Verdecken der Enzyklopädie prüft: „Schwarm“ (Dungeon-Modifikator) in Geisterschwarm, „Quell“ (großer Knoten des Passivbaums) in Wärmequelle. Neue Namen untereinander überschneiden sich nicht.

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
| 8 | B | Version 2 dieses PRDs: alle Talente der vier Bäume ausschreiben (Abschnitt 7), Dopplungs-Prüfung gegen PRD 1–6 (7.5), Etappen 9–13 präzisieren | Freigabe durch Daniel; bis dahin vorläufig freigegeben durch Claude Code im Auftrag |
| 9 | B | **Frostlanze** Ränge 1 bis 8 und drei Meisterkarten, in zwei Teilen mit je eigenen Commits (Teil 1: Ränge 1–3, Baum mit leeren Plätzen; Teil 2: Ränge 4–8, Karten). `FrostLanceTalents` am Tally und an `EffectiveAbilityStats`, Texte in `FrostLanceTalentTexts` an `UpgradeStrengthTexts`, Effekte in `src/config/mastery/effects/`, `frost_lance_mastery.tres` + `frost_lance_glyph_layout.tres`, `Scope.FROST_LANCE` (12). Formen in einer neuen reinen Klasse (z. B. `FrostLanceForms`: Fächer im Bogen, Kälte-Platzen), Eiswand als Feld neben `EmberPuddleField` (z. B. `IceWallField`); Festhalten über `EnemyTalentMarks`. `FireballFlight` und `PlayerVitals` (an der gdlint-Grenze von 20 öffentlichen Funktionen) bekommen keine neue öffentliche Funktion (Variablen wie `is_lance`); `DungeonFireballShots` (486 Zeilen) nur über Hilfsklassen erweitern. Neue Trefferquellen (Nebentakt der Wand, Dampfstoß, Eisgeburt, Scherben von Splitterkette, Glaseis und Bruchkante, Kälte ohne Schaden von Reifbahn, Frostkern und Frostkaskade) setzen ihr Element (Frost, auch bei 0 Schaden) und stehen in `HIT_SOURCES` | Je Talent ein Test aus der Config nachgerechnet; je Form ein Test (Fächer trifft dasselbe Ziel, zersplittert an der zweiten Lanze; Wand hält und schmilzt, höchstens 3; Frostkern ohne Schaden im Umkreis); Grenzen (Splitterkette 4, Kernsplitter 6, Fächer 15/25, Eisgeburt 2/s, Frostsaat 3); Schockfrost springt nicht weiter; mit Blitzwechsel tun Frost-Talente nichts und der Screen sagt es; gebundene Lanze mit Form, ohne Notfrost/Nachsetzen; Karten nur mit Form und Frostlanze als Start-Zauber; `test_dungeon_info_talents` zählt fünf Abschnitte; Kartenlisten (`test_dungeon_abilities_config`, `test_upgrade_strength_texts`) |
| 10 | B | **Glutstrahl** wie Etappe 9 (`EmberBeamTalents`, `EmberBeamTalentTexts`, `ember_beam_mastery.tres`, `Scope.EMBER_BEAM` 13). Hitze-Obergrenze und Übersprung in `EmberBeamChannel`; Formen in einer reinen Klasse (z. B. `EmberBeamForms`: Nebenstrahlen mit eigener Hitze, Kegel, kreisende Linie als Kreis-Mathematik); Funkenhitze, Verankert, Festbrennen, Hitzeschild, Kühler Kopf, Wärmequelle im `EmberBeamStartSpell` bzw. über den `DungeonSpellcaster` (639 Zeilen). Spektrum setzt das Element je Nebenstrahl (`test_ability_hit_elements`) | Je Talent ein Test; Überhitzen und Plasmaflamme an ihrer Grenze; Glutausbruch einmal je Ziel; Leuchtfeuer einmal je Gegner und Runde, Runde mit Abklingzeitverringerung kürzer; Takt oder Treffer je Quelle richtig (`is_minor_tick`); Prisma + Streulicht höchstens 4 (Brechung 5); Kegel höchstens 8 je Takt; gebundener Strahl 1 s mit Form; Karten nur mit Form und Start-Zauber |
| 11 | B | **Glutgeister** wie Etappe 9 (`EmberSpiritsTalents`, `EmberSpiritsTalentTexts`, `ember_spirits_mastery.tres`, `Scope.EMBER_SPIRITS` 14). Lebensdauer, Brandopfer, Trauerglut, Feuertaufe in `EmberSpiritPack`/`CompanionShape`; Geisterschwarm nutzt die Geister auf Zeit wie `TriggeredSpirits`; Kugeln der Irrlichter als eigene kleine Geschoss-Liste in Kreis-Mathematik (nicht über `DungeonFireballShots`, außer mit Erbe). Sammelgeister braucht die EP- und Gold-Kugeln des Laufs: über eine Hilfsklasse am Beute-Code, `dungeon_world.gd` (956) wächst nicht. Alle Treffer tragen `SOURCE_EMBER_SPIRITS` (Herdenführer) | Je Talent ein Test; Geisterschwarm wächst nur mit Kills und bis zur Grenze 12; Koloss rechnet den Schaden aller (mit Rudel-Preis); Irrlichter mit und ohne Erbe; Glutfährte höchstens 4 je Sturz; Herdenführer verdoppelt alle Quellen des Baums; gebundener Geist mit Form; Karten nur mit Form und Start-Zauber |
| 12 | B | **Runenmine** wie Etappe 9 (`RuneMineTalents`, `RuneMineTalentTexts`, `rune_mine_mastery.tres`, `Scope.RUNE_MINE` 15). Springen, Ticken und Ring in `RuneMine`/`RuneMineField`; Lockrune als Laufziel über `EnemyTalentMarks` in `DungeonEnemy.move` (wie das Festhalten). Danach hat jeder der sieben Zauber einen Baum: Die Tests für „Zauber ohne Baum“ (heute auf der Runenmine, Etappe 2) bekommen einen Test-Pool ohne diesen Baum | Je Talent ein Test; je Form (Sprung, Ring höchstens 8 kleine Minen, Zeitbombe 3 s, Kettenzündung zündet sie früher); Lockrune und Strudel zusammen (Zug gewinnt); Fernzünder; Akzeptanzkriterium 6 |
| 13 | B | **Optik der zwölf Formen** (eigene Shader/Partikel, nicht umgefärbt; Regel „Optik Highend“), Vorschau im Talente-Screen (je Zauber ein Zweig in `TalentFormPreview._build`/`_find_ability`), Glyphen-Farben und Hintergründe je Baum (7.0, mit `ui-ux-pro-max`), Regeln-Fenster und Enzyklopädie (kommen aus `TalentInfoBuilder` von selbst; Verdecken der neuen Namen prüfen: „Schwarm“, „Quell“), Ergebnis-Bildschirm (schon je Zauber), CHANGELOG | Bilder, Bildzeit mit `tools/benchmark_spell_load.gd` je Zauber mit seinen Formen (höchstens 10 % schlechter); **Daniels Blick** |

---

## 11. Akzeptanzkriterien

1. Kills mit Kettenblitz und Pulsschlag schalten Ränge in ihrem eigenen Baum frei; der Feuerball-Baum ist unverändert.
2. Jeder der beiden Bäume hat acht Ränge, eine Formwahl mit drei sichtbar verschiedenen Formen und je Form eine Vertiefung und eine Meisterkarte.
3. Je Rang ist genau eine Option wählbar; Umskillen kostet Gold.
4. Der Talente-Screen zeigt je besessenem Zauber einen Baum mit eigener Akzentfarbe.
5. Die gemessene Stärke aller Referenzfiguren ist unverändert, der Budget-Test grün.
6. Nach Block B hat jeder der sieben Zauber einen Baum.
7. Jeder der vier Bäume aus Block B hat acht Ränge, drei sichtbar verschiedene Formen, je Form eine Vertiefung und eine Meisterkarte, wie in Abschnitt 7 beschrieben; kein Talent doppelt eine Rune, ein Runenwort, eine Karte, ein Kunstwerk, einen Schlüsselknoten, eine Meisterschaft oder eine Berufung (7.5).

---

## 12. Annahmen (von Claude Code getroffen, bitte widersprechen, wenn etwas nicht passt)

| Nr. | Annahme | Warum |
|---|---|---|
| A3 | Dieselben Kill-Schwellen wie beim Feuerball. | Vorläufig, wie dort. |
| A4 | Die Talente der vier Zauber aus PRD 5 schreibe ich erst aus, wenn die Zauber spielbar sind. | Gute Talente beheben, was einem Zauber fehlt; das weiß man erst nach dem Spielen. **Erledigt mit Version 2:** Die Zauber laufen im Code; Daniel hat sie noch nicht gespielt. Die Talente greifen bekannte Schwächen auf (Runenmine gegen Fernkämpfer: Minenwurf, Lockrune, Fernzünder; Glutstrahl bremst: Kühler Kopf; Glutgeister ohne Schutz: Wächter-Weg). Werte nach Daniels Spieltest nachziehen. |
| A5 | Kills werden schon ab PRD 2 je Zauber gezählt. | Sonst ginge der Fortschritt zwischen PRD 2 und PRD 6 verloren. |

---

## 13. Offene Fragen an Daniel

Keine offenen Fragen; beide Fragen sind am 03.12.2026 beantwortet (Abschnitt 0): Talente vorerst nicht im Boss-Kampf, acht Ränge.

**Zur Prüfung durch Daniel (Version 2, vorläufig freigegeben durch Claude Code im Auftrag):** Abschnitt 7 gilt für die Etappen 9 bis 13, bis Daniel etwas ändert. Am wichtigsten zu prüfen: die fünf geschärften Formen (Eisspeer-Fächer läuft im Ziel zusammen, Frostkern platzt in Kälte ohne Schaden, Prisma mit eigener Hitze, Schweißbrenner als Kegel, Geisterschwarm wächst mit Kills statt „Schwarm“); Leuchtfeuer als Treffer je Runde (5 Takte) statt Dauer-Takt; Koloss mit dem Schaden aller; Lockrune (Gegner laufen auf Minen zu); Rang 1 je Baum mit „+10 % Schaden“ wie in Block A.
