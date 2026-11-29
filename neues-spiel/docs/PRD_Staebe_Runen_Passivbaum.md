# PRD – Stäbe, Runen und großer Passivbaum (Übernahme aus CFBTS)

**Projekt:** TheEndboss – Godot 4.7.2 (GDScript)
**Bereich:** Items (Waffe „Stab“), Formen-Inventar (Item-Bilder), Fähigkeiten (Runen am Feuerball), Passivbaum (neuer Aufbau), Balancing-Leiter
**Stand:** 29.11.2026 · Version 1.3 (alle Fragen beantwortet, neue Budget-Aufteilung eingetragen) · Entwurf von Claude Code nach dem Gespräch mit Daniel
**Gilt zusammen mit:** `CLAUDE.md` im Spielordner (Regeln 1–14), `PRD_Balancing_Leiter.md`, `PRD_Balancing_Leiter_Haertung.md`, `PRD_Sockel_Praegen.md`, `PRD_Feuerball_Talentbaum.md`. Bei Abweichungen gilt der Code.
**Vorbild:** das Schwesterprojekt CFBTS unter `C:\Programmieren\Privat\cfbts` (Passivbaum, Runen, gezeichnete Item-Bilder). CFBTS wird nur gelesen.
**Folge-PRD:** Es wird mehr Zauber als den Feuerball geben, zwischen denen man wählt (Daniel, 29.11.2026). Sie kommen als weitere Fertigkeits-Runen in einem eigenen PRD („Zauber“). Dieses PRD baut das System und genau eine Fertigkeits-Rune: den Feuerball. Was dafür schon vorbereitet ist, steht in 5.9.

> **Pfade:** Code liegt unter `res://src/...`. Namen und Pfade hier sind Vorschläge. Bestehende Strukturen erweitern, Abweichungen im Etappen-Bericht nennen.

---

## 0. Entscheidungen (Daniel, 29.11.2026)

| Thema | Entscheidung |
|---|---|
| Passivbaum | **Aufbau und Bedienung aus CFBTS** (Ringe, Cluster, Schlüsselknoten, Fassungen, Suche, Weg-Vorschau). Die Inhalte werden neu auf die Werte von TheEndboss geschrieben. Der neue Baum **ersetzt** den heutigen. |
| Runen und Karten | **Nebeneinander, entdoppelt.** Runen sind der feste Build vor dem Lauf, Level-up-Karten bleiben der Zufall im Lauf. Karten, die dasselbe tun wie eine Unterstützungs-Rune (**Mehrfachschuss, Durchschlag, Feuerring**), werden zu Runen und verlassen den Kartenpool. Die Talente bleiben am Feuerball. |
| Platz der Runen | **Im Stab.** Ein Stab hat 1 Platz für eine Fertigkeits-Rune und 1 bis 4 Plätze für Unterstützungs-Runen (nach Stabart und Qualität). Runen lassen sich wieder herausnehmen. **Nur ein Stab** liegt im aktiven Raster. |
| Power-Budget (F7) | **Neue Aufteilung, von Daniel am 29.11.2026 beschlossen:** „Stab und Runen“ ist eine eigene Quelle mit **15 %**. Die Grenzen sind dann **Ausrüstung 55 %, Talente 18 %, Passivbaum 12 %, Stab und Runen 15 %**. Stab und Runen sollen den Charakter **spürbar stärker** machen und die Spielweise ändern. Das ersetzt die erste Antwort vom selben Tag („Zahlen bleiben“), nachdem die Messung gezeigt hat, dass dafür kein Platz war (9.1). |
| Zauber | Es wird **mehrere Zauber zur Auswahl** geben. Die Auswahl ist die Fertigkeits-Rune im Stab. Die weiteren Zauber kommen **später in einem eigenen PRD**. |
| Item-Bilder | Die gezeichneten Item-Bilder aus CFBTS werden übernommen und **an die Rasterformen angepasst**; was fehlt, wird im selben Stil neu gezeichnet. Für Ausrüstung im Inventar ist der weich gezeichnete Stil gewünscht (F5). |
| Fassungen im Baum (F1) | Eine Fassung nimmt ein **1×1-Relikt** auf (7.7). |
| Runenstufen (F2) | **Drei Stufen über Verschmelzen**, 3 gleiche Runen werden 1 der nächsten Stufe. |
| Seelenhirte (F3) | Bekommt **erst mal kein** Ausrüstungsteil. Der Hirtenstab entfällt in diesem PRD. |
| Zielstärken (F4) | Dürfen geändert werden, wenn die Simulation es nahelegt, **nach Freigabe** der Vorher/Nachher-Tabelle. |
| Händler (F6) | Verkauft **erst mal** drei Runen der Stufe 1. |
| Stabeigenschaften | Jeder Stab hat **eine einzigartige Eigenschaft**, die Builds ermöglicht. Keine bloßen Zahlenwerte, sondern eine eigene Regel (4.4). |
| Entfernte Karten (F8) | Erst in Etappe 9 **messen**, dann mit Freigabe ausgleichen. |
| Verteidigung (F9) | **Kein** Verteidigungs-System vorerst. Defensiv bleibt es bei Leben, Regeneration und Lebensraub. |

> **Hinweis zu Regel 13:** Die Budget-Zahlen sind eingefroren und dürfen nur mit Daniels ausdrücklicher Entscheidung geändert werden. Diese Entscheidung liegt mit der Zeile „Power-Budget (F7)“ vor. Wann welche Zahl im Code umgestellt wird, steht in 9.4.

---

## 1. Ziel

1. **Der Build entsteht vor dem Lauf.** Heute ist der Feuerball fest verdrahtet, verändern lässt er sich nur über Talente und Zufallskarten. Mit Stab und Runen legt der Spieler selbst fest, wie sein Feuerball schießt.
2. **Die Waffe wird ein Item.** Der Slot `WEAPON` existiert, kein Item nutzt ihn. Stäbe füllen ihn, bringen die Runenplätze mit und haben je eine einzigartige Eigenschaft, um die sich ein Build drehen kann.
3. **Der Passivbaum wird eine echte Wahl.** Heute reichen 50 Punkte für 119 Knoten in 12 Gruppen. Der neue Baum hat rund 240 Knoten in drei Ringen, mit Suche und Weg-Vorschau.
4. **Man sieht, was ein Item ist.** Ausrüstung hat heute nur ein Farbquadrat in einer Zelle. Jedes Ausrüstungsteil bekommt ein Bild, das seine ganze Form füllt.
5. **Mehr Stärke, aber im Rahmen.** Ein voll ausgebauter Stab macht rund 2,3-mal so viel Schaden pro Sekunde. Dafür gibt es einen eigenen Budget-Anteil von 15 %; was Stab und Runen bringen, wird gemessen, und Bosse und Dungeon-Stufen werden nachgezogen.

**Grundprinzip:** Keine Zahl im Code, alle Werte in `.tres` mit deutschem `##`-Kommentar (Regel 8). Zufall nur über übergebenes RNG (Regel 5). Logik und Szenen in getrennten Commits (Regel 7). **Es kommen keine neuen Charakterwerte dazu** (Regel 9): Es bleibt bei den acht `Stats.StatKey`. Alles Neue wirkt über die vorhandenen `AbilityUpgradeEffect`-Klassen, mit zwei kleinen Erweiterungen (Abschnitt 5.4).

---

## 2. Ist-Stand (gelesen am 29.11.2026)

### 2.1 TheEndboss

| Bereich | Heute | Datei |
|---|---|---|
| Feuerball | Fest verdrahtet, das Wort „fireball“ steht in 138 Dateien. Im Dungeon schießt er automatisch auf den nächsten Gegner (`FireballAutoCast`), im Boss-Kampf per Maus (`fire`). Zwei getrennte Code-Wege. | `dungeon/dungeon_abilities.tres`, `fireball_config.tres`, `boss_arena.gd` |
| Zauber-Auswahl | Gibt es nicht. „Zauber aussuchen“ sind heute die Level-up-Karten im Lauf (Feuerwelle, Flammenmantel, Meteorschauer). | `unlocked_abilities.gd` |
| Reihenfolge der Effekte | Basis → Talente → Lauf-Upgrades, zusammengezählt in `AbilityEffectTally`. Im Boss-Kampf wirken nur die Schlüsselknoten des Passivbaums (`BossFireballBoost`), Talente und Karten nicht. Die Effekte des Passivbaums erreichen **nur den Feuerball** (`GameState.get_passive_fireball_effects()`), nicht Feuerwelle, Flammenmantel oder Meteorschauer. | `ability_stats.gd`, `boss_fireball_boost.gd` |
| Karten nur für den Feuerball | `multi_shot` (2 Stapel: +2 Feuerbälle bei ±30°, dann ±60°), `fireball_piercing` (3 Stapel, je +1 Gegner), `fireball_directional_ring` (4 Stapel bis 8 Richtungen), `fireball_base_damage_boost`, drei Meisterkarten. Die ersten drei stehen nur in `dungeon_abilities.tres` und in 8 Testdateien. | `dungeon/dungeon_abilities.tres` |
| Tags | `AbilityTag.Tag`: PROJECTILE 1, AREA 2, FIRE 4, AURA 8, MOVEMENT 16. Der Feuerball hat Projektil + Feuer. | `dungeon/ability_tag.gd` |
| Waffen | `GridEquipmentItemDef.EquipmentSlot.WEAPON` existiert, kein Item nutzt ihn. Es gibt keine festen Slots: Ein Item wirkt, wenn es im aktiven Raster liegt. | `grid_equipment_item_def.gd` |
| Formen | `ItemShape.rows` aus „X“ und „.“. Ausrüstung nutzt 1×1, 1×2, 2×1, L (3 Zellen), 3×1, 2×2, 2×3. Aktives Raster 8×6, wächst bis 8×8. Drehen und Spiegeln je Instanz. | `item_shape.gd`, `inventory_grid_config.tres` |
| Einzigartige Effekte | Gibt es schon als **Kunstwerk-Effekte**: 16 Stück (Zwillingsfeuer, Glutkern, Spiegelbild, Glutorbit …) auf Items der Qualität Kunstwerk, jeder wirkt höchstens einmal (`ArtworkEffectSet`). Sie stehen in keiner Stärke-Messung. | `crafting/artwork_effects/`, `crafting/forge_artwork_effects/` |
| Sockel | Relikte werden beim Juwelier **dauerhaft** auf Kopf, Schultern, Halskette und Ring geprägt und wirken nur im Dungeon. | `relics/socket_config.gd` |
| Item-Bilder | `ItemIconConfig`: ein Eintrag je `icon_ref` mit Platzhalterfarbe und optionalem Bild. Bilder haben nur Rohstoffe und Essenzen. Alle 31 Ausrüstungsteile teilen sich neun `icon_ref` („equip-chest“ …) ohne Bild. Das Raster zeichnet ein 28-px-Symbol in **eine** Zelle (Zellgröße 44 px). | `item_icon_config.gd`, `grid_item_view.gd` |
| Passivbaum | 12 Gruppen (8 innen, 4 außen), 119 Knoten plus Start, 7 Schlüsselknoten nur für den Feuerball. 1 Punkt je Charakter-Level, höchstes Level 51, also 50 Punkte nach 19 930 Kills. Zurücknehmen kostet nichts. Ansicht mit Ziehen und Zoomen, ohne Suche und Weg-Vorschau. | `meta/passive_tree.tres`, `domain/meta/passive_tree.gd`, `passive_tree_view.gd` |
| Balancing | `PlayerPower` misst den Feuerball ohne Upgrades. `PowerBreakdown` teilt in Grundwerte, Ausrüstung, Passivbaum, Talente. `PowerBudget` prüft die Figur „Endgear“ gegen 0,6 / 0,2 / 0,15; ein Test friert diese Zahlen ein. Sechs Referenzfiguren. Gemessen am 29.11.2026: Endgear hat Stärke 548 mit Ausrüstung 57,9 %, Passivbaum 11,0 %, Talente 19,9 %, Grundwerte 11,2 %. | `balancing/balancing_ladder.tres`, `tests/domain/balancing/test_power_budget_limits.gd` |
| Spielstand | `SCHEMA_VERSION = 26`. Level und Punkte werden aus den Kills berechnet, gespeichert sind nur `passive_nodes`. | `save_data.gd` |

