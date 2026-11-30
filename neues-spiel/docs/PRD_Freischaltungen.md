# PRD: Freischaltungen und Fortschrittskette

Stand 29.11.2026, Version 1.2 (alle Entscheidungen F1–F7 eingetragen). Entwurf von Claude Code nach dem Gespräch mit Daniel. Liegt wie die anderen PRDs in
`docs/`. Baut auf `PRD_Beute_Fortschrittskette.md` (Abschnitt 13, Dungeon-Freischaltung) und dem
Fahrplan vom 20.11.2026 auf. Dungeon 2 und Dungeon 3 sind **eigene PRDs**; dieses PRD legt fest, was
wann freigeht, und baut die Sperren für alles, was es schon gibt.

## 1. Anlass

Daniel (29.11.2026): „Ich kann noch keine Eisenbarren schmelzen.“ Grund: Das Rezept verlangt
Schmelz-Level 10, Eisenerz fällt aber schon in der Krypta und bei allen Bossen. Bis Level 10 fehlen
rund 460 Kupferbarren, und auf Schmelz-Level 2–9 schaltet nichts frei.

Daniel: „Lass uns einen Plan machen, wie wir Freischaltungen machen wollen. Was ist am Anfang
gesperrt, was schaltet man wie frei und wann.“ Und: „Wir bauen ggf. erst noch einen weiteren
Dungeon.“

## 2. Entscheidungen (Daniel, 29.11.2026)

| Frage | Entscheidung |
| --- | --- |
| F1 Reihenfolge | **Dungeon 2 kommt vor diesem PRD** (eigenes PRD). Dieses PRD setzt danach seine Sperre (`BOSS_DEFEATED(warlock)`). |
| F2 Eisen schmelzen | **Nur der Warlock-Sieg**, `required_level` 1. |
| F3 Fenster | **Ja, Fenster erscheinen erst nach ihrer Freischaltung.** Welches Fenster wodurch: Tabelle in 6.3. |
| F7 Fenster-Auslöser | **Tabelle in 6.3 wie vorgeschlagen** (Daniel, 29.11.). |
| F4 Alte Spielstände | **Die Kette gilt für alle Spielstände**, auch wenn ein späterer Boss schon besiegt ist. |
| F5 Mithril | **Bleibt wie heute** (1 Erz, Level 20), bis das Dungeon-3-PRD es klärt; hier nur die Boss-Sperre. |
| F6 Aktives Raster | **Wie bisher nur die drei Bosse** (Warlock, Deathknight, Seelenhirte). |

## 3. Ist-Stand (gelesen 29.11.2026)

| Bereich | Heute | Datei |
| --- | --- | --- |
| Dungeons | Nur die Krypta, ab Start frei. Stufen gehen nacheinander frei (höchste geschaffte + 1). | `dungeon/dungeon_content.tres`, `dungeons/crypt.tres` |
| Dungeon-Sperre | System fertig (`DungeonUnlockRequirement`: `DUNGEON_TIER_REACHED`, `BOSS_DEFEATED`), Hinweis „Neuer Dungeon freigeschaltet“ fertig. Kein echter Dungeon nutzt es, nur der Debug-Dummy. | `dungeon_unlock_requirement.gd`, `dungeon_progress.gd`, `dungeon_unlock_hint.gd` |
| Bosse | Warlock, Deathknight, Seelenhirte, Archivar, **alle ab Start offen**. Keine Sperre möglich. | `boss_roster.tres`, `boss_select_panel.gd` |
| Boss-Stufen | Nächste Stufe nach Sieg auf der vorigen (`BossTierCalc`). Archivar ohne Stufen. | `boss_tiers/*_tiers.tres` |
| Stationen | Schmelzofen, Schmiede, Juwelier ab Start im Lager. | `inventory_grid_config.tres` (`starter_station_item_ids`) |
| Schmelze | Kupfer Level 1, **Eisen Level 10**, Mithril Level 20 (1 Erz, keine Quelle, keine Verwendung). | `recipes/smelt_ingot_*.tres` |
| Schmiede | Kupfer Level 1, Eisenteile Level 10–14. | `recipes/craft_iron_*.tres` |
| Juwelier | Schmuck und Rahmen nach Level 1–13, nur Kupfer. | `recipes/craft_copper_*.tres` |
| Eisenerz | Krypta: Elite und Bronze-Truhe ab Stufe 3, Silber/Gold-Truhe, Schatz-Goblin. Alle drei Bosse mit Stufen. | `loot/crypt/*.tres`, `boss_loot/*_material_loot.tres` |
| Fähigkeiten | Feuerball ab Start, alles andere nur im Lauf über Karten. | `unlocked_abilities.gd` |
| Talente | Ränge nach Feuerball-Kills (200 … 15 000). | `mastery/fireball_mastery.tres` |
| Passivbaum | 1 Punkt je Charakter-Level, Level aus allen Kills. | `meta/passive_tree.tres` |
| Aktives Raster | +1 Zeile, wenn Warlock, Deathknight, Seelenhirte auf Stufe 1 besiegt sind, +1 auf Stufe 4. | `active_grid_growth_config.tres` |
| Lager, Taschen, Shop | Gold, kein Fortschritts-Tor. | `economy/*.tres` |
| Fenster | Alle elf Module ab Start sichtbar. | `feature_flags.gd` |