### 2.2 CFBTS (Vorbild)

| Bereich | So ist es dort | Datei |
|---|---|---|
| Passivbaum | Aus Cluster-Definitionen erzeugt: 51 Cluster in drei Ringen, 14 Keystones am Außenrand, 6 Juwelenfassungen, Wege aus Attributknoten zwischen den Clustern. 80 Punkte. | `core/passive_tree.gd`, `data/passive_tree.json`, `data/balance.json` (Abschnitt `tree`) |
| Bedienung | Zoomen und Verschieben, Suchfeld mit Hervorhebung, Vorschau des kürzesten Wegs und der Wertänderung, Leuchten und Funken beim Vergeben. | `ui/tree_view.gd`, `ui/tree_window.gd` |
| Runen | Fertigkeits-Runen und Unterstützungs-Runen sind Items. Eine Unterstützung passt über Tags zu einer Fertigkeit und erhöht deren Manakosten. | `data/skills.json`, `data/supports.json`, `skills/skill_rules.gd` |
| Item-Bilder | **Im Code gezeichnet**, keine fremden Dateien: `Painter` zeichnet Flächen mit Umriss und Schattierung, `ItemIcons` setzt daraus Bilder in 64 logischen Pixeln zusammen, `ArtBaker` backt sie über einen `SubViewport` in Texturen. | `art/painter.gd`, `art/shapes.gd`, `art/item_icons.gd`, `art/weapon_parts.gd`, `art/figure_parts.gd`, `art/rune_glyphs.gd`, `art/art_baker.gd` |

**Was sich nicht 1:1 übertragen lässt:** CFBTS rechnet mit Attributen, Mana, Rüstung, Ausweichen, Widerständen und vier Schadensarten. TheEndboss hat acht Werte und kein Mana. Deshalb wird der **Aufbau** übernommen, nicht der Inhalt.

---

## 3. Scope

**In Scope:**
- Stäbe als Ausrüstung im Raster (6 Stäbe), fünf Stabeigenschaften, Ein-Stab-Regel, Starterstab.
- Runen: eine Fertigkeits-Rune (Feuerball), sieben Unterstützungs-Runen in je drei Stufen, Einsetzen und Herausnehmen, Wirkung im Dungeon und im Boss-Kampf, Quellen, Verschmelzen.
- Drei Karten verlassen den Kartenpool.
- Neuer Passivbaum: Generator, Inhalte (24 Cluster, 10 Schlüsselknoten, 4 Fassungen für Relikte), Bedienung.
- Gezeichnete Bilder für alle 31 Ausrüstungsteile, die 6 Stäbe und die Runen, über die ganze Form.
- Zwei Erweiterungen am Bestand: `DamageBonusEffect` (Abzüge, Tag-Filter, 5.4) und Passiv-Effekte für alle Fähigkeiten statt nur für den Feuerball (7.4).
- Balancing: Referenzfiguren, Power-Messung, Budget-Test, Simulation, neue Zielstärken zur Freigabe.
- Spielstand 26 → 27 mit Migration, Regeln-Fenster, Enzyklopädie, Dev-Werkzeuge.

**Out of Scope:**
- Weitere Fertigkeits-Runen und eine zweite aktive Fertigkeit (Zauber-PRD). Die leeren Plätze der Fähigkeitsleiste (`ability_secondary`, `ability_1` bis `ability_3`) bleiben leer.
- Den Feuerball aus den 138 Dateien herauslösen. Dieses PRD baut nur die Nahtstelle (Abschnitt 5.6).
- Neue Charakterwerte, Mana, Attribute, Schadensarten, Widerstände, Rüstung, Schild (Entscheidung F9).
- Andere Waffenarten als Stäbe.
- Bilder für Taschen, Stationen, Rahmen und Rohstoffe (Rohstoffe haben schon Bilder).
- Änderungen an Talenten, Relikten, Rahmen, Level-Kurve.

---

## 4. Stäbe

### 4.1 Regeln

- Ein Stab ist Ausrüstung mit `equipment_slot = WEAPON`. Er liegt im Raster wie jedes andere Teil und lässt sich drehen und spiegeln. Sein `StatBlock` ist in dieser Fassung leer; was ihn besonders macht, ist seine Eigenschaft (4.4).
- **Nur ein Stab im aktiven Raster.** Einen zweiten dort abzulegen wird abgelehnt (rote Vorschau, Meldung „Im aktiven Raster liegt schon ein Stab.“, Code `STAFF_ALREADY_ACTIVE`). Im Lager dürfen beliebig viele liegen. So lassen sich mehrere Stäbe mit verschiedenen Runen vorbereiten und tauschen.
- **Ohne Stab mit Fertigkeits-Rune startet kein Kampf.** Die Start-Knöpfe von Dungeon und Boss sind dann gesperrt und zeigen den Grund („Lege einen Stab mit einer Fertigkeits-Rune ins aktive Raster.“, Codes `RUN_NO_STAFF`, `RUN_NO_SKILL_RUNE`).
- **Kein Festfahren:** Der letzte Stab und die letzte Fertigkeits-Rune im Besitz lassen sich nicht zerstören, verkaufen oder einschmelzen (`STAFF_LAST_ONE`, `RUNE_LAST_SKILL`). Ein Stab mit Runen darin lässt sich ebenfalls nicht zerstören, verkaufen oder einschmelzen, bis die Runen heraus sind (`STAFF_HAS_RUNES`).
- Stäbe tragen **keine Relikt-Sockel** (`WEAPON` steht nicht in `SocketConfig.socket_slots`, das bleibt so). Essenzen geben ihnen keine zusätzlichen Runenplätze.
- Verbessern (`ItemUpgradeConfig`) gilt für Stäbe wie für andere Ausrüstung.

### 4.2 `StaffItemDef`

```gdscript
class_name StaffItemDef
extends GridEquipmentItemDef

@export_group("Runenplätze")
## Plätze für Unterstützungs-Runen ohne Qualitätsbonus (mindestens 0). Beispiel: 2.
@export var support_slot_count: int = 1
## Die einzigartige Eigenschaft des Stabs (Abschnitt 4.4). Leer = keine (Lehrlingsstab).
@export var staff_trait: StaffTraitDef
```

Der eine Platz für die Fertigkeits-Rune ist fest und steht nicht in der Config. `validate()` verlangt `equipment_slot == WEAPON`.

`StaffConfig` (`src/config/runes/staff_config.gd/.tres`):
- `extra_support_slots_by_quality: Array[int] = [0, 0, 0, 1, 1]` (Normal, Gut, Erlesen, Meisterwerk, Kunstwerk). Wirkt nur, wenn der Stab eine Qualität hat.
- `max_support_slots: int = 4`.
- `starter_staff_item_id = "novice_staff"`, `starter_skill_rune_id = &"fireball"`.

Die Zahl der Plätze wird wie bei den Relikt-Sockeln nie gespeichert, sondern berechnet (`StaffRules.support_slot_count_for(staff_def, quality_tier, config)`).

### 4.3 Die sechs Stäbe

Mehr Runenplätze kosten mehr Platz im Raster. **Stäbe haben keine Zahlenwerte**: Daniel will einzigartige Eigenschaften statt bloßer Werte. Was einen Stab ausmacht, sind seine Runenplätze und seine **Eigenschaft**.

| ID | Name | Herkunft | Form | Zellen | Plätze Unterstützung | Eigenschaft |
|---|---|---|---|---|---|---|
| `novice_staff` | Lehrlingsstab | Start, in jedem Spielstand | `X / X / X` | 3 | 1 | keine |
| `copper_staff` | Kupferstab des Lehrmeisters | Schmiede | `X / X / X` | 3 | 1 | Lehrmeister |
| `iron_staff_resonance` | Eisenstab der Resonanz | Schmiede | `X / X / X / X` | 4 | 2 | Resonanz |
| `iron_staff_volley` | Eisenstab der Salve | Schmiede | `X / X / X / X` | 4 | 2 | Salve |
| `warlock_staff` | Stab des Hexers | Warlock-Beute | `X / X / X / X` | 4 | 2 | Brennglas |
| `deathknight_staff` | Knochenzepter | Deathknight-Beute | `XXX / .X. / .X. / .X.` | 6 | 3 | Blutpakt |

- **Schmiede-Rezepte** (`SmithingRecipeDef`): Kupferstab aus Kupferbarren und Knochenstaub ab Schmiede-Level 1; die beiden Eisenstäbe aus Eisenbarren und Knochenstaub mit Level und Sperre wie die anderen Eisenteile (`PRD_Freischaltungen.md`). Mengen und XP wie ein Brustteil derselben Stufe.
- **Boss-Beute:** je ein Eintrag in der `BossLootTable`. `drop_chance` ist dort ein Gewicht, kein Prozentwert: Rüstungsteile haben 18 bis 20, Schmuck 1 (Warlock) bis 3 (Deathknight). Stäbe bekommen als Startwert das Gewicht **6**, weil der Stab mit drei Plätzen nur vom Deathknight kommt. Der Seelenhirte bekommt erst mal kein Ausrüstungsteil (Entscheidung F3); ein Hirtenstab kann später nachkommen.
- **Akzent:** Jeder Stab nimmt als `color` die Farbe seiner Herkunft (Kupfer, Stahlgrau, Warlock-Violett, Eisblau).

### 4.4 Stabeigenschaften

Eine Stabeigenschaft ist **eine eigene Regel**, kein Zahlenbonus. Sie ändert, wie Runen im Stab zählen oder wie der Stab schießt, und gibt damit einem Build die Richtung. Vorbild sind die einzigartigen Items aus CFBTS („verändert, wie ein Skill oder ein Build funktioniert“).

**Regeln:**
- Jeder Stab hat genau eine feste Eigenschaft (der Lehrlingsstab keine). Sie gehört zur Stabart, wird nicht gewürfelt und lässt sich nicht übertragen.
- Sie wirkt nur für den Stab im aktiven Raster, im Dungeon **und** im Boss-Kampf.
- **Keine Eigenschaft nennt den Feuerball.** Alle fünf arbeiten mit Runen, Geschossen oder dem Schussrhythmus und gelten damit auch für künftige Zauber.
- Keine Eigenschaft wiederholt, was es schon gibt: nicht die 16 Kunstwerk-Effekte, nicht die Talente, nicht die Schlüsselknoten, nicht die Runen.
- Tooltip und Runen-Fenster zeigen Namen und Wirkung in einem eigenen, farbig abgesetzten Absatz (Akzentfarbe des Stabs, Regel 14).

| Eigenschaft | Stab | Wirkung | Wofür | Umsetzung |
|---|---|---|---|---|
| **Lehrmeister** | Kupferstab des Lehrmeisters | Unterstützungs-Runen in diesem Stab wirken **eine Stufe höher** (höchstens Stufe 3). | Früher Einstieg: Eine Rune der Stufe 1 spielt sich wie Stufe 2. | Nur `StaffLoadout`; kein Kampfcode. |
| **Resonanz** | Eisenstab der Resonanz | **Dieselbe Unterstützungs-Rune darf zweimal stecken.** Wirkung und Preis zählen beide Male. | Extreme Formen: zweimal Durchbohren, zweimal Schwere Glut, zweimal Mehrfachprojektile. | Ausnahme von `RUNE_DUPLICATE_SUPPORT`; `UpgradeLimits` gilt weiter. Kein Kampfcode. |
| **Salve** | Eisenstab der Salve | Der Stab schießt nicht gleichmäßig. Er lädt **3 Schüsse** und gibt sie in schneller Folge ab (Abstand 0,12 s), danach lädt er dreimal so lang. Die Schüsse einer Salve machen 15 % mehr Schaden. | Stoß-Schaden: passt zu Blinkfeuer, Ruhige Hand, Hitzestau und zu kurzen Lücken im Boss-Kampf. | **Neuer Kampfcode:** ein Schussrhythmus (`CastPattern`) in der Domain, den `FireballAutoCast` und das Schießen in der Arena beide nutzen. |
| **Brennglas** | Stab des Hexers | **Zusätzliche Geschosse** aus Runen fliegen nicht im Fächer oder Ring, sondern **nacheinander auf dasselbe Ziel**, leicht versetzt. | Einzelziel und Bosse: Mehrfachprojektile und Feuerring werden vom Horden-Werkzeug zum Boss-Werkzeug. | **Neuer Kampfcode, klein:** Die Geschosspläne bekommen Winkel 0 und einen Zeitversatz. Das Kunstwerk Zwillingsfeuer schießt schon so einen zweiten, versetzten Schuss; dessen Weg wird wiederverwendet. |
| **Blutpakt** | Knochenzepter | Unterstützungs-Runen in diesem Stab haben **keinen Schadens- und Abklingzeit-Preis**. Stattdessen kostet jede wirkende Rune **15 % deines maximalen Lebens**. | Glaskanone: volle Runenwirkung, bezahlt mit Leben. Passt zu Lebensraub und Blutzoll, beißt sich mit Bollwerk. | `StaffLoadout` lässt die Preise weg und meldet einen Prozent-Abzug auf `MAX_HP`; `StatCalculator` rechnet ihn wie die Prozent-Werte der Schlüsselknoten. Kein Kampfcode. |

```gdscript
class_name StaffTraitDef
extends Resource

enum Kind { RUNE_LEVEL_BONUS, DUPLICATE_SUPPORT, VOLLEY, FOCUSED_PROJECTILES, LIFE_PRICE }

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var kind: Kind
## Nur für die Spielerstärke, in der Simulation gemessen (9.2). 1 = ändert die Stärke nicht.
@export var power_dps_factor: float = 1.0
@export var power_ehp_factor: float = 1.0
```

Jede Art hat ihre Zahlen in einer eigenen Unterklasse mit `@export_group` (Regel 8), wie die Kunstwerk-Effekte: Stufenbonus 1; Schüsse je Salve 3, Abstand 120 ms und Schadensbonus 15 %; Zeitversatz der gebündelten Geschosse; Lebenspreis 15 % je Rune. Alle sind Startwerte.

**Budget:** Stabeigenschaft und Runen zählen zusammen zur Quelle „Stab und Runen“ (15 %, Abschnitt 9). Eine Eigenschaft soll den Charakter um rund 10 % stärker machen (Zielwert für den gemessenen Schaden pro Sekunde, 9.2) und vor allem **anders**: Wer den Stab wechselt, spielt anders. Der Blutpakt ist die Ausnahme mit Absicht: mehr Schaden als die anderen, bezahlt mit Leben.

---

## 5. Runen

### 5.1 Begriffe

| Begriff | Bedeutung |
|---|---|
| **Fertigkeits-Rune** | Bestimmt, **was** der Stab zaubert. In diesem PRD gibt es genau eine: Feuerball. |
| **Unterstützungs-Rune** | Verändert, **wie** die Fertigkeit wirkt (mehr Geschosse, Durchschlag …). Passt nur zu Fertigkeiten mit den nötigen Tags. |
| **Runenplatz** | Ein Platz im Stab. Bewusst nicht „Sockel“: So heißen schon die Plätze für Relikte. |
| **Runenstufe** | 1 bis 3. Höhere Stufe, stärkere Wirkung. |

Im Code heißen die Klassen `SkillRuneDef`, `SupportRuneDef`, `RuneItemDef`, `StaffRunes`. Die Namen `RuneSequence`, `RuneHintView` und `ArchivistRune…` gehören zum Archivar-Kampf und haben damit nichts zu tun.

### 5.2 Regeln

- Runen sind Items der Größe 1×1 im Lager, stapelbar je Rune und Stufe. Sie liegen nie im aktiven Raster; sie wirken nur **im Stab**.
- **Einsetzen und Herausnehmen** geht im Runen-Fenster des Stabs (Abschnitt 5.7), jederzeit außerhalb eines Kampfs, ohne Kosten. Eine herausgenommene Rune kommt ins Lager; ist dort kein Platz, bleibt sie im Stab (`RUNE_NO_STORAGE_SPACE`).
- Die Runen bleiben im Stab, wenn er ins Lager wandert.
- **Dieselbe Unterstützungs-Rune nur einmal je Stab** (`RUNE_DUPLICATE_SUPPORT`), egal welche Stufe. Ausnahme: die Stabeigenschaft Resonanz (4.4).
- **Passt eine Unterstützungs-Rune nicht** zu den Tags der Fertigkeit, darf sie trotzdem im Stab stecken, wirkt aber nicht. Das Fenster zeigt sie ausgegraut mit „Passt nicht zu Feuerball“. (Heute passen alle sieben; die Regel wird mit dem Zauber-PRD wichtig.)
- **Kein Mana.** In CFBTS verteuert jede Unterstützung die Fertigkeit. Hier haben nur die Runen einen **Preis**, die sonst zu stark wären (Spalte „Preis“ in 5.4): weniger Schaden je Geschoss oder eine längere Abklingzeit. Die Abklingzeit-Aufschläge aller wirkenden Runen werden addiert und als ein Faktor gerechnet. Begrenzt wird der Build vor allem durch die Zahl der Plätze.
- **Runen machen stärker und ändern die Spielweise** (Entscheidung F7). Jede Rune bringt unterm Strich mehr Schaden, und jede auf ihre Art: Mehrfachprojektile und Feuerring für Horden, Durchbohren für Reihen, Schwere Glut für einzelne harte Treffer. Deshalb lohnt es sich, einen Stab für den Dungeon und einen für Bosse vorzubereiten.
- **Runen wirken im Dungeon und im Boss-Kampf.** Relikte und Talente bleiben wie heute auf den Dungeon beschränkt.

### 5.3 Fertigkeits-Rune „Feuerball“

```gdscript
class_name SkillRuneDef
extends Resource

## Stabile Kennung, z. B. &"fireball". Nicht umbenennen (Spielstand).
@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
## Die Fähigkeit, mit der Lauf und Boss-Kampf beginnen.
@export var ability_id: DungeonAbility.Id = DungeonAbility.Id.FIREBALL
## Akzentfarbe (Regel 14).
@export var accent_color: Color
```

Die Werte des Feuerballs (Schaden, Abklingzeit, Reichweite, Tempo, Tags) bleiben, wo sie sind: in der `AbilityDef` des Dungeons und in der `FireballConfig` der Arena. Die Rune verweist nur darauf. `validate()` lässt in diesem PRD nur `FIREBALL` zu.

### 5.4 Die sieben Unterstützungs-Runen

Alle sieben bestehen aus **vorhandenen** `AbilityUpgradeEffect`-Klassen; neuer Kampfcode entsteht nicht. Reine Wert-Aufschläge (Krit, Schaden ohne Preis) gibt es bewusst nicht als Rune: Dafür sind Karten und Passivbaum da.

**Zielwerte:** Eine Rune soll den gemessenen Schaden pro Sekunde auf Stufe 1 um rund **10 %**, auf Stufe 2 um rund **18 %** und auf Stufe 3 um rund **28 %** heben. Drei Runen der Stufe 3 und eine Stabeigenschaft ergeben zusammen rund das 2,3-Fache; das entspricht den 15 % Budget (9.1). Gemessen wird in der Simulation (9.2). Die Zahlen in der Tabelle sind **Richtwerte**; Etappe 9 stellt sie auf die Zielwerte ein, über den Preis oder über die Wirkung.

| ID | Name | Passt zu | Stufe 1 | Stufe 2 | Stufe 3 | Preis (Richtwert) | Effektklasse |
|---|---|---|---|---|---|---|---|
| `multi_projectile` | Mehrfachprojektile | Projektil | +2 Feuerbälle (±30°) | +4 (±30°, ±60°) | +4, enger Fächer (±20°, ±40°) | jeder Feuerball −30 % / −40 % / −30 % Schaden | `AdditionalProjectilesEffect`, `DamageBonusEffect` |
| `pierce` | Durchbohren | Projektil | +1 Gegner | +2 | +3 | – | `PiercingEffect` |
| `fire_ring` | Feuerring | Projektil | 2 weitere Richtungen (±45°) | 4 (±45°, ±90°) | 7, rundum in 8 Richtungen | jeder Feuerball −25 % / −35 % / −45 % Schaden | `DirectionalRingEffect`, `DamageBonusEffect` |
| `burst` | Glutbersten | Projektil | Explosion beim Einschlag, Radius 60, 50 % Schaden | Radius 75 | Radius 90 | – | `ExplosionOnImpactEffect` |
| `swift_projectiles` | Schnelle Geschosse | Projektil | +30 % Geschosstempo, +8 % Schaden | +45 %, +14 % | +60 %, +20 % | – | `ProjectileSpeedBonusEffect`, `DamageBonusEffect` |
| `heavy_ember` | Schwere Glut | alle | +30 % Schaden | +45 % | +60 % | +15 % / +20 % / +25 % Abklingzeit | `DamageBonusEffect` |
| `rapid_fire` | Schnellfeuer | alle | −20 % Abklingzeit | −30 % | −40 % | −10 % / −15 % / −20 % Schaden | `CooldownReductionEffect`, `DamageBonusEffect` |

- Was die Runen tun (Geschosszahl und Winkel, Durchschlag, Richtungen des Rings, Explosion) entspricht den heutigen Karten und den beiden Schlüsselknoten „Durchbohrende Glut“ und „Glutbersten“. **Neu ist der Preis bei Mehrfachprojektile und Feuerring.** Die Karten hatten keinen, weil sie nur einen Lauf lang gelten und nicht ins Budget zählen. Eine Rune gilt immer, auch im Boss-Kampf, und fünf oder acht Feuerbälle mit vollem Schaden würden das Budget allein sprengen (9.1).
- Die beiden Schlüsselknoten gibt es im neuen Baum nicht mehr (7.5).
- `UpgradeLimits` gilt weiter: höchstens 8 zusätzliche Geschosse, die Abklingzeit fällt nie unter 25 %.

**Zwei Erweiterungen an den Effektklassen sind nötig** (gelesen am 29.11.2026):
1. **Abzüge.** Die gemeinsame Prüfung in `ability_upgrade_effect.gd` lehnt Prozentwerte von 0 und darunter ab. Die Preise von drei Runen und zwei Schlüsselknoten (7.5) brauchen einen Schadens-Abzug. `DamageBonusEffect` darf deshalb negative Werte bis −90 tragen, mit eigener Prüfung.
2. **Tag-Filter für Schaden.** Nur `AreaBonusEffect` hat heute `required_tags`. `DamageBonusEffect` bekommt dasselbe Feld, damit ein Knoten „+1 % Schaden mit Geschossen“ geben kann (7.4). 0 = gilt für alles, wie heute.

```gdscript
class_name SupportRuneDef
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
## Die Fertigkeit braucht alle diese Tags. 0 = passt zu jeder.
@export_flags("Projektil:1", "AOE:2", "Feuer:4", "Aura:8", "Bewegung:16") var required_tags: int = 0
## Wirkung je Stufe (Index 0 = Stufe 1). Genau so viele Einträge wie RuneConfig.max_level.
@export var effects_by_level: Array[AbilityUpgradeEffect] = []
## Aufschlag auf die Abklingzeit der Fertigkeit in Prozent je Stufe (mindestens 0). Beispiel: 25.
## Ein Schadens-Preis steht als DamageBonusEffect mit negativem Wert in effects_by_level.
@export var cooldown_cost_percent_by_level: Array[float] = [0.0, 0.0, 0.0]
## Nur für die Spielerstärke: Faktor auf den Schaden pro Sekunde, in der Simulation gemessen
## (Abschnitt 9.2). Ein Eintrag je Stufe, 1 = die Rune ändert die Stärke nicht.
@export var power_dps_factor_by_level: Array[float] = [1.0, 1.0, 1.0]
@export var accent_color: Color
```