## 4. Grundsatz

**Bosse schalten Inhalte frei, Handwerks-Level schalten Rezepte innerhalb eines Metalls frei.**

- Ein Boss-Sieg öffnet den nächsten Abschnitt: neues Metall, neuer Dungeon, nächster Boss.
- Das Handwerks-Level bestimmt nur, welche Teile eines Metalls man herstellen kann (Eisenhelm vor
  Eisenstiefeln). Das **Schmelzen** eines Metalls hängt nicht an einem hohen Level, sonst liegt
  gefundenes Erz nutzlos herum.
- Talente, Passivbaum, Raster, Lager und Taschen belohnen das Spielen an sich und bleiben, wie sie
  sind. Sie sind keine Inhalts-Tore.
- Jede Sperre steht nur in Daten (`.tres`), nie im Code (Regel 8). Eine gesperrte Sache zeigt immer,
  wie man sie freischaltet („Besiege den Warlock“).

## 5. Die Kette

| Schritt | Frei | Wodurch |
| --- | --- | --- |
| Start | Krypta, Feuerball, Schmelzofen und Schmiede (Kupfer), Warlock; weitere Fenster nach 6.3 | – |
| 1 | Eisen schmelzen, Deathknight, Dungeon 2 (Eisen) | Warlock besiegt |
| 2 | Eisenteile in der Schmiede | Schmiede-Level 10–14 wie bisher |
| 3 | Seelenhirte, Mithril schmelzen, Dungeon 3 (Mithril), sobald es ihn gibt | Deathknight besiegt |
| 4 | Archivar | Seelenhirte besiegt |

Das entspricht dem Fahrplan vom 20.11.2026 (Krypta/Kupfer → Warlock → Dungeon 2/Eisen → Deathknight
→ Dungeon 3/Mithril → Seelenhirte), mit dem Archivar als viertem Boss am Ende.

**Eisen in der Krypta:** Nach der Entscheidung vom 19.11.2026 behält die Krypta den kleinen, seltenen
Eisen-Anteil als Vorgeschmack. Damit das gefundene Erz nicht nutzlos liegt, sinkt die Level-Grenze
für Eisen schmelzen auf 1, gesperrt ist es nur bis zum Warlock-Sieg (F2). Die Haupt-Eisenquelle ist
Dungeon 2.

**Dungeon 2:** Er wird vorher in seinem eigenen PRD gebaut (F1). Dieses PRD gibt ihm
`unlock_requirement = BOSS_DEFEATED(warlock)` (vorhandenes System, kein neuer Code). Dungeon 3 bekommt
`BOSS_DEFEATED(deathknight)`, sobald es ihn gibt.

## 6. Regeln

### 6.1 Boss-Sperre
- `BossEncounterConfig` (bzw. der Eintrag in `boss_roster.tres`) bekommt
  `@export var unlock_requirement: DungeonUnlockRequirement` (`null` = frei). Dieselbe Klasse wie bei
  den Dungeons, damit es ein System bleibt; sie wird dafür in `UnlockRequirement` umbenannt (eigener
  Commit, nur Umbenennung).
- Werte: Warlock `null`, Deathknight `BOSS_DEFEATED(warlock)`, Seelenhirte
  `BOSS_DEFEATED(deathknight)`, Archivar `BOSS_DEFEATED(soul_shepherd)`.
- Reine Funktion in `domain/`, analog `DungeonProgress.is_dungeon_unlocked`: Boss-Siege kommen aus
  `boss_records`.
- `GameState` lehnt den Start eines gesperrten Bosses ab: neuer Fehlercode `BOSS_LOCKED`.
- **Boss-Auswahl:** Gesperrte Bosse stehen ausgegraut mit Schloss und `locked_text` da, ihre Infos als
  „???“ (vorhandene `InfoMask`). Starten geht nicht.
- **Hinweis:** Im Ergebnisfenster des Kampfs, der etwas freischaltet: „Neuer Boss freigeschaltet: …“
  (wie `dungeon_unlock_hint.gd`).
- Enzyklopädie: `encyclopedia_source.gd` gibt heute fest „frei“ zurück; künftig die echte Sperre.

### 6.2 Rezept-Sperre durch Boss
- `RecipeDef` bekommt `@export var unlock_requirement: UnlockRequirement` (`null` = frei), zusätzlich
  zu `required_level`. Gilt für alle Rezeptarten; zuerst genutzt von `smelt_ingot_iron`
  (`BOSS_DEFEATED(warlock)`, `required_level` von 10 auf 1) und `smelt_ingot_mithril` (`BOSS_DEFEATED(deathknight)`).
- `Eligibility` prüft die Sperre vor dem Level. Neuer Fehlercode `RECIPE_LOCKED` mit Meldung
  „Besiege den Warlock“ (Text aus der Sperre).
- Der Schmelzofen nimmt gesperrtes Erz weiter an (es soll gesammelt werden können), schmilzt es aber
  nicht; die Infozeile sagt warum.
- Der Einmal-Hinweis beim ersten Eisenerz (`loot_feedback_config.gd`, heute „… ab Schmelze-Level
  10 …“) nennt künftig die echte Bedingung.

### 6.3 Fenster und Module
Fenster erscheinen erst, wenn sie freigeschaltet sind (F3).

- `FeatureEntry` bekommt eine `unlock_requirement` (`null` = ab Start da). Die Navigation zeigt
  gesperrte Module nicht; beim Freischalten erscheint der Knopf mit einem Hinweis („Neu: Shop“) und
  einer Markierung, bis er einmal geöffnet wurde.
- `UnlockRequirement` bekommt dafür neue Arten. Jede fragt nur den vorhandenen Spielstand ab:
  `DUNGEON_RUN_FINISHED` (mindestens ein Lauf beendet), `MASTERY_RANK_REACHED` (Rang einer
  Fähigkeit), `CHARACTER_LEVEL_REACHED`.
- Stationen sind Items im Lager. Eine gesperrte Station (Juwelier) liegt nicht als Starter im Lager,
  sondern wird beim Freischalten hineingelegt, wie heute fehlende Starter-Stationen beim Laden
  (`InventoryGrid.add_starter_stations`). Ist kein Platz, wartet sie (wie wartende Relikte).
- Die Feature-Flags bleiben der Ein-Aus-Schalter für Entwickler, die Sperre ist Spielfortschritt.

**Entschieden (Daniel, 29.11.2026):**

| Fenster | Erscheint | Grund |
| --- | --- | --- |
| Dungeon, Charakter, Profil, Schmelzofen, Schmiede | ab Start | Kern der ersten Minuten |
| Boss | ab Start (nur Warlock wählbar) | das erste Ziel soll sichtbar sein |
| Enzyklopädie | ab Start | Nachschlagen soll immer gehen |
| Shop | nach dem ersten beendeten Dungeon-Lauf | dann gibt es Beute zum Verkaufen |
| Passivbaum | Charakter-Level 2 (erster Punkt) | dann kann man etwas wählen |
| Juwelier | Krypta Stufe 1 geschafft | erst Ausrüstung, dann Schmuck und Rahmen |
| Talente | Feuerball-Talent Rang 1 (200 Kills) | dann kann man etwas wählen |

Alte Spielstände (F4): Bedingungen, die schon erfüllt sind, schalten beim Laden sofort frei, ohne
Hinweis. Liegt eine Station schon im Lager, bleibt sie dort.

### 6.4 Bestehende Spielstände
Die Kette gilt für alle Spielstände (F4). Eine Sperre fragt immer den aktuellen Spielstand ab
(Boss-Siege, Läufe, Level), Freischaltungen selbst werden nicht gespeichert. Wer einen Boss schon
besiegt hat, für den ist alles dahinter sofort frei. Wer den Deathknight ohne Warlock-Sieg besiegt hat,
behält Sieg und Beute, sieht den Deathknight aber gesperrt, bis der Warlock fällt. Gespeichert wird nur,
welche neuen Fenster schon geöffnet wurden (für die Markierung aus 6.3); dafür steigt
`schema_version` um 1.