`RuneCatalog` (`src/config/runes/rune_catalog.tres`) hält alle Runen und steht in `GameContent`. `RuneConfig`: `max_level = 3`, `runes_per_merge = 3`. Die Lager-Items entstehen wie bei den Relikten aus den Definitionen (`RuneItemDef`, ID `rune_<id>_<stufe>`), nicht als einzelne `.tres`.

### 5.5 Was mit den Karten passiert

- `multi_shot`, `fireball_piercing` und `fireball_directional_ring` werden aus `dungeon_abilities.tres` entfernt, mit ihren Tests (8 Dateien unter `tests/`) und ihren Einträgen in Regeln-Fenster und Enzyklopädie.
- Alle anderen Karten bleiben, auch `fireball_base_damage_boost`, die drei Meisterkarten und die Wert-Karten (Glühende Macht, Scharfes Auge, Schnellzauber …).
- **Folge für jeden Lauf:** Die drei Karten waren Stärke ohne Preis (bis zu 4 zusätzliche Feuerbälle mit vollem Schaden). Wer noch keine Runen hat, also jeder neue Spieler und jeder bestehende direkt nach dem Update, hat es auf derselben Stufe **schwerer als heute**. Mit Runen dreht sich das um: Ihre Stärke gilt ab der ersten Sekunde. Wie viel, misst Etappe 9 in der Simulation mit der Figur „Kein Gear“ und allen anderen (9.4). Ausgeglichen wird erst nach dieser Messung und mit Daniels Freigabe (Entscheidung F8): die Wert-Karten leicht anheben oder die Gegner-Skalierung anpassen.
- Die Karten werden erst entfernt, wenn Runen im Spiel zu finden sind (Etappe 5), nicht vorher.
- **Reihenfolge der Effekte neu:** Basis → **Runen** → Schlüsselknoten des Passivbaums → Talente → Lauf-Upgrades. Runen stehen vorn, weil sie die Grundform der Fertigkeit festlegen.
- Vor dem Entfernen prüfen, ob eine Verschmelzung, ein Relikt, ein Start-Upgrade oder die Simulation eine der drei IDs verlangt (`fusion_requires_ids`, `requires_upgrade_id`, `start_upgrades.gd`, `src/config/relics/defs/`). Stand heute steht keine der IDs außerhalb von `dungeon_abilities.tres`.

### 5.6 Wirkung im Kampf

Neu in der Domain: `StaffLoadout` (`src/domain/runes/staff_loadout.gd`), unveränderlich, erzeugt über `static func from_active_grid(...) -> Outcome`. Es trägt die Fertigkeits-Rune, die **wirkenden** Unterstützungs-Runen mit Stufe, ihre Effekte in fester Reihenfolge (Reihenfolge der Plätze), den Abklingzeit-Faktor und die Stabeigenschaft mit dem, was sie an Runenstufen, Preisen, Schussrhythmus und Geschossplänen ändert. `GameState.get_staff_loadout()` liefert es; `stats_changed` feuert auch bei jeder Änderung an Runen.

**Dungeon:**
- `AbilityStats.compute` bekommt die Runen-Effekte als eigene Liste vor `mastery_effects`. Sie gelten **nur für die Fähigkeit der Fertigkeits-Rune**, nicht für Feuerwelle, Flammenmantel oder Meteorschauer aus den Karten. Der Abklingzeit-Faktor der Runen wird wie `tally.cooldown_multiplier` gerechnet, also nach `cooldown_reduction`.
- Die Start-Fähigkeit des Laufs kommt aus `StaffLoadout.skill_rune.ability_id` statt aus der Konstanten `DungeonAbility.BASE_ABILITY`. Das ist die **Nahtstelle für das Zauber-PRD**; mehr wird hier nicht umgebaut.

**Boss-Arena:**
- `BossFireballBoost.from_effects` bekommt die Runen-Effekte zusätzlich zu den Schlüsselknoten. Es versteht schon Schaden, Abklingzeit, Geschosstempo, zusätzliche Geschosse samt Ring, Durchschlag und Explosion. Damit wirken alle sieben Runen ohne neue Übersetzung. Der Abklingzeit-Aufschlag der Runen geht in `BossFireballBoost.cooldown_multiplier` ein, der Schadens-Preis in `damage_factor`.
- Hinweis für den Spieler (Regeln-Fenster): Beim Warlock heilt jeder Feuerball, der die Arena verlässt, den Boss. Mehrfachprojektile und Feuerring sind dort ein Risiko. Das ist gewollt und wird nicht entschärft.

### 5.7 Runen-Fenster

- Öffnet sich per Rechtsklick auf einen Stab (neuer Reiter „Runen“ im Verbessern-Fenster) und über einen Knopf im Charakter-Screen.
- Zeigt den Stab groß, darunter den Platz der Fertigkeits-Rune (größer, eigene Form) und die Plätze der Unterstützungs-Runen. Gesperrte Plätze (über der Zahl des Stabs) erscheinen nicht.
- Daneben die Liste aller Runen im Lager, gefiltert nach Art, mit Stufe und Anzahl.
- Einsetzen: Rune auf einen freien Platz ziehen oder anklicken (nimmt den ersten freien Platz). Herausnehmen: Rechtsklick auf den Platz.
- Unter den Plätzen steht in einem Satz, was der Stab gerade tut („Feuerball: 5 Geschosse, durchschlägt 2 Gegner, Abklingzeit 0,60 s“), und die Änderung von Schaden pro Sekunde gegenüber dem leeren Stab.
- Im Raster zeigt ein Stab seine belegten Plätze als kleine Punkte entlang des Schafts (wie `SocketPips`).
- Akzentfarbe des Fensters: Bernstein (Vorschlag `#e8a13a`), deutlich anders als Warlock-Violett, Eisblau und Geistergrün (Regel 14).
- Vor den UI-Etappen den Projekt-Skill `ui-ux-pro-max` verwenden.

### 5.8 Woher Runen kommen

| Quelle | Was | Startwert |
|---|---|---|
| Start und Migration | Lehrlingsstab mit eingesetzter Feuerball-Rune | einmal je Spielstand |
| Silber-Truhe | eine Unterstützungs-Rune Stufe 1 | 15 % |
| Gold-Truhe | eine Unterstützungs-Rune Stufe 1 | 50 % |
| Boss-Sieg | eine Unterstützungs-Rune Stufe 1 zusätzlich zur Beute-Auswahl | 25 %, ab Boss-Stufe 3 Stufe 2 |
| Händler | Durchbohren, Schnelle Geschosse, Schwere Glut Stufe 1 | gegen Gold, Preis in der `ShopConfig` (Startwert 120) |
| Juwelier | **Verschmelzen:** 3 gleiche Runen einer Stufe werden 1 Rune der nächsten | kostet 1 Barren, gibt Juwelier-XP |

- Welche Rune fällt, würfelt ein gewichteter Pool (`RuneDropConfig`, Muster `RelicDropConfig`); alle sieben mit gleichem Gewicht.
- Verschmelzen folgt dem Muster `EssenceMerge` (`plan_merge` → Plan → `GameState`). Fehlercodes `RUNE_MERGE_NOT_POSSIBLE`, `RUNE_MERGE_TOP_LEVEL`, `RUNE_MERGE_NO_SPACE`.
- Von Stufe 1 bis Stufe 3 braucht eine Rune 9 Stück. Bei sieben Runen und vier Plätzen sind das 36 Runen für einen voll ausgebauten Stab.
- Volles Lager: dieselbe Regel wie bei Relikten aus Truhen.

### 5.9 Vorbereitet für weitere Zauber

Der Spieler wird künftig zwischen mehreren Zaubern wählen. Die Wahl ist die Fertigkeits-Rune im Stab. Dieses PRD baut alles so, dass ein neuer Zauber später nur Inhalt ist:

| Schon in diesem PRD | Bleibt für das Zauber-PRD |
|---|---|
| `SkillRuneDef.ability_id`: Die Rune bestimmt die Start-Fähigkeit von Lauf und Boss-Kampf. | Die neuen Fähigkeiten selbst (Werte, Verhalten, Bilder, Töne), im Dungeon **und** in der Boss-Arena. |
| Unterstützungs-Runen und Baum-Knoten wirken über **Tags** (Projektil, Fläche, Feuer, Aura, Bewegung), nicht über „Feuerball“. Eine Rune, die nicht passt, wirkt nicht und wird so angezeigt. | Weitere Unterstützungs-Runen für Fläche und Aura; neue Tags, falls ein Zauber kein Feuer ist. |
| Der Passivbaum hat Cluster für Geschosse **und** für Flächen und Auren und erreicht alle Fähigkeiten (7.4). Kein Knoten nennt den Feuerball. | Talentbäume je Zauber (`MasteryPoolConfig` hat heute nur den des Feuerballs). |
| Mehrere Stäbe mit verschiedenen Runen lassen sich vorbereiten und tauschen. | `PlayerPower`, `PowerBreakdown` und die Simulationen messen heute fest den Feuerball; sie müssen die Fähigkeit der Rune messen. |
| | Die Stellen, die den Feuerball fest nennen (`DungeonAbility.BASE_ABILITY`, `AbilityBarSlotDef.Ability`, `AbilityHit.SOURCE_FIREBALL`, `BossArena._fireball_stats`, Karten mit `Scope.FIREBALL`). |
| | Ob ein Stab später eine zweite Fertigkeits-Rune trägt (die Leiste hat leere Plätze). |

Regel für alles Neue in diesem PRD: **Kein neuer Name, kein neues Feld und kein neuer Text nennt den Feuerball**, außer der Feuerball-Rune selbst.

---

## 6. Spielstand

- `SCHEMA_VERSION` 26 → **27**.
- Neuer Schlüssel `staff_runes`: je Stab-Instanz die Fertigkeits-Rune und die Unterstützungs-Runen mit Platz und Stufe. In der Domain eine typisierte Klasse (`StaffRunes`), `Dictionary` nur in `from_dict`/`to_dict` (Regel 4).
- Runen im Lager sind normale `GridItemEntry` mit der Item-ID `rune_<id>_<stufe>`.
- **Migration 26 → 27:**
  1. `passive_nodes` wird geleert (die Knoten-IDs sind neu). Die Punkte gehen nicht verloren: Sie werden aus den Kills berechnet und sind danach alle frei.
  2. Jeder Spielstand bekommt einen Lehrlingsstab mit eingesetzter Feuerball-Rune: ins aktive Raster, wenn dort Platz ist, sonst ins Lager. Passt er nirgends hin, wird er wie die Starter-Stationen vorgemerkt (Muster `add_starter_stations`) und beim nächsten Laden nachgereicht.
  3. Sonst ändert sich nichts.
- Beim Laden räumt `StaffRunes` auf, was nicht mehr passt: unbekannte Runen, Runen an einer Instanz, die es nicht mehr gibt, mehr Runen als Plätze. Aussortierte Runen kommen ins Lager.
- Ein neuer Spielstand startet mit dem Lehrlingsstab im aktiven Raster.
- Einmaliger Hinweis über das Patchnotes-Fenster: „Der Passivbaum ist neu. Deine Punkte sind frei. Dein Feuerball steckt jetzt als Rune in deinem Stab.“

---

## 7. Passivbaum

### 7.1 Was übernommen wird

| Aus CFBTS | In TheEndboss |
|---|---|
| Drei Ringe von Clustern um die Mitte | übernommen, 24 statt 51 Cluster |
| Cluster = Ring kleiner Knoten um einen großen Knoten | übernommen, 5 bis 7 kleine Knoten |
| Wege aus Attributknoten zwischen den Clustern | übernommen; die Wegknoten geben den **Leitwert ihres Sektors** (7.3) |
| Drei Sektoren mit Mischzonen | übernommen mit neuen Themen (7.3) |
| Drei Startpunkte, einer je Klasse | **ein** Start in der Mitte („Ursprung“), verbunden mit allen sechs Clustern des inneren Rings |
| Keystones am Außenrand | übernommen als Schlüsselknoten, 10 Stück |
| Juwelenfassungen | übernommen als **Fassungen für 1×1-Relikte**, 4 Stück (7.7) |
| Aszendenzen | nicht übernommen |
| Suche, Weg-Vorschau, Wert-Vorschau, Vergeben entlang des Wegs, Funken | übernommen (7.6) |
| 80 Punkte, Zurücksetzen kostet Gold | **nicht** übernommen: Es bleibt bei 50 Punkten und kostenlosem Zurücknehmen |

### 7.2 Aufbau und Generator

Der Baum wird wie heute aus der Config erzeugt, die Lage keines Knotens steht einzeln in den Daten. Der Generator ist eine typisierte Neufassung von `core/passive_tree.gd` aus CFBTS; dessen `Dictionary`-Einträge werden zu Klassen (Regel 4).

- **Cluster:** Mitte bei `ring_radius[ring - 1]` und `angle_deg`. Die kleinen Knoten liegen im Kreis mit `cluster_radius` um den großen Knoten, der kleine Knoten 0 zeigt zur Mitte des Baums. Die kleinen Knoten sind im Kreis verbunden, der große Knoten hängt an dem kleinen Knoten gegenüber der Mitte.
- **Verbindungen zwischen Clustern:** jeder Cluster mit seinen beiden Nachbarn im selben Ring und mit dem nächsten Cluster des Rings weiter innen. Verbunden werden die zwei nächstgelegenen kleinen Knoten, dazwischen liegen Wegknoten im Abstand `path_spacing`.
- **Start:** ein Knoten in der Mitte, per Weg mit jedem Cluster des inneren Rings verbunden.
- **Schlüsselknoten:** bei `keystone_radius` auf dem Winkel ihres Clusters, verbunden mit dessen nächstem kleinen Knoten.
- **Fassung:** ersetzt den ersten Wegknoten zwischen zwei genannten Clustern (7.7).
- Startwerte der Anordnung aus CFBTS: Ringe 520 / 900 / 1290, Schlüsselknoten 1530, Cluster-Radius 92, Wegabstand 95.

Neue Config-Klassen (`src/config/meta/`), die heutigen `PassiveClusterDef`-Felder für Pfad und Abstand entfallen:

```gdscript
class_name PassiveNodeBonus
extends Resource
## Was ein Knoten gibt: flache Werte und/oder Effekte für Fähigkeiten.
@export var stats: StatBlock
@export var percent_stats: StatBlock          # nur Schlüsselknoten
@export var effects: Array[AbilityUpgradeEffect] = []
## Nur für die Spielerstärke, wie bei Talenten. 1 = nichts.
@export var power_dps_factor: float = 1.0
@export var power_ehp_factor: float = 1.0
```

- `PassiveClusterDef`: `id`, `zone` (Enum), `ring` (1–3), `angle_deg`, `small_node_count`, `small_variants: Array[PassiveNodeBonus]` (werden reihum auf die kleinen Knoten verteilt), `notable_name`, `notable: PassiveNodeBonus`, `color`.
- `PassiveKeystoneDef`: `id`, `attach_cluster_id`, `display_name`, `description`, `bonus: PassiveNodeBonus`.
- `PassiveSocketDef`: `id`, `between_cluster_ids` (zwei).
- `PassiveTreeConfig`: wie heute Level-Kurve und Punkte (unverändert), dazu `ring_radius`, `cluster_radius`, `keystone_radius`, `path_spacing`, `zone_angles`, `way_bonus_by_zone`, die Listen der Cluster, Schlüsselknoten und Fassungen.

**Knoten-IDs** (stabil, stehen im Spielstand): `start`, `<cluster>:small:<n>`, `<cluster>:notable`, `way:<a>:<b>:<n>`, `keystone:<id>`, `socket:<id>`.

**Tests des Generators** (`tests/domain/meta/`): Der Graph hängt zusammen; jeder Knoten ist vom Start erreichbar; keine zwei Knoten überlappen (Abstand größer als die Summe ihrer Radien); alle IDs sind eindeutig; zweimal bauen ergibt dasselbe; die Knotenzahl liegt zwischen 220 und 260.

### 7.3 Sektoren

| Sektor | Winkel | Farbe | Leitwert der Wegknoten | Themen |
|---|---|---|---|---|
| **Zerstörung** | 270° (oben) | Glutrot | +0,01 Angriffsschaden | Angriff, Krit-Chance, Krit-Schaden, Geschosse, Flächen |
| **Beständigkeit** | 150° (unten links) | Moosgrün | +0,25 Leben | Leben, Regeneration, Lebensraub |
| **Gewandtheit** | 30° (unten rechts) | Himmelblau | +0,33 Tempo | Tempo, Abklingzeit, Geschosstempo, Aufsammelradius |

Zwischen den Sektoren liegen Mischzonen (Zerstörung/Gewandtheit, Gewandtheit/Beständigkeit, Beständigkeit/Zerstörung) mit eigener Mischfarbe. Ein Wegknoten bekommt den Leitwert des Sektors, dessen Winkel ihm am nächsten liegt.

### 7.4 Die 24 Cluster

Knoten geben entweder einen der acht Werte (flach, wie heute) oder einen Effekt mit Tag-Filter (z. B. „+1 % Schaden mit Geschossen“ als `DamageBonusEffect` mit Tag Projektil, siehe die Erweiterung in 5.4; Radius über `AreaBonusEffect`, Geschosstempo über `ProjectileSpeedBonusEffect`, Aufsammelradius über `PickupRadiusEffect`). Effekte für Fläche und Aura sollen auf Feuerwelle, Flammenmantel und Meteorschauer aus den Karten wirken und auf alle künftigen Zauber mit diesen Tags.

**Dafür ist eine Erweiterung nötig:** Heute erreichen die Effekte des Passivbaums nur den Feuerball (`GameState.get_passive_fireball_effects()`, gelesen in `dungeon_fireball.gd`). Neu liefert `GameState.get_passive_effects()` alle Effekte der vergebenen Knoten; der Lauf reicht sie an `FirewaveStats`, `FlameCloakStats` und `MeteorShowerStats` weiter (deren `applied_effects`, vor den Karten) und rechnet den Aufsammelradius der Knoten in den `pickup_radius_factor` ein. Jede Fähigkeit nimmt nur, was zu ihren Tags passt. Ohne diese Erweiterung wären sechs Cluster und zwei Schlüsselknoten wirkungslos. Im Boss-Kampf gibt es diese Fähigkeiten nicht; dort wirken von diesen Knoten nur die für Geschosse.

Wo ein Cluster einem heutigen entspricht, übernimmt er dessen Werte. **Die Stärke je Punkt bleibt damit gleich.** Neue Werte sind Startwerte für Etappe 9.

| Ring | ID | Großer Knoten | Sektor | Kleine Knoten (reihum) | Großer Knoten gibt |
|---|---|---|---|---|---|
| 1 | `glut` | Glutkern | Zerstörung | +0,02 Angriff | Angriff 0,17, Krit-Schaden 0,008 |
| 1 | `krit` | Scharfes Auge | Zerst./Gewandt. | +0,1 % Krit-Chance | Krit-Schaden 0,017, Krit-Chance 0,3 % |
| 1 | `tempo` | Leichtfuß | Gewandtheit | +0,67 Tempo | Abklingzeit 0,2 %, Tempo 3,33 |
| 1 | `erneuerung` | Erneuerung | Gewandt./Beständ. | +0,01 Regeneration | Leben 1,67, Regeneration 0,08 |
| 1 | `leben` | Zähes Blut | Beständigkeit | +0,33 Leben | Leben 2,5, Regeneration 0,05 |
| 1 | `raub` | Blutdurst | Beständ./Zerst. | +0,1 % Lebensraub | Lebensraub 0,2 %, Leben 0,83 |
| 2 | `wucht` | Wucht | Zerstörung | +0,2 % Krit-Schaden | Angriff 0,08, Krit-Schaden 0,025 |
| 2 | `geschosse` | Zielwasser | Zerstörung | +1 % Schaden mit Geschossen / +1 % Geschosstempo | +4 % Schaden mit Geschossen, +5 % Geschosstempo |
| 2 | `flaechenglut` | Flächenglut | Zerstörung | +1 % Schaden mit Flächen und Auren / +1 % Radius | +4 % Schaden, +4 % Radius |
| 2 | `fokus` | Fokus | Gewandtheit | +0,1 % Abklingzeit | Abklingzeit 0,5 % |
| 2 | `sammler` | Sammler | Gewandtheit | +2 % Aufsammelradius / +0,67 Tempo | +10 % Aufsammelradius, Tempo 2,5 |
| 2 | `ausdauer` | Langer Atem | Gewandt./Beständ. | +0,01 Regeneration / +0,67 Tempo | Regeneration 0,08, Tempo 2,5 |
| 2 | `panzer` | Dickes Fell | Beständigkeit | +0,5 Leben | Leben 5, Regeneration 0,08 |
| 2 | `blutrausch` | Blutrausch | Beständ./Zerst. | +0,1 % Lebensraub / +0,02 Angriff | Lebensraub 0,3 %, Krit-Chance 0,2 % |
| 3 | `inferno` | Inferno | Zerstörung | +0,03 Angriff | Angriff 0,33 |
| 3 | `henker` | Henkersblick | Zerstörung | +0,1 % Krit-Chance / +0,2 % Krit-Schaden | Krit-Chance 0,4 %, Krit-Schaden 0,03 |
| 3 | `meisterschuetze` | Meisterschütze | Zerst./Gewandt. | +1 % Schaden mit Geschossen / +1 % Geschosstempo | +6 % Schaden mit Geschossen, +6 % Geschosstempo |
| 3 | `feuersbrunst` | Feuersbrunst | Zerstörung | +1 % Schaden mit Flächen und Auren / +1 % Radius | +6 % Schaden, +6 % Radius |
| 3 | `sturm` | Sturmruf | Gewandtheit | +0,1 % Abklingzeit | Abklingzeit 0,7 %, Tempo 2,5 |
| 3 | `windlauf` | Windlauf | Gewandtheit | +0,67 Tempo / +1 % Geschosstempo | Tempo 4, +6 % Geschosstempo |
| 3 | `quell` | Quell | Gewandt./Beständ. | +0,015 Regeneration | Regeneration 0,12, Leben 1,67 |
| 3 | `festung` | Festung | Beständigkeit | +0,5 Leben | Leben 6, Regeneration 0,05 |
| 3 | `seele` | Seelenhunger | Beständigkeit | +0,1 % Lebensraub | Lebensraub 0,3 %, Krit-Chance 0,2 % |
| 3 | `opfer` | Opfergabe | Beständ./Zerst. | +0,02 Angriff / +0,33 Leben | Angriff 0,2, Leben 2,5 |

- Ring 1 hat 6 kleine Knoten je Cluster, Ring 2 abwechselnd 5 und 6, Ring 3 6. Die Winkel verteilen sich gleichmäßig je Ring; der Sektor eines Clusters ergibt sich aus seinem Winkel.
- Rechnung: 24 Cluster mit rund 6 kleinen und 1 großen Knoten sind etwa 165 Knoten, dazu rund 60 Wegknoten, 10 Schlüsselknoten, der Start und bis zu 4 Fassungen. Zusammen rund 240.
- Mit 50 Punkten erreicht man etwa zwei Schlüsselknoten und einige große Knoten, oder einen Schlüsselknoten und viel Breite. Ein Schlüsselknoten liegt rund 18 bis 20 Punkte vom Start.