### 6.5 Regeln-Fenster und Enzyklopädie (Regel 12)
- Neue Seite oder neuer Abschnitt „Freischaltungen“: die Kette aus Abschnitt 5, aus den Configs
  gebaut (`DungeonInfoBuilder` / `EncyclopediaInfoBuilder`), nicht im Builder-Code.
- Bei jedem gesperrten Rezept, Boss und Dungeon steht die Bedingung.

### 6.6 Dev-Werkzeuge (nur `OS.is_debug_build()`)
- Im Debug-Item-Geber: „Alle Sperren aufheben“ (Schalter, nicht gespeichert) und „Boss als besiegt
  markieren“.

## 7. Offene Fragen

Keine. Umsetzung nach Dungeon 2.

## 8. Tests (GUT, headless)

- Domain: Boss gesperrt/frei je Bedingung (kein Sieg, Sieg über den richtigen Boss, Sieg über einen
  anderen Boss), Rezept gesperrt vor Level-Prüfung, `RECIPE_LOCKED` vs. `RECIPE_LEVEL_TOO_LOW`.
- `SmelterCraft.smelt`: Eisenerz im Ofen ohne Warlock-Sieg schmilzt nicht (`RECIPE_LOCKED`), Kupfer
  daneben schon; mit Warlock-Sieg schmilzt beides.
- `GameState`: Start eines gesperrten Bosses liefert `BOSS_LOCKED`, nichts wird gebucht.
- Config: alle `unlock_requirement` verweisen auf existierende Bosse/Dungeons (`validate()`), die
  Kette hat keinen Kreis und ein Boss ist ab Start frei.
- UI: Boss-Auswahl zeigt gesperrte Bosse mit Bedingung, Start-Knopf aus; Hinweis nach dem
  freischaltenden Sieg.
- Bestehende Tests, die gesperrte Bosse oder Eisen-Schmelzen nutzen, bekommen im Fixture einen
  Warlock-Sieg.

## 9. Etappen für Claude Code

Je Etappe: Tests zuerst, `tools/check.ps1` grün, Commit, Bericht, Stopp bis „weiter“.

1. **Umbenennung** `DungeonUnlockRequirement` → `UnlockRequirement` (reine Umbenennung, eigener
   Commit).
2. **Boss-Sperre in der Domain:** Feld am Boss, reine Prüfung, `BOSS_LOCKED` in `GameState`, Werte in
   `boss_roster.tres`.
3. **Boss-Sperre in der UI:** Boss-Auswahl, Hinweis im Ergebnisfenster, Enzyklopädie, Regeln-Fenster.
4. **Rezept-Sperre:** Feld am Rezept, `Eligibility`, `RECIPE_LOCKED`, Schmelzofen-Infozeile,
   Eisen-Hinweis; `smelt_ingot_iron` auf Warlock-Sieg (Level 1, F2), Mithril auf Deathknight-Sieg.
5. **Fenster-Sperren** (6.3): neue Bedingungsarten, Navigation, Juwelier-Station beim Freischalten,
   Markierung „neu“, `schema_version` + 1.
6. **Dev-Werkzeuge**, CHANGELOG, `docs/migration/NOTES.md`.

Voraussetzung: Dungeon 2 ist gebaut (F1); Etappe 2 setzt seine `unlock_requirement` mit. Dungeon 3
bekommt seine, wenn sein PRD umgesetzt wird.

## 10. Abnahme

- Neuer Spielstand: Nur der Warlock ist als Boss wählbar; die anderen zeigen „Besiege …“. Dungeon 2
  ist gesperrt. Shop, Passivbaum, Juwelier und Talente fehlen, bis ihre Bedingung erfüllt ist.
- Eisenerz aus der Krypta liegt im Ofen und schmilzt nach dem ersten Warlock-Sieg.
- Nach jedem freischaltenden Sieg steht im Ergebnisfenster, was neu frei ist.
- Regeln-Fenster und Enzyklopädie zeigen die Kette.
- Spielstand mit Warlock-Sieg: Deathknight und Eisen sofort frei, keine Migration.