**Verteidigung im Baum:** Defensiv gibt es genau das, was das Spiel heute kennt: **Leben, Lebensregeneration und Lebensraub**. Das sind der ganze Sektor Beständigkeit und die Mischzonen daneben, zusammen 10 der 24 Cluster und 3 der 10 Schlüsselknoten (Trollblut, Bollwerk, Blutzoll). **Rüstung, Schild, Ausweichen und Resistenzen gibt es im Baum nicht**, weil TheEndboss kein solches System hat: Ein Knoten „+10 Rüstung“ hätte nichts, worauf er wirkt (Regel 9). Die CFBTS-Cluster dafür (Rüstung, Ausweichen, Barriere, Block, Widerstände) werden deshalb nicht übernommen. Ein Verteidigungs-System kommt vorerst nicht (Entscheidung F9). Der Baum ist dafür offen: Ein neuer Cluster ist ein Eintrag in der Config, die Knoten-IDs der anderen bleiben gleich.

### 7.5 Die 10 Schlüsselknoten

Jeder Cluster des äußeren Rings trägt einen. Alle zehn kommen mit den vorhandenen Feldern aus (flache Werte, Prozent-Werte, Effekte).

| Schlüsselknoten | Cluster | Wirkung | Herkunft |
|---|---|---|---|
| **Glaskanone** | inferno | +10 % Krit-Chance, +40 % Krit-Schaden, 40 % weniger Leben | wie heute |
| **Blinkfeuer** | henker | Die 2 Schüsse nach einem Blink sind kritisch, 10 % weniger Leben | wie heute |
| **Scharfschütze** | meisterschuetze | +25 % Schaden mit Geschossen, 25 % weniger Schaden mit Flächen und Auren | neu |
| **Aschenmeer** | feuersbrunst | +25 % Schaden und +15 % Radius mit Flächen und Auren, 20 % weniger Schaden mit Geschossen | neu |
| **Schnellzauber** | sturm | 10 % kürzere Abklingzeit, 10 % weniger Leben | wie heute |
| **Windglut** | windlauf | +30 % Geschosstempo | wie heute |
| **Trollblut** | quell | Doppelte Regeneration, kein Lebensraub | neu, nach „Sofortraub“ aus CFBTS umgekehrt |
| **Bollwerk** | festung | +25 % Leben, 15 % weniger Angriffsschaden | neu |
| **Blutzoll** | seele | +50 % Lebensraub, keine Regeneration | neu, nach „Sofortraub“ aus CFBTS |
| **Seelenfeuer** | opfer | +15 % Schaden, 13 % weniger Leben | wie heute |

- „Durchbohrende Glut“ und „Glutbersten“ entfallen als Schlüsselknoten; sie sind jetzt Runen (5.4).
- „Kein Lebensraub“ und „keine Regeneration“ sind Prozent-Werte knapp über −1 (die Config verbietet −1 und weniger).
- Scharfschütze und Aschenmeer brauchen die beiden Erweiterungen aus 5.4 (Abzug und Tag-Filter beim Schaden).
- Schlüsselknoten wirken im Boss-Kampf wie heute über `BossFireballBoost`; die flachen und Prozent-Werte stecken ohnehin in den Endwerten.

### 7.6 Bedienung

Das Aussehen bleibt das von TheEndboss (Sternenhimmel, goldene Ringe, Theme, `PassiveTreeUiConfig`). Neu aus CFBTS:

- **Suchfeld:** sucht in Namen und Wirkung. Treffer leuchten, alles andere wird abgedunkelt. Daneben steht die Zahl der Treffer.
- **Weg-Vorschau:** Beim Überfahren eines Knotens zeichnet die Ansicht den kürzesten Weg von den vergebenen Knoten dorthin (Breitensuche, `PassiveTree.path_to`) und nennt die Zahl der nötigen Punkte.
- **Vergeben entlang des Wegs:** Ein Klick vergibt den ganzen Weg, wenn die Punkte reichen; sonst nichts, mit Meldung.
- **Wert-Vorschau:** Der Tooltip zeigt, wie sich Stärke, Schaden pro Sekunde und effektives Leben durch den Knoten (oder den ganzen Weg) ändern, grün oder rot. Gerechnet mit `PlayerPower` auf einer Kopie der Vergabe.
- **Orientierung:** dünne Ringlinien, Sektorgrenzen und Sektornamen am Außenrand; Knöpfe „Kleiner“, „Größer“, „Zum Start“.
- **Rückmeldung:** Leuchten und Funken auf frisch vergebenen Knoten, Dauer und Stärke aus der `UiMotionConfig`.
- Zurücknehmen bleibt Rechtsklick mit der heutigen Prüfung (`PASSIVE_REFUND_DISCONNECTS`).
- Die Ansicht zeichnet nur, was im Fenster liegt (wie in CFBTS), damit 240 Knoten flüssig bleiben.
- Tastatur: Das Suchfeld ist mit einer Action erreichbar, Zoom und Vergeben bleiben Actions der InputMap (Regel 10).

### 7.7 Fassungen (Entscheidung F1)

- Der Baum hat **4 Fassungen**, je eine auf dem Weg zwischen zwei Nachbar-Clustern des mittleren Rings: `wucht`–`geschosse` (Zerstörung), `fokus`–`sammler` (Gewandtheit), `ausdauer`–`panzer` (Mischzone), `panzer`–`blutrausch` (Beständigkeit). Sind zwei davon nach der Winkelverteilung keine Nachbarn, nimmt die Config das nächste Nachbarpaar desselben Sektors.
- Eine Fassung kostet einen Punkt wie jeder Knoten und gibt selbst nichts.
- In eine **vergebene** Fassung prägt der Juwelier ein **1×1-Relikt**, mit denselben Kosten und Regeln wie auf ein Item (Prägen, Umprägen, Leeren aus `PRD_Sockel_Praegen.md`). Ein 1×2-Relikt passt nicht (`RELIC_TOO_LARGE_FOR_TREE_SOCKET`); eine nicht vergebene Fassung nimmt nichts an (`PASSIVE_SOCKET_NOT_ALLOCATED`).
- Das Relikt wirkt wie alle Relikte **nur im Dungeon**. „Gleiche Relikte wirken einmal, es zählt der beste Wurf“ gilt über Items und Fassungen hinweg.
- Wird die Fassung zurückgenommen, bleibt das Relikt darin, wirkt aber nicht, bis sie wieder vergeben ist. Die Migration und ein geleerter Baum verlieren also nie ein Relikt.
- **Speicherung:** in den vorhandenen `RelicHoldings.item_sockets` unter dem Halter `tree:<socket_id>`. `RelicSocketCleanup` räumt heute Sockel von Items auf, die es nicht mehr gibt; Halter mit `tree:` muss es stehen lassen, solange die Fassung in der Config existiert.
- **Anzeige:** Eine Fassung ist im Baum eckig statt rund und zeigt das geprägte Relikt als Stein (`RelicGemIcon`). Der Tooltip nennt Relikt und Wurf. Das Juwelier-Fenster listet die vergebenen Fassungen neben den Items.
- **Balancing:** Relikte stehen heute in keiner Stärke-Messung (`PlayerPower` kennt sie nicht), sie wirken nur im Lauf. Vier Fassungen sind bis zu vier weitere Relikte im Lauf, bezahlt mit vier von 50 Punkten. Etappe 9 misst das in der Simulation (Lauf mit und ohne vier belegte Fassungen) und legt das Ergebnis Daniel vor.

---

## 8. Item-Bilder

### 8.1 Woher sie kommen

Die Bilder in CFBTS sind **selbst gezeichnet, im Code**. Es gibt keine fremden Dateien und damit keine Lizenzfrage. `docs/asset-lizenzen.md` bekommt den Eintrag „Ausrüstungs-, Stab- und Runenbilder: eigene Zeichnung, aus CFBTS übernommen“.

### 8.2 Weg nach TheEndboss

- Der Zeichencode wird als **Werkzeug** übernommen, nicht als Teil des Spiels: `tools/item_art/` mit `painter.gd`, `shapes.gd` und den Zeichenfunktionen für Ausrüstung, Stäbe und Runen. Statisch typisiert wie der Rest des Projekts.
- `tools/bake_item_icons.gd` zeichnet jedes Bild in einen `SubViewport` und speichert es als PNG nach `assets/items/equipment/<item_id>.png`. Aufruf wie `tools/screenshot.gd` (mit Fenster, nicht headless). Die PNGs werden eingecheckt.
- Das Spiel lädt nur die PNGs über `ItemIconDef.texture`. Zur Laufzeit wird nichts gezeichnet.
- **Größe:** Breite und Höhe der Form mal 88 px (doppelte Zellgröße, damit es bei 1920×1080 und beim Ziehen scharf bleibt). Ein 2×3-Teil ist also 176×264 px.
- **Ein Bild je Item:** Heute teilen sich alle Brustteile `equip-chest`. Jedes Ausrüstungsteil bekommt ein eigenes `icon_ref` (`equip-<item_id>`).
- **Farben:** Jedes Bild nimmt seine Palette aus der `color` des Items (Kupfer, Stahlgrau, Warlock-Violett, Eisblau), mit dunklerem Schatten und hellerem Rand wie in `Painter`.

### 8.3 Bild über die ganze Form

- `GridItemView` zeichnet für Items mit Formbild das Bild über die **ganze Fläche der Form** statt eines 28-px-Symbols in einer Zelle. Neues Feld `ItemIconDef.spans_shape: bool`; Rohstoffe und Essenzen bleiben wie heute.
- Das Bild **dreht und spiegelt sich mit dem Item** (`rotation_quarter_turns`, `is_mirrored`).
- **Leere Zellen bleiben leer:** Bei einer L-Form liegt die Zeichnung nur in den belegten Zellen. Ein Test prüft jedes Bild: In Zellen mit „.“ sind mindestens 98 % der Pixel durchsichtig.
- Die Kachel dahinter (Hintergrund, Qualitätsrand, Sockel-Punkte, Verbessern-Stufe) bleibt wie heute.
- Wo ein Item klein und quadratisch erscheint (Rezeptliste, Beute-Auswahl, Tooltip, Mauszeiger beim Ziehen), wird das Bild mit festem Seitenverhältnis in das Quadrat eingepasst.
- Der Schalter `inventory_labels` (Name statt Bild) gilt weiter.

### 8.4 Abdeckung

| Art | Form | Items | Zeichnung |
|---|---|---|---|
| Ring | 1×1 | copper_ring, copper_signet_ring, warlock_ring, deathknight_signet | CFBTS `_ring`, Siegelring mit Platte statt Stein |
| Halsschmuck | 1×1 | warlock_necklace, deathknight_amulet | CFBTS `_amulet` |
| Halskette | 1×2 hoch | copper_necklace | CFBTS `_amulet`, Kette über beide Zellen verlängert |
| Stiefel | L, 3 Zellen | copper_boots, iron_boots, warlock_treads, deathknight_boots | CFBTS `_boots`: Schaft in der oberen Zelle, Fuß über die untere Reihe. Passt von selbst in das L |
| Schuhe | 2×1 | warlock_boots | **neu:** flaches Schuhpaar von der Seite |
| Handschuhe | 2×2 | copper_gloves, iron_gloves, warlock_gloves, warlock_claws, deathknight_gauntlets | CFBTS `_gloves`; Klauen mit Krallen neu ergänzt |
| Kopf | 2×2 | iron_helmet, deathknight_helm (Helm), warlock_helm (Kapuze), iron_hat (Hut) | CFBTS `FigureParts.head` (Helm, Kapuze); **Hut neu** |
| Brust | 2×3 | warlock_chestplate, deathknight_harness | CFBTS `FigureParts.torso` (Robe, Platte) |
| Beine | 2×3 | copper_legs, iron_greaves, warlock_trousers, deathknight_greaves | **neu:** Hose und Beinschienen |
| Schultern | 3×1 | iron_shoulders, iron_pauldrons, warlock_pauldrons, deathknight_pauldrons | **neu:** Schulterpaar mit Steg |
| Stab | 1×3, 1×4 | novice_staff, copper_staff, iron_staff_resonance, iron_staff_volley, warlock_staff | CFBTS `WeaponParts` (`wand`, `staff`), **aufrecht** statt schräg. Jeder Stab hat einen eigenen Kopf, an dem man die Eigenschaft erkennt: Buch-Knauf (Lehrmeister), Stimmgabel (Resonanz), drei Kristalle (Salve), Linse (Brennglas) |
| Stab mit Kopf | T, 6 Zellen | deathknight_staff | CFBTS `skull_staff`, Kopf über drei Zellen verbreitert |
| Rune | 1×1 | 1 Fertigkeits-Rune, 7 Unterstützungs-Runen | CFBTS `_rune` mit `RuneGlyphs`. Glyphen für Feuerball, Mehrfachprojektile, Durchbohren und Schnelle Geschosse gibt es; **neu:** Feuerring, Glutbersten, Schwere Glut, Schnellfeuer. Die Stufe zeigen 1 bis 3 Kerben am Rand |

Fertigkeits-Runen sind runde Steine, Unterstützungs-Runen eckige; so unterscheidet man sie auch ohne Farbe.

**Stil:** Für Ausrüstung im Inventar ist der weich gezeichnete Stil mit Umriss gewünscht (Entscheidung F5). Rohstoffe bleiben vorerst Pixel-Art in 24×24; sie neu zu zeichnen gehört nicht zu diesem PRD.

---

## 9. Balancing

**Leitplanke (Regel 13):** Die Budget-Grenzen ändern sich nur so, wie Daniel es am 29.11.2026 beschlossen hat: Ausrüstung 55 %, Talente 18 %, Passivbaum 12 %, Stab und Runen 15 %. Wird der Budget-Test danach rot, werden Runen-, Stab- oder Knotenwerte gesenkt, nie eine Grenze angehoben.

### 9.1 Gemessener Ist-Stand und die neue Aufteilung

Gemessen am 29.11.2026 mit dem Code des Spiels (`LadderRow.build_all`, eingecheckte `balancing_ladder.tres`):

| Figur | Stärke | Grundwerte | Ausrüstung | Passivbaum | Talente |
|---|---|---|---|---|---|
| Kein Gear | 100 | 100 % | – | – | – |
| Normales Gear | 189 | 50,5 % | 25,8 % | 20,3 % | 3,5 % |
| Viel gegrindet | 202 | 47,1 % | 25,0 % | 24,5 % | 3,4 % |
| Mittleres Gear | 335 | 24,5 % | 48,9 % | 16,2 % | 10,5 % |
| Deathknight-Gear | 420 | 19,6 % | 57,5 % | 13,3 % | 9,6 % |
| **Endgear** (Budget-Figur) | **548** | 11,2 % | **57,9 %** (Grenze 60) | **11,0 %** (Grenze 15) | **19,9 %** (Grenze 20) |

Der Budget-Test ist grün, aber das Budget ist voll: Ausrüstung hat 2,1 Punkte Platz, Talente 0,1. Für eine neue Stärke-Quelle war in der alten Aufteilung kein Platz. Zum Vergleich: Die Karte Mehrfachschuss auf Stufe 2 hätte als Rune ohne Preis den Talent-Anteil auf rund 40 % gehoben.

**Entscheidung (Daniel, 29.11.2026):** „Stab und Runen“ wird eine eigene, vierte Quelle mit 15 %.

| Quelle | Grenze alt | Grenze neu | Endgear heute | Endgear mit vollem Stab (gerechnet) |
|---|---|---|---|---|
| Ausrüstung | 60 % | **55 %** | 57,9 % | 50,7 % |
| Talente | 20 % | **18 %** | 19,9 % | 17,4 % |
| Passivbaum | 15 % | **12 %** | 11,0 % | 9,6 % |
| Stab und Runen | – | **15 %** | – | 14,9 % |
| Grundwerte | – | – | 11,2 % | 7,3 % |

- **An Ausrüstung, Talenten und Passivbaum wird nichts abgeschwächt.** Ihre Anteile sinken von selbst, weil die Figur insgesamt stärker wird. Die neuen Grenzen ergeben zusammen 100 %.
- 15 % Anteil heißt bei Endgear: Stärke rund **835** statt 548, also das 1,52-Fache. Weil die Stärke die Wurzel aus Schaden mal Leben ist, entspricht das rund dem **2,3-fachen Schaden pro Sekunde**, wenn Stab und Runen nur Schaden bringen.
- Die Zahlen der letzten Spalte sind gerechnet, nicht gemessen. Etappe 9 misst sie.

### 9.2 Messung

- **Neue Quelle:** `PowerBreakdown.Source` bekommt `STAFF_RUNES`, die Reihenfolge der Schritte ist Grundwerte → Ausrüstung → Passivbaum → Talente → Stab und Runen. `BalancingLadderConfig` bekommt `staff_runes_max_share`, `PowerBudget` prüft vier Quellen. Die Anzeige im Balancing-Panel heißt „Stab und Runen“.
- **Runen und Stabeigenschaft werden in der Simulation gemessen**, nicht über die Formel von `PlayerPower`. Die Formel zählt jedes Geschoss als vollen Treffer (`projectiles.size()`); das stimmt in einer Horde ungefähr und gegen einen Boss gar nicht. Für jede Rune auf jeder Stufe und für jede Stabeigenschaft laufen `DungeonRunSimulation` und `BossFightSimulation` je mit und ohne sie, mit fester Figur und festen Seeds. Das Mittel der beiden Verhältnisse beim Schaden pro Sekunde steht als `power_dps_factor_by_level` an der Rune und als `power_dps_factor` an der Eigenschaft. Nur diese Faktoren gehen in die Stärke ein.
- **Zielwerte:** Rune Stufe 1 / 2 / 3 rund 1,10 / 1,18 / 1,28; Stabeigenschaft rund 1,10. Liegt eine Messung mehr als 5 Punkte daneben, wird die Rune über Preis oder Wirkung nachgestellt. Bis Etappe 9 gemessen hat, stehen die Zielwerte als Faktoren in der Config, damit die Quelle von Anfang an mitzählt.
- **Blutpakt:** Sein Lebens-Abzug steckt in den Endwerten und senkt das effektive Leben von selbst; sein Mehr an Schaden steht im Faktor der Eigenschaft.
- **Passivbaum:** Knoten für Fläche und Aura ändern den gemessenen Feuerball nicht. Sie bekommen deshalb einen geschätzten `power_dps_factor` am Knoten, sonst wären sie für das Budget unsichtbar. Startwert: der halbe Prozentwert (ein Knoten mit +4 % Flächenschaden zählt als Faktor 1,02), weil diese Fähigkeiten nur einen Teil des Schadens im Lauf machen. Etappe 9 prüft den Wert in der Simulation.
- Die Normierung (Figur ohne Ausrüstung = 100) rechnet mit dem Lehrlingsstab ohne Unterstützungs-Runen. Die gemessene Stärke eines neuen Spielers bleibt damit 100. Im Lauf fehlen ihm aber die drei entfernten Karten (5.5).

### 9.3 Referenzfiguren

Die sechs Figuren in `balancing_ladder.tres` bekommen einen Stab und Runen, die ein Spieler an dieser Stelle realistisch hat (Regel 13, letzter Absatz), und eine neue Knotenliste mit derselben Punktzahl.

| Figur | Stab | Unterstützungs-Runen | Knoten |
|---|---|---|---|
| Kein Gear | Lehrlingsstab | keine | 0 |
| Normales Gear | Kupferstab des Lehrmeisters | 1 × Stufe 1 | 14 |
| Viel gegrindet | Kupferstab des Lehrmeisters | 1 × Stufe 2 | 28 |
| Mittleres Gear | Stab des Hexers | 2 × Stufe 1 | 35, ein Schlüsselknoten |
| Deathknight-Gear | Knochenzepter | 3 × Stufe 2 | 35, ein Schlüsselknoten |
| Endgear | Knochenzepter | 3 × Stufe 3 | 50, zwei Schlüsselknoten |

- `ReferenceCharacterDef` bekommt die Felder `staff_item_id` und `support_runes` (Rune und Stufe).
- **Die Knotenliste von Endgear muss die stärkste sein, die der neue Baum mit 50 Punkten hergibt**, nicht eine von Hand gewählte. Der neue Baum hat mehr Cluster mit Angriff und Krit und zwei neue Schlüsselknoten mit Schaden; die beste Belegung kann deshalb stärker sein als die heutige. Ein Werkzeug im Debug-Build (oder ein Test) sucht sie: von jedem Schlüsselknoten-Paar aus gierig die Knoten mit dem größten Zuwachs an Stärke. Liegt sie über 12 %, werden Knotenwerte gesenkt.
- Dasselbe für Stab und Runen: Endgear trägt den Stab, dessen Eigenschaft mit drei Runen den höchsten gemessenen Faktor ergibt, und die drei Runen dazu. Liegt das über 15 %, werden Runen oder Eigenschaft gesenkt.

### 9.4 Vorgehen und Reihenfolge der Zahlen

1. **Vorher messen (Etappe 0):** die erste Tabelle aus 9.1 und die Simulationsergebnisse aller sechs Figuren gegen ihren Inhalt (Dungeon-Stufen, Boss-Stufen), mit dem heutigen Kartenpool. Als Tabelle in `docs/migration/NOTES.md`.
2. **Etappe 3:** Die Quelle `STAFF_RUNES` und `staff_runes_max_share = 0.15` kommen dazu. Die drei alten Grenzen bleiben **noch** bei 0,6 / 0,2 / 0,15. Das ist nötig, weil die Ausrüstung ohne Runen bei 57,9 % liegt und eine Grenze von 55 % sofort rot wäre.
3. **Etappe 9:** Sobald die Referenzfiguren Stab und Runen tragen, werden die drei alten Grenzen auf **0,55 / 0,18 / 0,12** gesetzt, in `balancing_ladder.tres` **und** in den Konstanten von `tests/domain/balancing/test_power_budget_limits.gd`, das eine vierte Konstante für Stab und Runen bekommt. Der Kommentar dort und Regel 13 in `CLAUDE.md` nennen danach vier Werte und das Datum 29.11.2026.
4. **Nachher messen:** dieselbe Tabelle wie in Schritt 1 mit Stab, Runen, neuem Baum und ohne die drei Karten; dazu je Rune, Stufe und Stabeigenschaft der gemessene Faktor.
5. **Gegner nachziehen:** Die Figuren werden deutlich stärker (Endgear rund +52 %, die anderen je nach Stab und Runen weniger). Die Zielstärken der Bosse (`base_recommended_power`: heute Warlock 150, Deathknight 335, Seelenhirte 420) und die empfohlene Stärke der Dungeon-Stufen werden aus der neuen Leiter neu abgeleitet, sodass jede Figur ihren Inhalt in der Simulation so knapp schafft wie vorher. Für „Kein Gear“ zeigt die Simulation zusätzlich, was die drei fehlenden Karten ausmachen (Entscheidung F8). **Die Vorher/Nachher-Tabelle und jeder Änderungsvorschlag gehen an Daniel zur Freigabe, bevor eine Zahl eingecheckt wird** (Entscheidung F4).
6. Die Simulationen lesen das `StaffLoadout` der Figur.

### 9.5 Prüfpunkte für die Runen selbst

- Kein einzelner Stab-Build darf im simulierten Dungeon-Lauf mehr als 25 % über dem Mittel aller sinnvollen Builds derselben Figur liegen (Startwert, in `SimulationAssumptionsConfig`).
- Mehrfachprojektile plus Feuerring erreichen zusammen die Grenze von 8 zusätzlichen Geschossen; ein Test hält fest, dass `UpgradeLimits` auch für Runen gilt, auch mit der Eigenschaft Resonanz.
- Ein voll ausgebauter Stab (3 Runen Stufe 3) braucht 27 Runen, mit einem vierten Platz 36. Wie viele Läufe das bei den Startchancen aus 5.8 sind, rechnet Etappe 9 mit den echten Truhen-Zahlen aus und legt es Daniel vor.

---

## 10. Regeln-Fenster, Enzyklopädie, Dev-Werkzeuge

- **Regeln-Fenster (Regel 12):** neue Seite `InfoSection.Category.RUNES` „Stäbe und Runen“: Ein-Stab-Regel, Runenplätze je Stab, jede Rune mit Wirkung je Stufe und Aufschlag, Verschmelzen, Quellen, der Hinweis zum Warlock. Die Seite `PASSIVE_TREE` beschreibt den neuen Aufbau, die Sektoren und alle Schlüsselknoten. Texte stehen in den Configs, nicht im Builder.
- **Begriffe** als `StatTermDef` mit „i“-Tooltip: Fertigkeits-Rune, Unterstützungs-Rune, Runenplatz, Runenstufe, Preis, Stabeigenschaft, Schlüsselknoten, Fassung.
- **Enzyklopädie:** Stäbe und Runen bekommen ein Kapitel; nicht gefundene Runen und Stäbe erscheinen als „???“ (`FoundItems`). Das Runen-Fenster und der Passivbaum bekommen einen `EncyclopediaButton`.
- **Akzentfarben (Regel 14):** Runen-Fenster Bernstein; jede Rune und jeder Stab hat eine eigene `accent_color`.
- **Dev-Werkzeuge** (nur Debug-Build): Item-Geber für alle Stäbe und Runen jeder Stufe; Knopf „alle Passivpunkte“; das Balancing-Panel zeigt den Anteil „Stab und Runen“.
- **Fehlercodes** zentral in `error_codes.gd`: `STAFF_ALREADY_ACTIVE`, `STAFF_LAST_ONE`, `STAFF_HAS_RUNES`, `RUN_NO_STAFF`, `RUN_NO_SKILL_RUNE`, `RUNE_SLOT_OCCUPIED`, `RUNE_WRONG_KIND`, `RUNE_DUPLICATE_SUPPORT`, `RUNE_NO_STORAGE_SPACE`, `RUNE_LAST_SKILL`, `RUNE_MERGE_NOT_POSSIBLE`, `RUNE_MERGE_TOP_LEVEL`, `RUNE_MERGE_NO_SPACE`, `PASSIVE_SOCKET_NOT_ALLOCATED`, `RELIC_TOO_LARGE_FOR_TREE_SOCKET`.

---

## 11. Etappen

Jede Etappe endet mit `powershell -File tools/check.ps1` grün, einem Commit je Zweck (Logik und Szenen getrennt), einem Bericht (fertig / bewusst anders / offene Fragen) und einem Stopp. Der Budget-Test bleibt nach **jeder** Etappe grün. Bis Etappe 9 gemessen hat, stehen die Runen mit den Richtwerten aus 5.4 und den Zielwerten aus 9.2 als Faktoren in der Config.

| Nr. | Inhalt | Prüfschritt |
|---|---|---|
| 0 | Vorher-Messung der sechs Figuren und der Simulation | Tabelle steht in `NOTES.md` |
| 1 | `StaffItemDef`, `StaffConfig`, `StaffTraitDef`, sechs Stäbe als `.tres` (ohne Werte, Eigenschaft eingetragen, aber noch ohne Wirkung), Rezepte, Boss-Beute, Ein-Stab-Regel, Schutz des letzten Stabs | Config-Test lädt alle Stäbe; Tests für `STAFF_ALREADY_ACTIVE` und `STAFF_LAST_ONE`; Stärke aller sechs Figuren unverändert |
| 2 | `SkillRuneDef`, `SupportRuneDef`, `RuneCatalog`, `RuneItemDef`, `StaffRunes`, Einsetzen/Herausnehmen als `plan_*`/`apply_*`, Spielstand 27 mit Migration | Tests je Fehlercode; Migrationstest: Spielstand 26 lädt, hat Stab mit Feuerball-Rune und leere `passive_nodes` |
| 3 | Erweiterungen an `DamageBonusEffect`; `StaffLoadout`; Runen wirken im Dungeon und in der Boss-Arena; Start-Sperre ohne Stab; neue Budget-Quelle `STAFF_RUNES` mit 0,15 (9.4 Schritt 2) | Budget-Test prüft vier Quellen und ist grün; Tests: Schaden, Abklingzeit und Geschosspläne je Rune und Stufe, aus den Config-Werten nachgerechnet; ein Test je Rune für die Arena |
| 3a | Stabeigenschaften ohne Kampfcode: Lehrmeister, Resonanz, Blutpakt | Je Eigenschaft Tests am `StaffLoadout`: Stufe +1 mit Deckel 3; zweite gleiche Rune erlaubt und doppelt gerechnet; Preise entfallen und das Leben sinkt um 15 % je Rune |
| 3b | Stabeigenschaften mit Kampfcode: Salve (`CastPattern`) und Brennglas (Geschosspläne) | Tests: gleicher Schaden pro Sekunde mit und ohne Salve über 30 s; Brennglas-Geschosse treffen dasselbe Ziel; je ein Test für die Arena |
| 4 | Runen-Fenster, Punkte am Stab im Raster, Tooltip, Regeln-Fenster, Enzyklopädie | Bilder über `tools/screenshot.gd` in 1920×1080 und 1280×720 |
| 5 | Runen-Quellen (Truhen, Boss, Händler) und Verschmelzen; **erst jetzt** verlassen die drei Karten den Pool | Tests mit festem Seed; Fehlercodes des Verschmelzens; Test: keine der drei IDs im Kartenpool |
| 6 | Passivbaum: neuer Generator, Config-Klassen, 24 Cluster, 10 Schlüsselknoten, 4 Fassungen als `.tres`; Passiv-Effekte erreichen alle Fähigkeiten (7.4); Relikte in Fassungen prägen (7.7) | Die Tests aus 7.2; jede `.tres` besteht `validate()`; Tests: ein Flächen-Knoten ändert Feuerwelle, Flammenmantel und Meteorschauer, ein Sammler-Knoten den Aufsammelradius; Tests für Prägen in eine Fassung samt beiden Fehlercodes |
| 7 | Passivbaum-Ansicht: Suche, Weg-Vorschau, Vergeben entlang des Wegs, Wert-Vorschau, Orientierung | Tests für `path_to` und Mehrfach-Vergabe; Bilder der Ansicht |
| 8 | Item-Bilder: Zeichenwerkzeug, Back-Skript, Formbild im Raster, alle Bilder aus 8.4, Lizenz-Eintrag | Test „leere Zellen durchsichtig“; Config-Test: jedes Ausrüstungsteil hat ein Bild; Bild von Raster und Lager |
| 9 | Balancing nach 9.2 bis 9.4: Runen und Stabeigenschaften in der Simulation messen und auf die Zielwerte einstellen, stärkste Knotenliste suchen, neue Referenzfiguren, alte Grenzen auf 0,55 / 0,18 / 0,12, Test-Konstanten und Regel 13 nachziehen, Gegner nachziehen | Budget-Test grün mit den neuen vier Grenzen; jeder Faktor höchstens 5 Punkte vom Zielwert; Vorher/Nachher-Tabelle bei Daniel; nur freigegebene Zielstärken eingecheckt |

Die Etappen 6–7 (Baum) und 8 (Bilder) hängen nicht an den Runen und lassen sich vorziehen. Etappe 9 kommt zuletzt.

---

## 12. Akzeptanzkriterien

1. Ein neuer Spielstand startet mit Lehrlingsstab und Feuerball-Rune im aktiven Raster und hat dieselbe gemessene Stärke (100) wie heute.
2. Ein Spielstand der Version 26 lädt ohne Fehler, hat danach Stab und Rune, alle Passivpunkte frei und einen Hinweis dazu.
3. Ein zweiter Stab lässt sich nicht ins aktive Raster legen. Ohne Stab mit Fertigkeits-Rune startet weder Dungeon noch Boss, und der Knopf sagt warum.
4. Jede der sieben Unterstützungs-Runen verändert den Feuerball sichtbar, im Dungeon und in der Boss-Arena, in allen drei Stufen.
5. Mehrfachschuss, Durchschlag und Feuerring erscheinen nicht mehr als Karten.
6. Der Passivbaum hat drei Ringe, 24 Cluster, 10 Schlüsselknoten, 4 Fassungen und rund 240 Knoten; alle Generator-Tests sind grün. In eine vergebene Fassung lässt sich ein 1×1-Relikt prägen, und es wirkt im Dungeon.
7. Suche, Weg-Vorschau, Vergeben entlang des Wegs und Wert-Vorschau funktionieren mit Maus; Zurücknehmen trennt nie Knoten vom Start.
8. Alle 31 Ausrüstungsteile, die 6 Stäbe und alle Runen haben ein Bild, das die ganze Form füllt, sich mitdreht und leere Zellen frei lässt.
9. Jede der fünf Stabeigenschaften ändert spürbar, wie der Stab spielt, im Dungeon und im Boss-Kampf, und steht im Tooltip. Keine nennt den Feuerball.
10. Ein voll ausgebauter Stab macht den Charakter spürbar stärker: Endgear liegt bei „Stab und Runen“ zwischen 12 und 15 %. Die Grenzen stehen bei 55 / 18 / 12 / 15 %, der Budget-Test ist grün mit der stärksten Knotenliste und dem stärksten Stab, und jede geänderte Zielstärke ist von Daniel freigegeben.
11. Alles Neue steht im Regeln-Fenster und in der Enzyklopädie; kein neuer Charakterwert ist dazugekommen.

---

## 13. Annahmen (von Claude Code getroffen, bitte widersprechen, wenn etwas nicht passt)

| Nr. | Annahme | Warum |
|---|---|---|
| A1 | Heute gibt es im Code keine Zauber-Auswahl außer den Level-up-Karten im Lauf. Die künftige Auswahl zwischen mehreren Zaubern (Daniel, 29.11.2026) ist die Fertigkeits-Rune. | Siehe 5.9. |
| A3 | Runen haben keine gewürfelten Werte und keine Qualität. | Würfe haben schon die Relikte. |
| A4 | Es bleibt bei 50 Passivpunkten und kostenlosem Zurücknehmen. | Mehr Punkte wären mehr Stärke und damit eine Budget-Frage. |
| A5 | Ein Start in der Mitte statt drei. | TheEndboss hat eine Figur und keine Klassen. |
| A6 | Unterstützungs-Runen kosten Abklingzeit statt Mana. | Es gibt kein Mana, und ein neuer Wert wäre ein Verstoß gegen Regel 9. |
| A7 | Runen wirken auch im Boss-Kampf. | Sie sind der Kern des Builds; `BossFireballBoost` versteht alle sieben schon. |
| A8 | Bilder werden einmal gebacken und als PNG eingecheckt. | Passt zur vorhandenen `ItemIconDef.texture`, kostet zur Laufzeit nichts. |
| A9 | Keine eigene Tasche für Runen. | Sie stapeln sich; eine Tasche lässt sich später nach dem Muster der Essenz-Tasche ergänzen. |
| A10 | Stäbe tragen keine Relikte. | Der Stab hat mit den Runen schon seine eigene Aufgabe. |
| A11 | Stäbe haben keine Zahlenwerte, nur ihre Eigenschaft und ihre Runenplätze. | Daniel will einzigartige Eigenschaften statt bloßer Werte. |
| A15 | Die 15 % verteilen sich auf rund 10 % mehr Schaden durch die Eigenschaft und rund 28 % je Rune der Stufe 3. | Drei Runen und eine Eigenschaft ergeben so das 2,3-Fache (9.1). |
| A13 | Eigenschaften sind fest je Stabart und werden nicht gewürfelt. | Einfacher, und man weiß, wofür man einen Stab herstellt oder jagt. Ein Pool zum Würfeln lässt sich später ergänzen. |
| A14 | Es gibt zwei Eisenstäbe statt einem. | So hat schon die Schmiede zwei verschiedene Builds im Angebot. |

---

## 14. Offene Fragen an Daniel

Keine. F1 bis F9 sind am 29.11.2026 beantwortet und stehen in Abschnitt 0. Was Daniel im Lauf der Umsetzung noch freigibt, steht in 9.4: die Vorher/Nachher-Tabelle und jede geänderte Zielstärke.
