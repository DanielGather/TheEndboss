# Migrationsplan: TheIdle (TypeScript) → TheEndboss (Godot)

Fahrplan und Haken für die Neuimplementierung. Verbindlich sind die Regeln in `CLAUDE.md`, besonders Regel 11 (Portierung).

- **Referenz** (nur lesen, nie ändern): `C:\Programmieren\Privat\TheIdle`. Alle Quellpfade unten sind relativ zu dessen `src/`, außer wenn ein anderer Ordner genannt ist.
- **Ziel-Pfade** sind Vorschläge und werden in der jeweiligen Phase festgezogen. Abweichungen kommen in `NOTES.md`.
- **Tests**: Zahlen wie „6 Tests" sind die `it()`-Fälle der zugehörigen `*.test.ts` im Referenzprojekt (insgesamt 581 in 70 Dateien). Die TS-Tests sind die Spezifikation.
- **Einordnung** je Modul:
  - *portieren* = Verhalten, Config-Werte, Fehlercodes, erklärende Kommentare und Tests 1:1.
  - *ersetzen* = gleiche Funktion mit Godot-Bordmitteln statt Pixi, React oder Supabase.
  - *nicht portieren* = bewusst weggelassen (Begründung dabei, Gesamtliste unten).
- **Arbeitsweise je Modul**: Tests zuerst portieren (rot sehen), dann implementieren (grün), `powershell -File tools/check.ps1` grün, Commit, Haken setzen. Am Ende einer Phase Bericht (fertig / bewusst anders / offene Fragen) und Stopp.
- **Mit „Vorgabe“ markierte Blöcke** sind der Auftragstext, wörtlich übernommen: bei den Phasen 2 bis 6 der Text der Umplanung „kein Idle-Spiel“ (siehe unten), bei den übrigen das ursprüngliche Projekt-Briefing. Alles unter „Befunde“ stammt aus dem Lesen des Referenzcodes und ist meine Einschätzung, keine Vorgabe.
- **Beschlüsse:** Alle 32 Punkte der Tabelle „Offene Entscheidungen" (ganz unten) sind entschieden. Wo ein Befund in den Phasen noch „Vorschlag" oder „Entscheidung nötig" sagt, gilt die Tabelle. Die Beschlüsse 1–18 stammen aus der Abnahme von Phase 0, die Beschlüsse 19–24 aus der Umplanung „kein Idle-Spiel", die Beschlüsse ab 25 aus den Berichten zu den Teilphasen 4a und 4b (29 bis 31 gelten für 5a, ab 32 für 5b); dadurch ist Beschluss 5 geändert und sind die Beschlüsse 4 und 6 gegenstandslos. Abweichungen vom Referenzverhalten (Beschlüsse 5, 7–15 und 19–31) stehen in `NOTES.md`.

## Umplanung: kein Idle-Spiel

Das Spiel ist **kein Idle-Spiel** mehr (Beschluss 19). Es besteht nur noch aus Schmelze, Schmiede, Dungeon, Boss-Kampf, Charakter (Stats, Ausrüstungsraster) und Profil. Es gibt keinen Idle- und keinen Offline-Fortschritt. Rohstoffquelle ist ausschließlich der Dungeon (Gegner-Drops). Hergestellt wird auf Knopfdruck, Echtzeit läuft nur in Dungeon und Boss-Kampf.

**Entfällt komplett:** Holzfäller, Bergbau, Sägewerk (Panels, Configs, Talente), `gathering.ts`, `gatheringNodes.config.ts`, `processing.ts` (zeitbasiertes Herstellen), `actionModifiers.ts`, `progressionEngine.ts` (Tick), `devTools.config.ts`, `yieldProgress`, `activeAction`, `bankedProgressMs`, `accountResourceTotals`, Talentpunkte und `spend_talent_point`, die Hooks `useNow`/`useSkillActionPanel`, die Items `raw_log_*` und `plank_*` und der Skill „combat“ (im Referenzcode ungenutzt). Die Einzelheiten stehen in der Tabelle „Nicht portieren“ unten, die Begründung in `NOTES.md` („Kein Idle-Spiel“).

Die Phasen 2 bis 6 sind dafür neu zugeschnitten (Phase 3 „Idle-Engine“ gibt es nicht mehr, Phase 4 ist in 4a und 4b geteilt, Phase 5 ist die erste spielbare Scheibe ohne Tick). Die Phasen 1 und 7 bis 10 sind inhaltlich unverändert, ergänzt ist nur die Anbindung ans Spiel: Dungeon und Boss buchen ihre Ergebnisse über `GameState.collect_dungeon_loot` und `GameState.record_combat_totals`.

## Übersicht

| Phase | Titel | TS-Tests zu portieren | Status |
|---|---|---|---|
| 0 | Grundgerüst | – | erledigt |
| 1 | Golden Samples (Stats) | 18 (4 entfallen, Beschluss 3) | erledigt |
| 2 | Domain-Basis | 54 (15 entfallen mit den Idle-Modulen; 9 Tests der Schmiede-Rezepte aus Phase 4 und 4 Form-Tests aus Phase 3 vorgezogen) | erledigt |
| 3 | Raster und Item-Upgrade | 72 (7 entfallen, Beschluss 7; 4 Form-Tests in Phase 2 vorgezogen) | erledigt |
| 4a | Handwerk und Beute | 47 (9 entfallen: 6 Server-Plausibilität nach Beschluss 7, 1 `accountResourceTotals`, 2 `legacyIds`; + 22 neu geschriebene Tests für das Schmelz-Herstellen) | erledigt |
| 4b | Spielstand | 0 (alle Tests neu: `SaveData`, Strukturprüfung, Repository; 146 neue Tests) | erledigt |
| 5a | Zustand und Speichern (ohne Oberfläche) | 0 (`formatActionDuration` entfällt; alle Tests neu: Feature-Flags, Wiederherstellen, Wegsichern, SaveService, GameState, Endwerte; 159 neue Tests, insgesamt 755) | erledigt |
| 5b | Oberfläche (alles mit Szenen) | 0 (neu: Smoke-Test) | offen |
| 6 | Restliche UI | 10 (teils ersetzt) | offen |
| 7 | Boss-Arena | 39 | offen |
| 8 | Dungeon | 120 (15 entfallen, Beschluss 14; Tilemap zurückgestellt, 3 Tests nicht portiert) | offen |
| 9 | Effekte und Politur | 64 (Framework wird ersetzt, Tests nur als Wertspezifikation) | offen |
| 10 | Plattform | – | offen |

Die Summe der portierten Tests ohne die Effekt-Tests aus Phase 9 ist 360 (18 + 54 + 72 + 47 + 10 + 39 + 120; der Plan sagte 362, bis in 4a die zwei `legacyIds`-Tests von `bossLoot.test.ts` mit den Legacy-IDs wegfielen). Mit den Idle-Modulen entfallen 83 Tests (Gathering 7, Gathering-Nodes 6, Herstellen mit Zeit 11, Aktions-Modifikatoren 5, Talente 33, Skill-Configs von Holzfäller, Bergbau und Sägewerk 9, Fortschritts-Engine 7, Dauer-Format 5).

---

## Phase 0 – Grundgerüst

> **Vorgabe:** Phase 0 – Grundgerüst (dieser Schritt).

- [x] **Projektgerüst** — `project.godot` (gl_compatibility, 1920×1080, `canvas_items`/`keep`, Nearest-Filter, Pixel-Snapping, `untyped_declaration` = Error), `.gitignore`, `.gitattributes`, `.editorconfig`, Ordnerstruktur
- [x] **GUT 9.7.1** — `addons/gut`, Plugin aktiv, `.gutconfig.json` (anfangs 9.6.1, vor Phase 4a auf 9.7.1 aktualisiert, siehe `NOTES.md`)
- [x] **Test-Runner** — `tools/run_tests.ps1` (Exit 2 bei nicht ladbaren Skripten), `tools/check.ps1` (gdformat → gdlint → Tests)
- [x] **Smoke-Test** — `SmokeTally` + `tests/domain/test_smoke.gd`, drei Gegenproben (rot → Exit 1, untypisiert → Exit 2, frische `class_name` ohne Import → grün)
- [x] **CLAUDE.md**, **docs/reference/** (Momentaufnahme von Steam-Audit und Asset-Lizenzen), **PLAN.md**, **NOTES.md**, **README.md**

Der Smoke-Test (`src/domain/smoke_tally.gd`, `tests/domain/test_smoke.gd`) wurde in Phase 1 entfernt, nachdem echte Domain-Tests den Unterbau belegen.

---

## Phase 1 – Golden Samples (Stats)

> **Vorgabe:** Phase 1 – Golden Samples (Stats). Quellen: stats.ts, character.config.ts, computeStats.ts, equipment.config.ts, validateEquipmentConfig.ts (+ Tests). Ergebnis: Outcome/Fehlercodes, Config-Resource, pure Domain-Funktion, typisierte Klasse statt Dictionary, Config-Test – alles dokumentiert in PATTERNS.md.

Diese Phase legt die Muster fest, die alle späteren Phasen kopieren. `docs/migration/PATTERNS.md` entsteht hier. Test-Ordner (Beschluss 1): `tests/config/`, `tests/ui/` und `tests/features/` spiegeln `src/config`, `src/ui` und `src/features`; ein Ordner wird mit dem ersten Test darin angelegt.

- [x] **Outcome + Fehlercodes** — neu (Regel 6) → `src/domain/outcome.gd`, `src/domain/error_codes.gd`, `tests/domain/test_outcome.gd` — *neu, Grundlage für alle Phasen*
- [x] **Charakterwerte (Definition)** — `features/character/model/stats.ts` (`StatKey`, `STAT_DEFS`, `formatStatValue`) → `src/domain/stats.gd` (Enum `StatKey`, Definitionen, `format_stat_value`) — *portieren*
- [x] **Basiswerte und Grenzen** — `features/character/config/character.config.ts` (`STAT_RANGES`) → `src/config/character_config.gd` + `.tres` mit `StatRange` (`min_value`, `max_value`; `max_value = INF` heißt „kein Cap", kein `has_max`; Beschluss 2), `tests/config/test_character_config.gd` (lädt `.tres`, ruft `validate()`) — *portieren*
- [x] **Statistik-Berechnung** — `features/character/model/computeStats.ts` (+ `computeStats.test.ts`, 15 Tests) → `src/domain/stat_calculator.gd`, typisierte Klassen `StatBlock`, `ActiveItem`, `StatBreakdown`, `FinalStats` (kein untypisiertes Dictionary), `tests/domain/test_stat_calculator.gd` — *portieren*
- [x] **Ausrüstungs-Stats** — `features/character/config/equipment.config.ts` (+ `equipment.config.test.ts`, 3 Tests) → Pflichtfeld `stats` (typisierter Stat-Satz) direkt am Ausrüstungs-Item statt einer eigenen `EQUIPMENT_ITEM_DEFS`-Liste (Beschluss 3). Phase 1 baut die Stats-Klasse und lässt die 3 Tests mit Fixtures laufen; die fünf Kupferteile als `.tres` entstehen mit den Items in Phase 2 — *portieren*

### Befunde

- `legacyIds` an `EquipmentItemDef` (und `saveItemIdRenames`) nicht portieren (Regel 11).
- `percentBonus` hat im Referenzcode keine Quelle und ist immer 0. Das Feld bleibt trotzdem in `StatBreakdown`, weil `StatRow` generisch dafür gebaut ist. 1:1 übernehmen.
- `StatRange.max` ist im Referenzprojekt optional („kein Cap", z. B. Leben, Schaden). **Entschieden (Beschluss 2):** `max_value = INF` bedeutet „kein Cap", kein `has_max` und kein `null` (Regel 4). Das Muster kommt in `PATTERNS.md`.
- `formatStatValue` rundet mit `Math.round((value + Number.EPSILON) * 100) / 100`. `Math.round` rundet bei .5 immer auf, `roundf` weg von null. Für positive Werte gleich, den `+EPSILON`-Trick aber mit übernehmen (der Kommentar nennt 1,005 und 0,25 als Anlass).
- **Keine Abhängigkeit auf Phase 2 mehr:** Zwei der vier Tests von `validateEquipmentConfig.test.ts` brauchten die echte Item-Config. Mit Beschluss 3 entfallen alle vier Tests (siehe nächster Punkt).
- **Entschieden (Beschluss 3):** Die Ausrüstung bekommt das Pflichtfeld `stats` direkt am Item. „ID existiert in `ITEM_DEFS`", „Typ passt" und „jedes Ausrüstungs-Item hat Stats" sind damit strukturell unmöglich (Regel 4). `validateEquipmentConfig.ts` (4 Tests) und `validateEquipmentConfigInDev` (console.warn beim Start) werden nicht portiert, Phase 1 hat 18 statt 22 Tests. Übrig bleibt die Prüfung auf doppelte IDs, sie liegt in `GameContent.validate()` (Phase 2).
- `equipment.config.ts` importiert `BOSS_LOOT_EQUIPMENT_STATS_DEFS`. Phase 1 deckt nur die fünf Kupferteile ab, die Boss-Beute-Stats kommen mit Phase 4a.
- `characterStore.ts` (React-Selector) und `shared/types/characterStatValues.ts` (strukturelle Kopie von `StatKey` wegen der TS-Importregel) entfallen: *ersetzen* durch `GameState.get_final_stats()` (Phase 5) und den einen `StatBlock`.

---

## Phase 2 – Domain-Basis

> **Vorgabe (Umplanung):** Phase 2 Domain-Basis: SkillType nur SMELTING und SMITHING; Leveling; Level-Kurven (2 Skills); Eligibility; Items (Erze, Barren, Ausrüstung mit Pflichtfeld `shape`; keine Holz-/Brett-Items); Inventar-Kategorien, -Stock, Besitz; GameConfig nur mit `max_frame_delta_ms` (Tick- und Autosave-Intervall entfallen); Rezept-Configs für Schmelze und Schmiede, beide OHNE Produktionszeit; Skill-Configs für smelting und smithing ohne Talentbaum; GameContent.

Weiter gültig aus dem ursprünglichen Briefing: Items als Resource-Hierarchie, Ausrüstung mit Pflichtfeld `shape` (Regel 4), alle Configs als `.tres` plus Config-Test, Configs gebündelt als `GameContent`.

Quellen liegen unter `shared/game-rules/`, sofern nicht anders angegeben.

- [x] **Skill-Typen** — `shared/types/database.ts` (`SkillType`, `RecipeInput`) → `src/domain/skills.gd` (`Skills.SkillType`, Enum nur `SMELTING` und `SMITHING`, wie `Stats.StatKey`), `src/domain/recipe_input.gd` (Resource mit `validate()`) — *portieren*; `GATHERING_SKILLS`, `RECIPE_SKILLS`, die Skills `woodcutting`/`mining`/`sawmill`/`combat` und die Supabase-Zeilentypen derselben Datei (`CharacterRow`, `CharacterSaveRow`, `AccountStatsViewRow`, `BossEncounterResultRow`) *nicht portieren*
- [x] **Leveling** — `leveling.ts` (+ `leveling.test.ts`, 6 Tests) → `src/domain/level_curve.gd` (`LevelCurve`, `build_formula_curve`, `build_table_curve`, `apply_xp`, `xp_progress_fraction`), `src/domain/xp_application.gd` (Ergebnis von `apply_xp`), Test — *portieren*
- [x] **Level-Kurven (2 Skills)** — `skillLevelCurves.ts` → `GameContent.get_level_curve(skill_type)` (baut die Kurve aus `SkillConfig.build_level_curve()`), getestet in `test_game_content.gd` und `test_skill_config.gd` — *portieren*; nur Schmelzen und Schmieden, ein Zweig je Enum-Wert
- [x] **Berechtigung** — `eligibility.ts` (+ `eligibility.test.ts`, 4 Tests) → `src/domain/eligibility.gd` (`get_recipe_blocker` gibt ein `Outcome` zurück), Test — *portieren*; `RecipeBlockerCode` wird Teil von `ErrorCodes` (`RECIPE_LEVEL_TOO_LOW`, `RECIPE_MISSING_MATERIALS`)
- [x] **Item-Form** — `inventoryGrid.ts` (`parseShapeRows`, `describeShapeRowsProblem`; 4 Tests aus `inventoryGrid.test.ts`) → `src/domain/item_shape.gd` (`ItemShape`, Resource mit `rows`, `parse_rows`, `describe_rows_problem`, `validate()`), `tests/domain/test_item_shape.gd` — *portieren* (aus Phase 3 vorgezogen: `shape` ist Pflichtfeld jeder Ausrüstung, `ItemShape` muss sich deshalb selbst prüfen; Zellen sind `Vector2i` statt `GridCell`)
- [x] **Items** — `items.config.ts` (+ `items.config.test.ts`, 6 Tests) → `src/config/item_def.gd` (`@abstract` Basis), `stackable_item_def.gd` (Erze, Barren), `grid_equipment_item_def.gd` mit Pflichtfeldern `equipment_slot`, `shape` und `stats` (Beschluss 3), `src/config/items/*.tres` (6 Ressourcen: Kupfer-, Eisen- und Mithril-Erz sowie -Barren, dazu 5 Ausrüstungsteile; keine `raw_log_*`, keine `plank_*`), Config-Test `tests/config/test_item_defs.gd` — *portieren*; 4 der 6 Tests laufen dort, „rejects a duplicate id" folgt mit `GameContent`, „necklaces and rings" lief bis 4a als `pending` und ist mit den Boss-Items (Phase 4a) echt, „resource item with an equipment_slot" ist als Laufzeittest nicht mehr möglich (Regel 4) und durch eine Strukturprüfung ersetzt
- [x] **Inventar-Kategorien** — `inventoryCategories.ts` → `src/domain/inventory_category.gd` (`InventoryCategory.Category`, `category_for_item`, `INVENTORY_SLOT_CAP = 16`), Test `tests/domain/test_inventory_category.gd` — *portieren*
- [x] **Mengen-Inventar** — `inventoryStock.ts` (+ `inventoryStock.test.ts`, 10 Tests) → `src/domain/inventory_stock.gd` (`adjust_quantity` bekommt `GameContent` als Parameter), Test `tests/domain/test_inventory_stock.gd` — *portieren*
- [x] **Besitz-Zählung** — `ownedItems.ts` (+ `ownedItems.test.ts`, 4 Tests) → `src/domain/owned_items.gd` (`count_items_in_grids(active_grid, storage_grid)`), `src/domain/grid_item_entry.gd` (`GridItemEntry`, schon hier angelegt, siehe Befund), Tests `test_owned_items.gd` und `test_grid_item_entry.gd` — *portieren*
- [x] **Spiel-Zeitwerte** — `game.config.ts` → `src/config/game_config.gd` + `game_config.tres` mit nur einem Feld, `max_frame_delta_ms` (Referenz: `maxTickDeltaMs` = 1000), Config-Test — *portieren (gekürzt)*; `tickIntervalMs` und `autosaveIntervalMs` entfallen (Beschluss 24)
- [x] **Schmelz-Rezepte** — `recipes.config.ts` (+ `recipes.config.test.ts`, 7 Tests) → `src/config/recipe_def.gd` (`@abstract` Basis mit `id`, `output_item_id`, `required_level`, `xp_reward`, `inputs`), `smelting_recipe_def.gd` (+ `output_quantity`) + `src/config/recipes/*.tres` (3 Rezepte), Tests `tests/config/test_smelting_recipe_def.gd` (4 der 7 Tests dort, die 4 mit Item-Liste bei `GameContent`; „non-recipe skill_type" ist nicht mehr darstellbar und durch eine Prüfung von `get_skill_type()` ersetzt), **ohne `action_duration_seconds`** (keine Produktionszeit, Beschluss 20), Config-Test — *portieren*; die drei Sägewerk-Rezepte *nicht portieren*; Eingabe, Ausgabe, Level-Anforderung und XP 1:1
- [x] **Schmiede-Rezepte** — `smithingRecipes.config.ts` (+ `smithingRecipes.config.test.ts`, 9 Tests) → `src/config/smithing_recipe_def.gd` + `src/config/recipes/*.tres` (5 Rezepte, alle mit Kupferbarren), Test `tests/config/test_smithing_recipe_def.gd` (6 der 9 Tests dort, die übrigen bei `GameContent`) — *portieren* (aus Phase 4 vorgezogen, siehe Befund); die Schmiede hat in der Referenz nie eine Produktionszeit gehabt
- [x] **Skill-Configs** — `smelting.config.ts` (2 Tests), `smithing.config.ts` (2 Tests) → `src/config/skill_config.gd` (`max_level`, Level-Kurve `xp_per_level`, `build_level_curve()`; kein Talentbaum, keine optionalen Felder; Beschluss 5), `src/config/skills/smelting.tres` und `smithing.tres`, Test `tests/config/test_skill_config.gd` — *portieren*
- [x] **GameContent** — neu → `src/config/game_content.gd` + `game_content.tres`, Tests `test_game_content.gd` und `test_game_content_references.gd` (10 portierte Ablehnungsfälle + 1 neuer), Hilfe `tests/config/content_fixture.gd`; bündelt alle Configs und prüft Verweise (`validate()`: doppelte IDs, unbekannte Item-IDs in Rezepten, Ausrüstung nie als Schmelz-Rezept-Ergebnis, Ausrüstung als Ergebnis jedes Schmiede-Rezepts) — ersetzt die `validate*`-Aufrufe aus `main.tsx` — *ersetzen*

### Befunde

- **Reihenfolge:** `ownedItems.ts` braucht `GridItemEntry` aus `inventoryGrid.ts` (Phase 3). Vorschlag: den kleinen typisierten `GridItemEntry` (`instance_id`, `item_id`, `column`, `row`, `rotation_quarter_turns`) schon in Phase 2 als eigene Datei anlegen.
- **Import-Zyklus entfällt:** `items.config.ts` importiert `BOSS_LOOT_ITEM_DEFS` aus `bossLoot.ts`. Mit `GameContent` als gebündeltem Objekt gibt es den Zyklus nicht mehr. Die Boss-Items kamen in Phase 4a als normale `GridEquipmentItemDef`-Ressourcen dazu.
- **Schmiede-Rezepte in Phase 2:** Die Vorgabe nennt sie in Phase 2 („Rezept-Configs für Schmelze und Schmiede") und noch einmal in Phase 4a. Sie liegen hier, weil `GameContent.validate()` dann schon alle Rezepte kennt; Phase 4a nutzt sie nur. Soll die Config stattdessen mit `smithing_craft` nach 4a, wandern die Zeile und die 9 Tests dorthin.
- **Item-Bestand 11 statt 17 (ab Phase 4a 21 mit den zehn Boss-Items):** Mit Holzfäller und Sägewerk entfallen `raw_log_*` und `plank_*` (6 Items). Tests, die eines davon als „irgendein Ressourcen-Item" benutzen, wechseln auf ein Kupfer-Item: `inventoryGrid.test.ts` (2 Stellen), `bossLootClaim.test.ts` (1), `smithingCraft.test.ts` (unbeteiligtes Inventar). Das sind reine Fixture-Änderungen, die Testzahlen bleiben.
- **Schmelz-Rezepte (Zahlen aus `recipes.config.ts`):** Kupferbarren = 10 Kupfererz, Stufe 1, 10 XP; Eisenbarren = 1 Eisenerz, Stufe 10, 30 XP; Mithril-Barren = 1 Mithril-Erz, Stufe 20, 80 XP; Ausgabe jeweils 1. `xp_reward` ist überall eine ganze XP-Zahl (`int`). `action_duration_seconds` und die zugehörige Prüfung in `validateRecipesConfig` entfallen. Der Test „rejects a non-recipe skill_type" nimmt in der Referenz `woodcutting`; hier prüft er `SMITHING` an einem Schmelz-Rezept. Die Rezepte für Eisen- und Mithril-Erz bleiben als Config-Daten, sind aber unerreichbar, bis ein Gegner das Erz droppt; die Drops stellt Daniel später in der Gegner-Config ein (Beschluss 21).
- **Skill-Config:** Beide Skills haben `maxLevel` 20. Die Länge der Kurve ist eine Invariante: `xpPerLevel.length == maxLevel - 1` (steht in jedem `validate*`). Eine Klasse mit zwei `.tres` genügt, Regel 8 verlangt einen Test je Klasse, geladen werden beide `.tres`.
- **Zahlentypen:** Die Level-Kurve rechnet mit `pow` (Float) und `Math.floor` (`floori(50.0 * pow(l, 1.4))`). XP, Mengen und Stufen sind `int`. In GDScript ist `int / int` eine Ganzzahldivision (Warnung `INTEGER_DIVISION`), gewollte Ganzzahl-Division läuft über `floori()` (siehe `PATTERNS.md`, Abschnitt 7). Die Integer-Centi-Mathe der Referenz gehörte zu Gathering, Herstellen und Talenten und entfällt mit ihnen.
- **`max_frame_delta_ms`:** Der Referenzwert 1000 ms stammt vom 100-ms-Tick und ist für einzelne Frames in Dungeon und Boss großzügig. Er ist der Startwert; ob er passt, zeigt sich in Phase 7 und lässt sich dann in der `.tres` ändern.
- Item-Icon-Farben sind im Referenzprojekt fest in `ItemIcon.tsx` einkodiert (Verstoß gegen Regel 8). In Phase 5 als Config-Resource anlegen.
- Der Config-Test pro Resource-Klasse braucht einen Ort. Vorschlag: `tests/config/` (spiegelt `src/config/`). Das geht über die Zeile „tests spiegelt src/domain und src/adapters" in `CLAUDE.md` hinaus und ist deshalb eine Entscheidung (Beschluss 1).

---

## Phase 3 – Raster und Item-Upgrade

> **Vorgabe (Umplanung):** Phase 3 Raster und Item-Upgrade: inventoryGrid (+ Config), itemUpgrade (+ Config); gridGeometry bleibt in Phase 6.

Quellen liegen unter `shared/game-rules/`, sofern nicht anders angegeben.

- [x] **Raster-Logik** — `inventoryGrid.ts` (+ `inventoryGrid.test.ts`, 49 Tests, davon 4 für die Form schon in Phase 2, bleiben 45), `inventoryGrid.config.ts` → `src/domain/inventory_grid.gd` (Zellen als `Vector2i`, `ItemShape` und `GridItemEntry` aus Phase 2, `GridPlacement`, `GridLayouts`, `GridMove`, `check_placement`, `find_first_fit`, `plan_grid_move`, `repair_grid_layouts`, `build_starter_storage_grid`), `src/config/inventory_grid_config.gd` + `.tres` (aktiv 4×6, Lager 12×12, Starter-Items), Tests — *portieren*. Gebaut in vier Commits: Config (`InventoryGridConfig`), Platzierung (`rotate_shape`, `get_occupied_cells`, `check_placement`, `find_first_fit`, `validate_grid_layout`, `add_item_to_grid`), Verweisprüfung in `GameContent` (`validateInventoryGridConfig`, 5 Tests) und Verschieben/Reparatur/Starter-Raster. Dazu die Datentypen `GridPlacement`, `GridLayouts` (mit Enum `GridName`), `GridMove`, `GridMovePlan` und `GridAddition`. Tests: `test_inventory_grid.gd`, `_shapes.gd`, `_layout.gd`, `_move.gd`, `_repair.gd`, `test_grid_placement.gd`, `test_grid_layouts.gd`, `test_inventory_grid_config.gd`; 45 portierte Tests plus Zusätze
- [x] **Item-Upgrade** — `itemUpgrade.ts` (+ `itemUpgrade.test.ts`, 24 Tests), `itemUpgrades.config.ts` (+ `itemUpgrades.config.test.ts`, 10 Tests) → `src/domain/item_upgrade.gd` (`plan_item_upgrade`, `apply_item_upgrade`, `get_upgrade_bonus_percent`, `get_item_upgrade_level`), `item_upgrade_state.gd`, `item_upgrade_plan.gd`, `src/config/item_upgrade_config.gd` (+ `item_upgrade_def.gd`, `item_upgrade_step_def.gd`) + `.tres`, Tests — *portieren*; `findItemUpgradesPatchViolation` entfällt samt 7 Tests (Beschluss 7), es bleiben 17 + 10 Tests. Die `.tres` hatte in Phase 3 die fünf Kupferteile; die zehn Warlock-Einträge kamen mit den Boss-Items in Phase 4a dazu (jetzt 15 Einträge)

### Befunde

- **`findItemUpgradesPatchViolation` entfällt (Beschluss 7).** `SAVE_ITEM_UPGRADE_DECREASED` ("sinkt nie") gibt es lokal nicht. Die drei übrigen Codes (`SAVE_INVALID_ITEM_UPGRADES`, `SAVE_ITEM_UPGRADES_UNKNOWN_INSTANCE`, `SAVE_ITEM_UPGRADE_LEVEL_TOO_HIGH`) gelten in 4b mit gleicher Bedeutung für die Prüfung beim Laden: `SaveData.from_dict` prüft Struktur und Inhalt der Datei für sich allein (`SaveContentCheck`).
- **Plan/Apply-Muster ist schon da:** `planItemUpgrade`/`applyItemUpgrade` und `planGridMove`. Die Ergebnis-Union (`{ ok: true, … } | { ok: false, code }`) wird zu `Outcome` plus einer typisierten Plan-Klasse (Regel 4/5/6). Muster in `PATTERNS.md` (Abschnitte 2 und 5) kopieren.
- Die Starter-Items (`iron_hat`, `copper_gloves`, `copper_boots`) landen im Lager eines neuen Charakters. Im Referenzprojekt legt die Edge Function `create-character` den Start-Spielstand an. Lokal: `SaveData.create_new()` (Phase 4b), das `build_starter_storage_grid` nutzt.
- Fixtures mit `raw_log_normal` (2 Stellen in `inventoryGrid.test.ts`) wechseln auf ein Kupfer-Item, siehe Phase 2.
- Nach Phase 4a (Boss-Items) die Tests „jedes Ausrüstungs-Item hat einen Upgrade-Eintrag" (`validateItemUpgradesConfig`) auf den vollen Bestand laufen lassen. **Erledigt in 4a:** `test_every_real_equipment_item_has_stats_and_an_upgrade_entry` (15 Items) in `test_game_content_upgrade_references.gd`.
- **Ergebnis Phase 3:** Die Zahlen stimmen mit dem Plan: 45 + 17 + 10 = 72 portierte Tests (Aufteilung der Raster-Tests auf die Testdateien steht in deren Kopfzeilen), dazu Zusatztests. Abweichungen und Befunde stehen in `NOTES.md` („Raster-Logik (Phase 3)“, „Item-Upgrade (Phase 3)“, „Reparatur: Item ohne Form blockiert die Items dahinter“), die Muster in `PATTERNS.md` (Abschnitte 11 und 12).
- **Für Phase 4a (umgesetzt, siehe dort):** `add_item_to_grid` gibt ein `Outcome` zurück (Erfolg `GridAddition` mit dem neuen Raster, Fehlschlag `GRID_NO_SPACE` oder `GRID_UNKNOWN_ITEM`); `plan_smithing_craft` und `plan_boss_loot_claim` rufen es mit `game_content.get_equipment_shapes_by_item_id()` und `game_content.inventory_grid_config.storage_grid_size` auf. Mit den Boss-Items schlägt `GameContent.validate()` so lange fehl, bis `item_upgrade_config.tres` die zehn Warlock-Einträge hat (Werte aus `itemUpgrades.config.ts`: je drei Schritte mit +5 %, Kosten in Eisenbarren, siehe die Tabelle in der Referenz).
- **Für Phase 4b (umgesetzt, siehe dort):** `SaveData.from_dict` ruft `InventoryGrid.repair_grid_layouts(layouts, game_content)` auf; `SaveData.create_new()` nutzt `InventoryGrid.build_starter_storage_grid(game_content)`. Die Strukturprüfung lehnt ein Nicht-Ausrüstungs-Item in einem Raster ab (Beschluss 28, Befund zur Reparatur in `NOTES.md`).
- **Für Phase 5:** `GameState.move_grid_item` führt `InventoryGrid.plan_grid_move` aus und ersetzt seine Raster durch `GridMovePlan.resulting_layouts`; `GameState.upgrade_item` baut aus seinem Zustand einen `ItemUpgradeState`, ruft `ItemUpgrade.plan_item_upgrade`/`apply_item_upgrade` und übernimmt Inventar und Stufen. Die Stärke fließt über `ItemUpgrade.get_upgrade_bonus_percent` in `ActiveItem.upgrade_bonus_percent` (Regel 9).

---

## Phase 4 – Handwerk, Beute, Spielstand

> **Vorgabe (Umplanung):** Phase 4 Handwerk, Beute, Spielstand, in 4a und 4b mit Stopp dazwischen. 4a: smithingCraft, Schmiede-Rezepte, NEU Schmelz-Herstellen (`plan_smelting_craft`/`apply_smelting_craft` nach dem Vorbild von smithingCraft, Tests neu geschrieben; Eingabe, Ausgabe, Level-Anforderung und XP aus recipes.config.ts 1:1), bossLoot (+ Claim), dungeonLoot, `GameEvent` (CRAFTED, LEVEL_UP) als Ersatz für ResolveEvent. 4b: SaveData Schema 1 (skills smelting/smithing, inventory, active_grid, storage_grid, account_stats, item_upgrades, boss_records), Strukturprüfung in from_dict, SaveRepository + LocalFileSaveRepository.

Weiter gültig aus dem ursprünglichen Briefing: `to_dict`/`from_dict` sind die einzige Dictionary-Grenze; `LocalFileSaveRepository` schreibt JSON in `user://`, atomar.

**Stopp nach 4a:** Bericht (fertig / bewusst anders / offene Fragen), dann erst 4b.

Quellen liegen unter `shared/game-rules/`, sofern nicht anders angegeben.

### 4a – Handwerk und Beute (47 portierte Tests + 22 neue)

Gebaut in 13 Commits (GUT-Update, dann je Modul einer) plus dem Doku-Commit. Tests insgesamt: 322 vor 4a, 450 danach (+128: 47 portierte, 22 neue Schmelz-Tests, 59 Zusätze und Ergänzungen bestehender Tests). Alle Mutationsproben (PATTERNS Abschnitt 13) wurden erkannt; zwei Mutanten in `dungeon_loot.gd` sind äquivalent (`adjust_quantity` lehnt Menge 0 und unbekannte IDs selbst ab).

- [x] **GUT 9.7.1** (Vorab-Commit) — nur `addons/gut` getauscht, 322 Tests wie vorher, die Warnung „may not be compatible with Godot 4.7.2" ist weg (siehe `NOTES.md`)
- [x] **Account-Stats** — `accountStats.ts` (+ `accountStats.test.ts`, 11 Tests, davon 6 für `findAccountStatsPatchViolation`) → `src/domain/account_stats.gd` (`AccountStats` mit `equipment_crafted_count`, `total_damage_dealt`, `dungeon_kill_count`; `create`, `create_empty`, `add_combat_run_totals`, `add_crafted_equipment`), `src/domain/combat_run_totals.gd`, Test `test_account_stats.gd` (5 portierte + 3 Zusätze) — *portieren*; `findAccountStatsPatchViolation` entfällt samt Tests (Beschluss 7). Steht nicht in der Vorgabe, wird aber von `smithing_craft` (Zähler `equipment_crafted_count`) und von `GameState.record_combat_totals` gebraucht
- [x] **Ereignisse** — `types/resolveActions.ts` (`ResolveEvent`) → `src/domain/game_event.gd` (`GameEvent` mit Enum `Kind` = `CRAFTED` und `LEVEL_UP`, `skill_type`, `message`; Fabriken `crafted` und `level_up` mit den Texten der Referenz), Test `test_game_event.gd` (5, neu) — *ersetzen*; `gathered` und `processing_stopped` entfallen mit Gathering und Tick
- [x] **Skill-Stand** (nicht in der Vorgabe) — `src/domain/skill_progress.gd` (Level, XP), `skill_set.gd` (ein benanntes Feld je Skill, `get_progress`, `with_progress`), Test `test_skill_set.gd` (4, neu). Ersetzt `Record<SkillType, { level, xp }>`; wird vom Herstell-Zustand und in 4b von `SaveData` gebraucht
- [x] **Raster-Helfer** (nicht in der Vorgabe) — `InventoryGrid.add_item_with_full_failure`: übersetzt `GRID_NO_SPACE` in den Code des Aufrufers und loggt `GRID_UNKNOWN_ITEM` mit Kontext (Beschluss von Daniel zu den Fragen aus Phase 3), Test `test_inventory_grid_add_reporting.gd` (5, neu)
- [x] **Schmiede-Herstellen** — `smithingCraft.ts` (+ `smithingCraft.test.ts`, 13 Tests) → `src/domain/smithing_craft.gd` (`plan_smithing_craft`, `apply_smithing_craft`), `smithing_craft_plan.gd`, `crafting_state.gd` (Ersatz für `Pick<ProgressionState, ...>`), `craft_result.gd`, Test `test_smithing_craft.gd` (13 portierte + 5 Zusätze) — *portieren* (Codes `SMITHING_UNKNOWN_RECIPE`, `SMITHING_LEVEL_TOO_LOW`, `SMITHING_MISSING_MATERIALS`, `SMITHING_STORAGE_FULL` 1:1; Ereignis `processed` wird `CRAFTED`)
- Schmiede-Rezepte — Config und 9 Tests liegen seit Phase 2 (siehe dort); `plan_smithing_craft` liest sie über `GameContent`
- [x] **Schmelz-Herstellen** — neu, Vorbild `smithingCraft.ts` → `src/domain/smelting_craft.gd` (`plan_smelting_craft`, `apply_smelting_craft`), `smelting_craft_plan.gd`, Tests `test_smelting_craft.gd` (13, Plan) und `test_smelting_craft_apply.gd` (9, Apply), Fixture `smelting_fixture.gd` — *neu*; Eingabe, Ausgabe, Level-Anforderung und XP aus `recipes.config.ts` 1:1, sofortiges Herstellen ohne Produktionszeit (Beschluss 20). Level und Material nutzen `RECIPE_LEVEL_TOO_LOW` und `RECIPE_MISSING_MATERIALS`; neu sind nur `SMELTING_UNKNOWN_RECIPE`, `SMELTING_UNKNOWN_OUTPUT_ITEM` (Beschluss 25, in 4b von `SMELTING_UNKNOWN_RECIPE` getrennt) und `SMELTING_INVENTORY_FULL` (Entscheidung in `NOTES.md`)
- [x] **Boss-Items** (nicht eigene Zeile in der Vorgabe) — zehn `src/config/items/warlock_*.tres` (Name, Art, Form, Stats 1:1 aus `warlock.loot.ts`), zehn Upgrade-Einträge in `item_upgrade_config.tres` (je drei Schritte +5 %, Kosten in Eisenbarren, aus `itemUpgrades.config.ts`) in einem Commit; Tests `test_boss_item_defs.gd` (4, neu), der wartende Test zu Hals- und Ringitems ist echt, neuer Test „jedes Ausrüstungs-Item hat Stats und einen Upgrade-Eintrag" auf allen 15 Items. `GameContent.validate()` ist grün (21 Items)
- [x] **Boss-Beute** — `bossLoot.ts` (+ `bossLoot.test.ts`, 19 Tests), `bossLoot.types.ts`, `boss-loot/warlock.loot.ts` → Config `src/config/boss_loot_table.gd`, `boss_loot_drop.gd` (nur `item_id` und `drop_chance`; Item und Stats stehen am Item), `src/config/boss_loot/warlock_loot.tres`, `GameContent.boss_loot_tables` mit Verweisprüfung, `src/domain/boss_loot.gd` (`roll_boss_loot_offer` mit `RandomNumberGenerator`, `pick_weighted_index`); Tests `test_boss_loot.gd` (8 portierte + 5 Zusätze), `test_boss_loot_table.gd` (6 portierte + 10 Zusätze), `test_game_content_boss_loot_references.gd` (3 portierte + 7 Zusätze) — *portieren* (17 von 19; `legacyIds` und `LEGACY_BOSS_LOOT_ITEM_IDS` *nicht portiert*, damit auch die 2 Legacy-Tests nicht)
- [x] **Boss-Beute abholen** — `bossLootClaim.ts` (+ `bossLootClaim.test.ts`, 5 Tests) → `src/domain/boss_loot_claim.gd` (`plan_boss_loot_claim`, ab 4b auch `apply_boss_loot_claim`), `boss_loot_claim_plan.gd`, ab 4b `boss_loot_claim_state.gd`, Test `test_boss_loot_claim.gd` (5 portierte + 4 Zusätze, ab 4b + 6 zum Zähler) — *portieren* (Codes `BOSS_LOOT_UNKNOWN_BOSS`, `BOSS_LOOT_ITEM_NOT_DROPPABLE`, `BOSS_LOOT_NO_STORAGE_SPACE` 1:1, auch die Meldungen)
- [x] **Dungeon-Beute buchen** — `dungeonLoot.ts` (+ `dungeonLoot.test.ts`, 8 Tests, 7 bleiben) → `src/domain/dungeon_loot.gd` (`apply_dungeon_loot`, `has_dungeon_loot`), Test `test_dungeon_loot.gd` (7 portierte + 3 Zusätze) — *portieren*; ohne `accountResourceTotals`: der Test „counts the collected resources in the all-time totals" entfällt, im Test „skips an unknown item id" fällt die Prüfung der Summen weg

### 4b – Spielstand (alle Tests neu, 146)

Gebaut in 7 Commits plus dem Doku-Commit: die drei Beschlüsse aus dem Bericht zu 4a (je ein Commit, Beschlüsse 25–27), dann `SaveData`, Leser, Inhaltsprüfung samt Reparatur und das Repository. Tests insgesamt: 450 vor 4b, 596 danach. Alle Mutationsproben wurden erkannt; nicht testbar ist nur ein Schreibfehler mitten im Schreiben (voller Datenträger, `LocalFileSaveRepository._write_text`).

- [x] **Beschluss 25: `SMELTING_UNKNOWN_OUTPUT_ITEM`** — eigener Code für ein Rezept mit unbekanntem Ergebnis-Item, statt `SMELTING_UNKNOWN_RECIPE`; `push_error` nennt Rezept und Item (`smelting_craft.gd`, `error_codes.gd`, Tests)
- [x] **Beschluss 26: Kategorie-Limit** — `GameContent.validate()` erlaubt je Inventar-Kategorie höchstens `INVENTORY_SLOT_CAP` verschiedene Stackable-Items; damit kann Beute nie verfallen. `apply_dungeon_loot` bleibt wie in der Referenz. Test `test_game_content_inventory_slots.gd` (5)
- [x] **Beschluss 27: `boss-loot-<n>`** — `BossLootClaimState` (Lager + `boss_loot_claim_count`), `plan_boss_loot_claim` bildet die ID, neu `apply_boss_loot_claim` erhöht den Zähler; `SmithingCraft.INSTANCE_ID_PREFIX` und `BossLootClaim.INSTANCE_ID_PREFIX` als Konstanten. Tests `test_boss_loot_claim.gd` (+ 6)
- [x] **Spielstand** — `types/characterSave.ts` → `src/domain/save_data.gd` (`SaveData`, `SCHEMA_VERSION` = 1; Felder: `skills: SkillSet` für `SMELTING` und `SMITHING` mit Level und XP, `inventory`, `active_grid`, `storage_grid`, `account_stats`, `item_upgrades`, `boss_records`, `boss_loot_claim_count`; `create`, `create_new` mit den Starter-Items, `to_dict`, `from_dict`, `get_all_grid_entries`), `boss_record.gd` (je `boss_id` eine typisierte Klasse mit `attempts` und `wins`, beide `int`; Beschluss 9, Abweichung vom TS-Schema v5), `loaded_save.gd` (Erfolg von `from_dict` und `load_game`, mit `is_new_character`) — *portieren*; `migrateCharacterSaveData` und die V1–V4-Typen *nicht portiert*. `from_dict` ist drei Schritte: **lesen** (`save_dict_reader.gd`: Schema-Version zuerst, Form, ganze Zahlen, Wertebereiche ohne Inhalt), **prüfen** (`save_content_check.gd`: Level-Obergrenze, Inventar, Raster, Instanz-IDs gegen die Zähler, Upgrades) und **Raster reparieren** (`InventoryGrid.repair_grid_layouts`, 1:1 wie die Referenz, Beschluss 28). Stabile Codes: die der Referenz, wo die Bedeutung gleich ist (`UNKNOWN_SAVE_SCHEMA_VERSION`, `SAVE_UNKNOWN_ITEM`, `SAVE_NEGATIVE_QUANTITY`, `SAVE_INVENTORY_CONTAINS_EQUIPMENT`, `SAVE_INVENTORY_CAP_EXCEEDED`, `SAVE_INVALID_SKILL`, `SAVE_INVALID_ACCOUNT_STATS`, `SAVE_INVALID_ITEM_UPGRADES`, `SAVE_ITEM_UPGRADES_UNKNOWN_INSTANCE`, `SAVE_ITEM_UPGRADE_LEVEL_TOO_HIGH`, aus dem Raster `GRID_UNKNOWN_ITEM` und `GRID_DUPLICATE_INSTANCE`); neu `SAVE_INVALID_STRUCTURE`, `SAVE_GRID_CONTAINS_NON_EQUIPMENT`, `SAVE_INSTANCE_ID_NOT_ISSUED`, `SAVE_INVALID_BOSS_RECORDS`, `SAVE_INVALID_BOSS_LOOT_CLAIM_COUNT`. Tests (je Ablehnungsfall einer): `test_boss_record.gd` (3), `test_save_data.gd` (10), `test_save_dict_reader.gd` (16), `test_save_dict_reader_grids.gd` (17), `test_save_dict_reader_values.gd` (18), `test_save_data_content.gd` (17), `test_save_data_grids.gd` (20), `test_save_data_roundtrip.gd` (8), Hilfen `save_fixture.gd` und `save_reader_test_case.gd` — *neu*
- [x] **Persistenz-Adapter** — neu → `src/adapters/save_repository.gd` (abstrakte Basis: `save_game`, `load_game`, beide ohne Exception), `src/adapters/local_file_save_repository.gd` (JSON in `user://savegame.json`, Pfad als Parameter, `.tmp` dann umbenennen; fehlende Datei = neuer Charakter, beschädigte Datei `SAVE_FILE_CORRUPT`, nicht lesbar `SAVE_READ_FAILED`, Schreibfehler `SAVE_WRITE_FAILED`), Tests `tests/adapters/test_local_file_save_repository.gd` (10) und `…_damaged.gd` (12) mit Hilfe `save_file_test_case.gd` (Temp-Verzeichnis, wird aufgeräumt, nie `user://`) — *ersetzen* (statt Supabase-`character_saves`)

### Befunde

- **Ergebnis Phase 4a:** Fertig sind alle Zeilen oben. Bewusst anders als die Referenz (Einträge in `NOTES.md`): Schmelzen lehnt im Plan ab, wenn das Ergebnis nicht ins Inventar passt (SMELTING_*-Codes); `GRID_NO_SPACE` wird je Aufrufer übersetzt und `GRID_UNKNOWN_ITEM` mit Kontext geloggt; Boss-Beute ist Config mit `item_id` statt eingebetteter Items; Würfe mit `RandomNumberGenerator`; Account-Stats, Ereignisse und Skill-Stand sind typisierte Klassen. Offene Fragen stehen im Bericht und unten unter „Für Phase 4b" und „Für Phase 5".
- **Zustandsklasse statt `ProgressionState` (erledigt):** `SmithingCraftState` ist in der Referenz ein `Pick<ProgressionState, "skills" | "inventory" | "storageGrid" | "accountStats">`. `ProgressionState` gehörte zum Tick und entfällt. Gebaut: `CraftingState` mit genau diesen Feldern (`skills: SkillSet`, `inventory`, `storage_grid`, `account_stats: AccountStats`), die `SmithingCraft` und `SmeltingCraft` lesen und (als neues Objekt) zurückgeben, dazu `CraftResult` (Zustand + `Array[GameEvent]`). In 4b wird `SaveData` daraus zusammengesetzt (plus Raster, Upgrades, Boss-Zähler).
- **Plan/Apply-Muster (erledigt):** `SmithingCraft` und `SmeltingCraft` folgen `ItemUpgrade`: `plan_*` gibt den Plan (`SmithingCraftPlan`, `SmeltingCraftPlan`) oder ein `Outcome.failure`, `apply_*` bekommt Zustand, Plan und `GameContent` und gibt ein `CraftResult` zurück. Muster in `PATTERNS.md`, Abschnitt 14.
- **Schmelz-Herstellen, Aufbau der neuen Tests (erledigt, 22 statt der vorgeschlagenen 11):** Vorbild waren die 13 Tests von `smithingCraft.test.ts` ohne die zwei Raster-Fälle. Plan (13): Rezept bekannt, unbekannte ID, Schmiede-ID unbekannt, Level zu niedrig, genau das Level, Material fehlt, Level vor Material, Inventar der Kategorie voll, Stapeln auf vorhandenes Item bei voller Kategorie, Slot einer aufgebrauchten Zutat zählt frei, Slot einer nur teilweise verbrauchten Zutat nicht, unbekanntes Ergebnis (Datenfehler), Planen verändert nichts. Apply (9): Ergebnis ins Mengen-Inventar, nicht ins Raster; Zutat abgezogen und Unbeteiligtes bleibt; Stapel wird erhöht und die verbrauchte Zutat bleibt bei 0; Menge des Rezepts; XP nur auf Schmelzen und Ereignis `CRAFTED`; Ereignis `LEVEL_UP`; alle drei echten Rezepte (Zutat, Ergebnis, XP von Hand aus `recipes.config.ts`); Lager und Account-Stats unberührt; Eingabe-Zustand unverändert. **Codes anders als vorgeschlagen:** Level und Material nutzen `RECIPE_LEVEL_TOO_LOW` und `RECIPE_MISSING_MATERIALS` aus `Eligibility`; neu sind `SMELTING_UNKNOWN_RECIPE`, `SMELTING_UNKNOWN_OUTPUT_ITEM` (ab 4b, Beschluss 25) und `SMELTING_INVENTORY_FULL`.
- **16-Slot-Regel beim Schmelzen (erledigt; seit Beschluss 26 mit gültigem Inhalt nie ausgelöst, bleibt als Sicherung):** `resolveProcessing` prüfte sie nicht, die Buchung (`adjustInventoryQuantity`) verwarf das Ergebnis eines neuen Items bei voller Kategorie, nachdem das Material schon abgezogen war. `plan_smelting_craft` lehnt das jetzt mit `SMELTING_INVENTORY_FULL` ab; geprüft wird nach dem Abziehen der Zutaten, ein ganz verbrauchter Zutaten-Slot zählt also als frei.
- `smithingCraft.ts` vergibt Instanz-IDs als `crafted-<equipmentCraftedCount>`. 1:1 übernommen (`SmithingCraft._next_crafted_instance_id`): der Zähler sinkt nie, die IDs bleiben eindeutig. Die Begründung „der Server erkennt neue Stücke an unbekannten IDs" entfällt als Motiv, die Regel bleibt. Das Schmelzen vergibt keine Instanz-IDs und lässt den Zähler unberührt.
- `GameContent` enthält seit 4a die Boss-Items als Ausrüstungs-Ressourcen mit Stats (ersetzt `BOSS_LOOT_ITEM_DEFS` und `BOSS_LOOT_EQUIPMENT_STATS_DEFS`) und die Beutetabellen (`boss_loot_tables`). Die Tests zu „jedes Ausrüstungs-Item hat Stats" und „jedes Ausrüstungs-Item hat einen Upgrade-Eintrag" laufen auf dem vollen Bestand von 15 Items.
- Der Kommentar „Bewusst ohne Laufzeit-Import von items.config.ts" in `bossLoot.ts`/`bossLootClaim.ts` ist ein TS-Zyklus-Workaround. Entfallen (siehe Phase 2).
- Der wartende Test „necklaces and rings occupy exactly one inventory cell" in `tests/config/test_item_defs.gd` ist echt: genau ein Halsband und ein Ring, je eine Zelle.
- `Math.random`-Parameter (`random: () => number`) kommen in `bossLoot.ts` und später im Dungeon (Drops, Meteor-Platzierung) vor. Regel 5: `RandomNumberGenerator` als Parameter. Umgesetzt für die Boss-Beute (`BossLoot.roll_boss_loot_offer`); gilt ab hier für alle Würfel-Funktionen. Die Dungeon-Drops (`rollEnemyDrops`) kommen erst mit Phase 8a, `dungeonLoot` bucht nur das Ergebnis eines Laufs.
- **Ergebnis Phase 4b:** Fertig sind alle Zeilen oben. Bewusst anders als die Referenz (Einträge in `NOTES.md`): `from_dict` prüft die Datei für sich allein statt einen Patch gegen den gespeicherten Stand (Beschluss 7, nur die „sinkt nie"-Codes entfallen), Items, die im Raster nichts zu suchen haben, werden abgelehnt statt repariert (Beschluss 28), die Instanz-ID der Boss-Beute kommt aus einem Zähler (Beschluss 27), verfallene Dungeon-Beute ist per `validate()` unmöglich (Beschluss 26), das Schmelzen hat einen eigenen Code für ein kaputtes Ergebnis-Item (Beschluss 25). Offene Fragen: Bericht zu 4b und „Für Phase 5".
- **Für Phase 5 (aus 4b):** Der `SaveService` hält ein `SaveRepository` (in der Produktion `LocalFileSaveRepository.new()` mit dem Standardpfad, im Smoke-Test eine Fälschung) und ruft beim Start `load_game(game_content)`: `LoadedSave.save_data` ist der Spielstand, `is_new_character` sagt, ob die Datei fehlte. Ein Fehlschlag (`SAVE_FILE_CORRUPT`, `SAVE_READ_FAILED` oder ein Code von `from_dict`) darf **nicht** in ein stilles Neuanfangen münden: Das nächste Speichern überschriebe die beschädigte Datei. Was dann geschieht, ist mit Beschluss 29 entschieden und in 5a umgesetzt (Datei wegsichern, „Neu anfangen" oder „Beenden"). Geloggt wird dort (`push_error("CODE: Kontext")`), die Domain und der Adapter loggen nicht. Im Debug-Build zuerst `GameContent.validate()`.
- **Spielstand als Grundlage für Phase 5 (erledigt in 4b):** `SaveData` enthält `skills: SkillSet`, `inventory`, `active_grid`, `storage_grid`, `account_stats: AccountStats`, `item_upgrades`, `boss_records: Dictionary[String, BossRecord]` und `boss_loot_claim_count`. `CraftingState` und `BossLootClaimState` sind Ausschnitte davon; `GameState` (Phase 5) baut sie aus `SaveData` und setzt das Ergebnis von `apply_*` zurück.
- **Für Phase 5:** `GameState` baut seinen `CraftingState` aus dem Spielstand und übernimmt `CraftResult.state`; Ereignisse kommen aus `CraftResult.events` (auf `MAX_KEPT_EVENTS = 20` kappen). Die Instanz-ID einer Boss-Beute bildet `plan_boss_loot_claim` selbst: `boss-loot-<boss_loot_claim_count>` (Beschluss 27, in der Referenz `boss-loot-<uuid>` aus der Edge Function); `GameState` baut einen `BossLootClaimState` (Lager + Zähler) aus dem Spielstand und übernimmt das Ergebnis von `apply_boss_loot_claim`. Der Boss-Kampf würfelt das Angebot einmal mit einem `RandomNumberGenerator` aus `BossLoot.roll_boss_loot_offer` und behält es, bis `claim_boss_loot` gewählt hat. Dungeon-Beute kann nicht mehr verfallen: `GameContent.validate()` erlaubt je Kategorie höchstens `INVENTORY_SLOT_CAP` verschiedene Stackable-Items (Beschluss 26), `apply_dungeon_loot` bleibt wie in der Referenz und gibt nichts zurück.
- **Server-Plausibilitätsprüfung entfällt (Beschluss 7):** `findAccountStatsPatchViolation` (Codes `SAVE_INVALID_ACCOUNT_STATS`, `SAVE_EQUIPMENT_COUNT_DECREASED`, `SAVE_DAMAGE_TOTAL_DECREASED`, `SAVE_DUNGEON_KILLS_DECREASED`) existierte nur, damit `save-character` einen manipulierten Client abweist. Lokal gibt es keinen Client, dem zu misstrauen wäre. Die Struktur prüft stattdessen `SaveData.from_dict` beim Laden (4b). Übernommen ist davon nur `SAVE_INVALID_ACCOUNT_STATS` (Zähler ≥ 0); die drei „sinkt nie"-Codes entfallen, weil es lokal keinen früheren Stand zum Vergleichen gibt.
- **`storageGridSync`, `revision` und `expectedRevision` sind reine Server-Mechanik und entfallen (Beschluss 8).** `mergeCraftedItemsIntoStorage` verhindert, dass ein veralteter Client dem Server Ausrüstung unterschiebt, `reconcileStorageGrid` gleicht danach ab, `revision`/`SAVE_REVISION_CONFLICT` fangen zwei gleichzeitige Tabs ab. Mit einer lokalen Datei und einem einzigen Prozess entfällt das Problem, die 10 Tests von `storageGridSync.test.ts` werden nicht portiert. Der Teil von `placeNewItems`, der neue Items an die gewünschte Stelle legt, braucht keinen Ersatz: `smithingCraft` und `bossLootClaim` nutzen `addItemToGrid`.
- **Lücke im Spielstand-Schema v5, entschieden (Beschluss 9):** `boss_attempts` und `boss_wins` stehen im Referenzprojekt **nicht** im Spielstand, sondern in der Server-Tabelle `boss_encounter_results` (`core/api/bossResults.ts`, Insert-only). `SaveData` bekommt deshalb `boss_records`: je `boss_id` eine typisierte Klasse mit `attempts` und `wins` (`int`). Profil und Account-Stats summieren daraus. Abweichung vom TS-Schema v5, in `NOTES.md`.
- **Raster-Reparatur beim Laden:** `migrateCharacterSaveData` ruft bei jedem Laden `repairGridLayouts` (`withRepairedGrids`) auf, damit Raster zu geänderten Item-Formen passen. Das ist kein Migrationscode und gehört zu `SaveData.from_dict`.
- Nicht im Spielstand (gegenüber dem TS-Schema v5): `talents`, `activeAction`, `yieldProgress`, `accountResourceTotals`, `currentHp` (Beschluss 10), `baseStats`, `revision`. Skills gibt es nur für Schmelzen und Schmieden.

---

## Phase 5 – Erste spielbare Scheibe

> **Vorgabe (Umplanung):** Phase 5 Erste spielbare Scheibe: `GameState` (Zustand + Signale, KEINE `_process`-Schleife, KEIN Tick, KEIN Autosave-Timer), `SaveService` (speichert nach jeder Spieleraktion, bei Lauf- oder Kampfende, bei `NOTIFICATION_WM_CLOSE_REQUEST` und bei Fokusverlust), Feature-Flags (smelting, smithing, boss, dungeon, character, profile), Hauptszene + Navigation, Theme, UI-Bausteine, Loot-/Inventar-Panel, Schmelz-Panel (Rezeptliste, Detail, Herstellen-Knopf), Debug-Item-Geber (nur Debug-Build, damit Schmelze und Schmiede vor dem Dungeon testbar sind), Assets (die 4 Item-PNGs), Smoke-Test: Erz geben -> schmelzen -> Barren und XP.

Phase 5 ist in zwei Teile geteilt, mit Stopp und Bericht dazwischen:

- **5a – Zustand und Speichern, ohne Oberfläche:** alles, was sich ohne Szene testen lässt (Autoloads, Config, Domain). Keine Szenen, keine UI, keine Hauptszene in `project.godot`; die Autoloads kommen in `project.godot`, das Projekt startet danach headless. Tests zuerst, rot sehen, auch bei reinen Wert- und Serialisierungsteilen.
- **5b – Oberfläche, alles mit Szenen:** Theme, UI-Bausteine, Hauptszene und Navigation, Panels, Debug-Item-Geber, Assets und der Smoke-Test.

### 5a – Zustand und Speichern (ohne Oberfläche)

- [x] **Wiederherstellen aus der .tmp-Datei** (Beschluss 30, eigener Commit vor allem anderen) — `LocalFileSaveRepository.load_game`: Fehlt die Hauptdatei und liegt eine `.tmp` daneben, die die volle Prüfung von `SaveData.from_dict` besteht, wird sie geladen; existiert die Hauptdatei, wird die `.tmp` ignoriert (auch bei beschädigter Hauptdatei); ist die `.tmp` bei fehlender Hauptdatei ungültig, ist es ein neuer Charakter. Das Laden schreibt nie. Test `test_local_file_save_repository_recovery.gd` (9) — *neu*
- [x] **Beschädigte Datei wegsichern** (Beschluss 29) — `SaveRepository.set_aside_corrupt_save(unix_time)` (Regel 3: das Umbenennen gehört in den Adapter) benennt die beschädigte Hauptdatei in `savegame.corrupt-<Zeit>.json` um, nie löschen und nie eine frühere Sicherung überschreiben; die Zeit ist ein Parameter (Unix-Zeit in Sekunden, UTC; Name `savegame.corrupt-2001-09-09T01-46-40.json`, bei vorhandenem Namen `-2`, `-3`, …). Tests im Temp-Verzeichnis `test_local_file_save_repository_set_aside.gd` (9), die Fälschung für alle späteren Tests ist `tests/adapters/fake_save_repository.gd` — *neu*
- [x] **Feature-Flags** — `features.config.ts` → `src/config/feature_flags.gd` + `feature_flags.tres`, Config-Test `test_feature_flags.gd` (9) — *portieren*; sechs Flags: `smelting`, `smithing`, `boss`, `dungeon`, `character`, `profile` (Enum `FeatureFlags.Feature`, Regel 4), in `GameContent.feature_flags` gebündelt (Pflichtfeld, von `GameContent.validate()` geprüft)
- [x] **Endwerte** — neu → `src/domain/character_stats.gd` (`compute_final_stats(active_grid, item_upgrades, game_content)`): liest die Ausrüstung aus dem **aktiven** Raster und die Upgrade-Stufen je Instanz (Regel 9), Eingabe für `GameState.get_final_stats()`. Test `test_character_stats.gd` (10) und im GameState `test_game_state_items.gd`: Ausrüstung im aktiven Raster ändert die Endwerte, im Lager nicht — *neu*
- [x] **SaveService (Autoload)** — neu → `src/autoloads/save_service.gd` (ohne `class_name`, Tests `test_save_service.gd` (14) und `test_save_service_load_failure.gd` (10) mit der Basisklasse `save_service_test_case.gd`), dünner Wrapper über ein `SaveRepository`, das per `setup(repository)` hereinkommt (Tests nehmen eine Fälschung, `tests/adapters/fake_save_repository.gd`). Speichert nach jeder Spieleraktion, bei Lauf- oder Kampfende (`collect_dungeon_loot`, `record_combat_totals`), bei `NOTIFICATION_WM_CLOSE_REQUEST` und bei Fokusverlust (`NOTIFICATION_APPLICATION_FOCUS_OUT`); kein Autosave-Timer (Beschluss 22). Anforderungen während eines laufenden Speicherns werden zusammengefasst (es wird danach einmal der neueste Stand geschrieben). Nach einem Ladefehler speichert er nicht, bis der Spieler entschieden hat (Beschluss 29); „Neu anfangen" sichert die beschädigte Datei vorher. Ein gescheitertes Speichern meldet er mit dem Signal `save_failed(code, message)` — *ersetzen*
- [x] **GameState (Autoload)** — `core/state/gameStore.ts` → `src/autoloads/game_state.gd` (ohne `class_name`; 80 Tests in `test_game_state_loading.gd` (20), `_crafting.gd` (18), `_runs.gd` (15), `_items.gd` (12), `_grids.gd` (11) und `_events.gd` (4), Basisklasse `game_state_test_case.gd`; dazu `SaveData.with_*` mit `test_save_data_with.gd` (9)): hält die `SaveData`, Zustände `NOT_LOADED`, `LOADED`, `LOAD_FAILED` (wartet auf die Entscheidung des Spielers), typisierte Signale (`load_state_changed`, `stats_changed`, `skill_changed`, `inventory_changed`, `grid_changed`, `item_upgrades_changed`, `account_stats_changed`, `events_added`), `get_final_stats()`, die Ereignisliste (`MAX_KEPT_EVENTS` = 20) und die Aktionen `craft_smelting_recipe`, `craft_smithing_recipe`, `upgrade_item`, `move_grid_item`, `claim_boss_loot`, `record_combat_totals`, `collect_dungeon_loot`, `reset_progress`, `start_new_character_after_load_failure`. Jede Aktion führt `plan_*`/`apply_*` aus, setzt den Zustand, emittiert die Signale und ruft den `SaveService`; Fehlschläge sind `Outcome`s mit Code. Loggt ein gescheitertes Speichern mit `push_error` (Code und Kontext, keine Spielstandinhalte), das Spiel bleibt spielbar. **Keine `_process`-Schleife, kein Tick, kein Autosave-Timer.** Entfallen: `start_action`, `stop_action`, `spend_talent_point` — *ersetzen* (Persistenz lokal statt Supabase)
- [x] **Autoloads und Start** — `project.godot`: `SaveService`, dann `GameState` unter `[autoload]`, keine Hauptszene; `GameContent.validate()` läuft beim Start im Debug-Build und gibt jedes Problem laut aus (`main.tsx` in der Referenz). Das Laden des Spielstands startet nicht von selbst (sonst würden Testläufe den echten Spielstand berühren), sondern mit `GameState.start()` aus der Hauptszene in 5b. Test `test_autoload_registration.gd` (3), Integrationstest mit der echten Datei im Temp-Verzeichnis `test_game_state_with_real_file.gd` (4) — *neu*

### 5b – Oberfläche (alles mit Szenen)

- [ ] **Hauptszene + Navigation** — `App.tsx`, `app/featureRegistry.ts` → `src/features/main/main.tscn` + `main.gd` (Seitenleiste, Eintrag je aktivem Feature) — *ersetzen*; der „läuft im Hintergrund"-Punkt entfällt, es läuft nichts im Hintergrund
- [ ] **Ladefehler-Dialog** (Beschluss 29) — neu → `src/features/main/load_failure_dialog.tscn`: Meldet, dass der Spielstand nicht geladen werden konnte (`GameState.load_failure`: Code und Meldung), und bietet zwei Wege: „Neu anfangen" (`GameState.start_new_character_after_load_failure()`, die beschädigte Datei wird vorher als `savegame.corrupt-<Zeit>.json` gesichert) und „Beenden" (`get_tree().quit()`, nichts wird angefasst, auch nicht beim Schließen). Solange der Dialog offen ist, läuft kein Spiel — *neu*
- [ ] **Theme** — `index.css` (25 KB) → `src/ui/theme.tres`, Container statt fester Pixelpositionen — *ersetzen*
- [ ] **UI-Bausteine** — `shared/ui/Panel.tsx`, `ProgressBar.tsx`, `SkillBadge.tsx` → `src/ui/panel.tscn`, `progress_bar.tscn`, `skill_badge.tscn` — *ersetzen*; `ActionRow.tsx` *nicht portieren* (nur von Holzfäller, Bergbau und Sägewerk benutzt)
- [ ] **Rezept-Bausteine** — `shared/ui/RecipeLayout.tsx`, `RecipeList.tsx`, `RecipeDetailHeader.tsx`, `RecipeMaterials.tsx`, `RecipeIcon.tsx`, `recipeUi.config.ts`, `equipmentSlotLabels.ts` → `src/ui/recipe_*.tscn`, `src/config/recipe_ui_config.gd` + `.tres` — *ersetzen* (aus Phase 6 vorgezogen: das Schmelz-Panel braucht sie, das Schmiede-Panel in Phase 6 nutzt sie dann mit)
- [ ] **Item-Icon** — `shared/ui/ItemIcon.tsx`, `itemImages.config.ts` → `src/ui/item_icon.tscn`, Icon-Farben als Config-Resource (`src/config/item_icon_config.gd` + `.tres`) — *ersetzen*
- [ ] **Schmelz-Panel** — `features/processing-smelting/SmeltingPanel.tsx`, `ui/SmeltingRecipeDetail.tsx` → `src/features/smelting/smelting_panel.tscn` + Skript: Rezeptliste, Detail (Material, Ergebnis, Level, XP), Herstellen-Knopf — *ersetzen*; keine Dauer-Anzeige und kein Fortschrittsbalken, das Herstellen ist sofort
- [ ] **Loot-/Inventar-Panel** — `app/LootPanel.tsx` → `src/features/loot/loot_panel.tscn` (16 Slots, „n / 16 belegt") — *ersetzen*
- [ ] **Debug-Item-Geber** — neu → `src/features/debug/debug_item_giver.tscn` (nur wenn `OS.is_debug_build()`): gibt Erze und Barren, damit Schmelze und Schmiede vor dem Dungeon testbar sind (Beschluss 23) — *neu*
- [ ] **Assets** — `public/assets/items/` (4 PNGs: `copper_ore`, `iron_ore`, `copper_ingot`, `iron_ingot`) → `assets/items/` — *kopieren, sonst nichts*
- [ ] **Asset-Lizenzen** — beim Kopieren pro Ordner eine Zeile in `docs/asset-lizenzen.md` ergänzen (Phase, Quelle, Lizenz, Status „ungeklärt"): hier `assets/items/` — *neu*
- [ ] **Smoke-Test** — neu → `tests/features/test_main_smoke.gd`: Hauptszene instanziieren, Kupfererz geben, `smelt_ingot_copper` herstellen; erwartet (aus `recipes.config.ts` nachgerechnet): 10 Kupfererz weg, 1 Kupferbarren im Inventar, +10 Schmelz-XP, Spielstand gespeichert (Fake-`SaveRepository`). Kein Tick, kein Warten — *neu*

### Befunde

- **Ergebnis Phase 5a:** Fertig sind alle Zeilen von 5a, 159 neue Tests (insgesamt 755, vorher 596), `check.ps1` grün. Bewusst anders als die Referenz (Einträge in `NOTES.md`): beschädigte Datei wird weggesichert statt überschrieben und der Service speichert bis zur Entscheidung nicht (Beschluss 29), `.tmp`-Wiederherstellung (Beschluss 30), der `SaveService` fasst Anforderungen zusammen und meldet nur den letzten Fehlschlag, der `GameState` meldet Signale nach dem Vergleich der Teile (`stats_changed` nur bei anderem aktiven Raster oder anderer Stufe darin) und lädt den Spielstand erst mit `start()`. Mutationsproben an `GameState` (22) und `SaveService` (5): zwei Lücken gefunden und mit Tests geschlossen (Reihenfolge der Ereignisse über mehrere Aktionen, Ladefehler nach einem schon geladenen Spiel); überlebt hat nur ein äquivalenter Mutant (`_current_save_data` nach einem Ladefehler, der Service ist ohnehin blockiert). Godot hat `project.godot` beim Import nicht umgeschrieben (der Diff besteht nur aus den zwei `[autoload]`-Zeilen). Offene Fragen: Bericht zu 5a und „Für 5b".
- **Für 5b (aus 5a):** Die Hauptszene ruft in `_ready()` `GameState.start()` (nimmt das vorhandene Repository des `SaveService`, sonst `LocalFileSaveRepository` mit dem Standardpfad) und prüft danach `GameState.load_state`: `LOADED` füllt die Panels, `LOAD_FAILED` zeigt den Ladefehler-Dialog (`GameState.load_failure.code` und `.message`). Panels, die erst nach `start()` entstehen, sehen die Signale des Ladens nicht: In `_ready()` den Stand direkt aus `GameState.save_data` lesen und danach auf die Signale hören. Aktionen geben ein `Outcome` zurück; die UI übersetzt `outcome.code` in Text (`RECIPE_*`, `SMELTING_*`, `SMITHING_*`, `GAME_STATE_NOT_LOADED`). Ereignisse: `GameState.events` (neueste zuerst), `events_added(new_events)` und `events_cleared`. Der Debug-Item-Geber bucht über `GameState.collect_dungeon_loot`. „Beenden" im Ladefehler-Dialog ist `get_tree().quit()`: Der `SaveService` ist bis dahin blockiert und schreibt nichts. Der Smoke-Test muss `SaveService.setup(FakeSaveRepository.new())` und `GameState.setup(content, SaveService)` aufrufen, bevor er die Hauptszene instanziiert (der Autoload ist ein Singleton und behält den Zustand zwischen Tests; ohne das Repository läge `start()` auf dem echten Spielstand). `godot --headless --path .` meldet ohne Hauptszene „Can't run project: no main scene defined" und beendet sich nicht von selbst (auch ohne Autoloads); als Startprobe taugt der GUT-Lauf, der die Autoloads lädt.
- Zu ersetzen oder ersatzlos wegfallend aus `gameStore.ts`: `revision`, `SAVE_REVISION_CONFLICT`, `reloadFromServer`, `gridMoveInFlight`/`inFlightPersist` (gab es nur wegen der Server-Aufrufe), `flushOnUnload` (`beforeunload`) → `NOTIFICATION_WM_CLOSE_REQUEST`, `visibilitychange` → Speichern bei `NOTIFICATION_APPLICATION_FOCUS_OUT`. Die Zeitbasis, das Delta-Cap im Akkumulator und der Autosave-Timer entfallen mit dem Tick.
- Im Referenzprojekt laufen `moveGridItem` und `claimBossLoot` über Edge Functions. **Lokal gibt es dafür noch keinen Code**: `GameState` muss sie selbst mit den Domain-Regeln ausführen (`plan_grid_move`, `plan_boss_loot_claim`). `spendTalentPoint` entfällt mit den Talenten.
- `events` im Store wird auf `MAX_KEPT_EVENTS = 20` gekappt. Übernehmen.
- `activeAction` und `withRetiredActiveAction` entfallen komplett (kein laufender Zustand mehr). `currentHp` wird weggelassen (Beschluss 10).
- Die Initialisierung des Referenzprojekts ruft alle `validate*` nur im Dev-Modus (`main.tsx`). In Godot: `GameContent.validate()` beim Start im Debug-Build, Fehler laut ausgeben.
- Debug-Item-Geber, Vorschlag: nicht an den Spielregeln vorbei schreiben, sondern über dieselbe Buchung wie Dungeon-Beute (`GameState.collect_dungeon_loot`), damit die 16-Slot-Regel gilt und der `SaveService` speichert.
- Assets: Nur die vier Item-PNGs werden in dieser Phase gebraucht. Für Mithril gibt es im Referenzprojekt keine Bilder, es sind Farb-Platzhalter (Holz und Bretter entfallen mit den Items). Lizenzlage aller Assets siehe Phase 10.

---

## Phase 6 – Restliche UI

> **Vorgabe (Umplanung):** Phase 6 Restliche UI: Schmiede, Charakter-Screen, Raster-UI (+ gridGeometry), Item-Tooltip, Upgrade-Panel, Profil ohne Auth.

Weiter gültig aus dem ursprünglichen Briefing: Raster-UI mit Drag & Drop per Godot-Bordmitteln und Rotation per Action `rotate_item`; Profil mit „Fortschritt zurücksetzen" und Account-Stats.

- [ ] **Schmiede** — `features/crafting-smithing/SmithingPanel.tsx`, `ui/RecipeDetail.tsx`, `config/smithingUi.config.ts` → `src/features/smithing/`, UI-Texte als Config-Resource, nutzt die Rezept-Bausteine aus Phase 5 — *ersetzen*
- [ ] **Charakter-Screen** — `features/character/ui/CharacterScreen.tsx`, `StatList.tsx`, `StatRow.tsx`, `ItemStatList.tsx` → `src/features/character/` — *ersetzen*
- [ ] **Raster-UI** — `features/inventory-grid/ui/GridBoard.tsx`, `InventoryGrids.tsx`, `config/inventoryGridUi.config.ts` → `src/features/inventory_grid/` (Drag & Drop mit `_get_drag_data`/`_can_drop_data`/`_drop_data`, Rotation per Action `rotate_item`, Vorschau grün/rot), UI-Werte als Config-Resource — *ersetzen*
- [ ] **Raster-Geometrie** — `features/inventory-grid/ui/gridGeometry.ts` (+ `gridGeometry.test.ts`, 10 Tests) → `src/domain/grid_geometry.gd` (`get_shape_bounds`, `pointer_to_grid_position`), Test — *portieren*; `placeTooltip` und `isPointerInside` *ersetzen* durch Godot-Tooltip und `Control`-Rechteck
- [ ] **Item-Tooltip** — `features/inventory-grid/ui/ItemTooltip.tsx` → `_make_custom_tooltip` an der Item-Zelle — *ersetzen*
- [ ] **Upgrade-Panel** — `features/inventory-grid/ui/UpgradePanel.tsx` → `src/features/inventory_grid/upgrade_panel.tscn` (Rechtsklick wählt, Kosten und Stärke der nächsten Stufe) — *ersetzen*
- [ ] **Profil ohne Auth** — `features/profile/ui/ProfileScreen.tsx`, `ResetProgressButton.tsx` (zweistufige Bestätigung), `AccountStatsPanel.tsx` → `src/features/profile/` (Fortschritt zurücksetzen über `GameState.reset_progress`) — *ersetzen*; `PasswordResetFlow.tsx`, Abmelden und E-Mail-Anzeige *nicht portieren*

### Befunde

- Der Tap-zum-Drehen für Touch (`GRID_ROTATION_UI.clickMaxMovementPx`) ist ein Rest aus der Web-Zeit. Das Audit (`docs/reference/steam-readiness-audit.md`, Abschnitt 4.2) fand keinen Mobile-Code, nur diese Eingabe-Konvention. Für Desktop entbehrlich, Entscheidung in dieser Phase.
- `rotateKey: "r"` steht im Referenzprojekt als Config-Wert. In Godot Action `rotate_item` in der InputMap (Regel 3), kein Tastenwert in der Config.
- Die Rechtsklick-Auswahl und die UI-Farben (`GRID_TILE_UI`, `GRID_PREVIEW_UI`, `GRID_TOOLTIP_UI`) sind reine Darstellungswerte: ins Theme oder in eine Config-Resource (Regel 8).
- **`AccountStatsPanel`:** `total_character_level` ist im Referenzprojekt ein DB-Trigger (Summe aller Skill-Level), Boss-Zähler siehe Lücke in Phase 4b. Lokal: Gesamtlevel aus `SaveData` berechnen (Summe der Level von Schmelzen und Schmieden), Boss-Zähler aus `boss_records`.
- Der Header zeigt „Charakter-Level" (`character.level`), ebenfalls vom DB-Trigger. Dieselbe lokale Berechnung nutzen.

---

## Phase 7 – Boss-Arena

> **Vorgabe:** Phase 7 – Boss-Arena. Zuerst InputMap-Actions anlegen (WASD + Pfeile = move_*, Leertaste = blink, Linksklick = fire, H = debug_toggle nur im Debug-Build). Arena-Koordinaten der Configs 1:1 behalten; Spielerbewegung, Fireball, Blink, Warlock (Phasen, Hitbox), Boss-Loot-Auswahl, Anbindung an Account-Stats. Fireball/Blink lesen ihre Werte aus `get_final_stats()` (Regel 9). Sprite-Sheets: `SpriteFrames` aus Config-Werten aufbauen.

Quellen liegen unter `game/` (Arena, Angriffe, Bosse), `features/player/` und `features/combat-boss-minigame/`.

- [ ] **InputMap-Actions** — `project.godot` (neu): `move_up/down/left/right`, `blink`, `fire`, `debug_toggle` — *neu, als erster Schritt*
- [ ] **Arena-Config** — `game/arena/arena.config.ts` (1800×1013), `arenaGeometry.ts`, `player.config.ts` → `src/config/arena_config.gd`, `player_combat_config.gd` + `.tres`, `src/domain/combat/arena_geometry.gd` — *portieren*
- [ ] **Arena-Viewport** — `game/arena/arenaViewport.ts` (`computeArenaViewport`, `screenToWorld`) — *ersetzen* durch Godot-Stretch und `get_global_mouse_position()`
- [ ] **Zielen und Abklingzeit** — `game/attacks/shared/aim.utils.ts` (+ Test, 8), `cooldown.utils.ts` (+ Test, 3) → `src/domain/combat/aim.gd`, `cooldown.gd`, Tests — *portieren*
- [ ] **Blink** — `game/attacks/blink/blink.config.ts`, `blink.behavior.ts` (+ Test, 9) → `src/config/blink_config.gd` + `.tres`, `src/domain/combat/blink.gd`, Test — *portieren*; `keys` (Space) *ersetzen* durch Action `blink`
- [ ] **Feuerball (Logik)** — `game/attacks/fireball/fireball.config.ts`, `fireball.behavior.ts` (`rollFireballDamage`, + Test, 3) → `src/config/fireball_config.gd` + `.tres`, `src/domain/combat/fireball_damage.gd`, Test — *portieren*; Schaden, Krit und Abklingzeit aus `get_final_stats()` (Regel 9)
- [ ] **Feuerball (Darstellung)** — `wizardFireball.config.ts`, `wizardFireball.visuals.ts`, `fireball.visualConfig.ts` (nur `hitboxRadius`), `fireball.visuals.ts` → Config-Resource + Szene — *ersetzen*; `fireball.visuals.ts` (alte Sheet-Variante) *nicht portieren*
- [ ] **Boss-Phasen und Gefahrenzonen** — `game/bosses/shared/bossPhase.types.ts`, `bossPhase.utils.ts`, `bossMover.ts` → `src/domain/combat/boss_phase.gd`, `boss_mover.gd`, Tests — *portieren*
- [ ] **Warlock-Hitboxen** — `game/bosses/warlock/warlockHitbox.ts` (+ Test, 10) → `src/domain/combat/warlock_hitbox.gd` (`circle_intersects_obb`, `circle_intersects_ellipse`, `apply_growth_curve`), Test — *portieren* (Regel 10: reine Kreis-Mathematik)
- [ ] **Warlock-Config** — `warlock.gameplay.config.ts`, `warlock.config.ts` → `src/config/warlock_gameplay_config.gd` und `warlock_visual_config.gd` + `.tres`, mit eigener `@export_group` je Mechanik (`movement`, `enrage`, `phase1..3`) — *portieren*
- [ ] **Warlock-Verhalten** — `warlock.behavior.ts` (22 KB), `warlockSpriteSheet.ts`, `warlock.visuals.ts`, `starShape.visuals.ts` → Entscheidung (Phasen, Timer, Zielwahl, Schaden) in `src/domain/combat/`, Ausführung als Szene in `src/features/boss_arena/` — *portieren (Logik) + ersetzen (Darstellung)*
- [ ] **Spielfigur (Wizard)** — `features/player/wizard.config.ts`, `WizardSprite.ts`, `wizardTextures.ts`, `playerMovement.ts` (`normalizeMovementVector`, `resolveFacingDirection`) → `src/config/wizard_sprite_config.gd` + `.tres`, `SpriteFrames` aus Config-Werten, Szene — *portieren (Werte, Blickrichtung) + ersetzen (Sprite)*
- [ ] **Sprite-Sheet-Hilfen** — `shared/sprites/spriteSheet.utils.ts` (`loadPixelArtSheet`, `sliceSheetFrames`, `frameIndexAtTime`, `animationDurationMs`) → ein Helfer, der `SpriteFrames` aus Config-Werten (Datei, 1-basierte Bildnummern, fps, loop) baut, `tests/…` — *ersetzen*; wird auch von Phase 8 genutzt
- [ ] **Eingabe** — `features/player/playerInput.ts`, `playerConfig.ts` (`keys`) — *ersetzen* durch `Input.get_vector("move_left", …)`; `get_vector` hebt gegenläufige Tasten schon auf und normalisiert diagonal
- [ ] **Boss-Orchestrierung** — `features/combat-boss-minigame/game/BossGame.ts` (24 KB), `BossArenaScreen.tsx`, `aimCursor.visuals.ts`, `entityHealthBar.visuals.ts` → `src/features/boss_arena/boss_arena.tscn` + Skripte — *ersetzen*
- [ ] **Schadenszahl-Art** — `features/combat-boss-minigame/game/damageNumberKind.ts` (+ Test, 2) → `src/domain/combat/damage_number_kind.gd`, Test — *portieren*
- [ ] **Beute-Auswahl** — `BossLootChoice.tsx` (+ `BossLootChoice.test.ts`, 4 Tests), `useBossLootOffer.ts`, `BossMinigamePanel.tsx` → `src/features/boss_arena/boss_loot_choice.tscn`, Zustand `BossLootOffer` (`choosing`/`claiming`/`failed`/`claimed`) — *ersetzen*; die vier Tests prüfen HTML-Markup und werden zu Szenen- oder Zustands-Tests
- [ ] **Account-Stats-Anbindung** — `BossMinigamePanel.handleEncounterEnd` (`reportBossEncounterResult`, `recordCombatTotals`) → `GameState.record_combat_totals` (Schaden, Dungeon-Kills) und lokale Boss-Zähler in `boss_records` — *ersetzen*, siehe Lücke in Phase 4b
- [ ] **Assets** — `public/assets/bosses/` (5 PNGs), `public/assets/player/wizard/` (5 PNGs) → `assets/` — *kopieren*
- [ ] **Asset-Lizenzen** — beim Kopieren pro Ordner eine Zeile in `docs/asset-lizenzen.md` ergänzen (Phase, Quelle, Lizenz, Status „ungeklärt"): hier `assets/bosses/` und `assets/player/wizard/` — *neu*

### Befunde

- **Hinweistext veraltet:** `BossMinigamePanel` sagt „Linksklick oder Leertaste zum Werfen". Im Code feuert nur der Linksklick (gehalten = Dauerfeuer), die Leertaste ist Blink (`BLINK_CONFIG.keys`, `BossGame.ts`). Das Briefing (fire = Linksklick, blink = Leertaste) deckt sich mit dem Code. UI-Text in Godot korrigiert schreiben.
- Zusätzlich gibt es in `BossArenaScreen` einen Bildschirm-Knopf, der `throwFireball()` auslöst. Für Desktop-Steam entbehrlich, Entscheidung in dieser Phase.
- **`features/player/PlayerSprite.ts`, `spriteSheet.ts`, `PlayerDevScene.ts`, `PlayerDevScreen.tsx`, `PlayerRowGridPreview.tsx`** und `assets/sprites/player_sheet.png` gehören zur alten Sprite-Schiene und zur Dev-Testszene (`?devPlayer`). Der Boss-Kampf nutzt `WizardSprite`. *Nicht portieren.*
- Tasten stehen im Referenzprojekt als `event.code`-Listen in Configs (`PLAYER_CONFIG.keys`, `BLINK_CONFIG.keys`). In Godot ausschließlich InputMap (Regel 3). Das Debug-Hitbox-Umschalten (`H`) nur mit `OS.is_debug_build()` (Regel 10).
- Die Referenz hat drei getrennte Startwerte für das Hitbox-Debug (`WARLOCK_CONFIG.debug.showHitboxes`, `WIZARD_SPRITE_CONFIG.debug.showHitboxes`, `DUNGEON_CONFIG.debug.showHitboxes`), alle per Taste H umschaltbar. Ein gemeinsamer Schalter (Action `debug_toggle`) genügt.
- **Arena-Größe:** `ARENA_CONFIG` ist 1800×1013, das Projektfenster 1920×1080 mit Stretch `keep`. Die Arena-Koordinaten bleiben 1:1, sie füllen das Fenster aber nicht ganz. Entscheidung: zentrieren und den Rand dunkel füllen (entspricht dem Letterbox-Verhalten der Referenz) oder die Arena am Fenster ausrichten. Ergebnis in `NOTES.md`.
- `warlock.behavior.ts` und `BossGame.ts` vermischen Entscheidung, Zeit und Pixi-Objekte. Die Trennung (Regel 5) ist Teil der Aufgabe: Phasenwechsel (`getPhaseByHpPercent` plus „höchste erreichte Phase", einmalig), Timer, Zielwahl, Schaden in `domain/`, Spawnen und Bewegen in der Szene.
- Alle Zufallsquellen (`Math.random`, `randomBetween`) werden zu `RandomNumberGenerator`-Parametern.
- `reportBossEncounterResult` schreibt Sieg oder Niederlage in eine Server-Tabelle. Lokal siehe Phase 4b.
- **Anbindung nach der Umplanung:** Der Boss-Kampf ist ein Echtzeit-Lauf. Er deckelt `delta` auf `max_frame_delta_ms` aus der `GameConfig` (Beschluss 24) und meldet am Ende ein Ergebnis, das `GameState.record_combat_totals` bucht (der `SaveService` speichert dann). Die gewählte Beute läuft über `GameState.claim_boss_loot` (Phase 5). Im `GameState` gibt es keinen Tick.

---

## Phase 8 – Dungeon

> **Vorgabe:** Phase 8 – Dungeon. 8a Modell + Config (11 Testdateien in dungeon/model), 8b Engine/Controller (Gegner, Abilities Firewave/FlameCloak/MeteorShower/Ghostfire, EXP-Orbs, Item-Drops), 8c UI/HUD/Level-Up-Overlay/Tilemap. Pause beim Level-Up über `get_tree().paused`. Tilemap: erst klären, ob Tiled-Import-Addon oder Neuaufbau in Godot – vor dem Einbinden eines Addons mich fragen.

Quellen liegen unter `features/dungeon/`.

**Beschlüsse 14 und 15:** 8a hat 10 statt 11 Testdateien (`direction.ts` entfällt), die Testzahl sinkt um 15 auf 120. 8c ist ohne Tilemap, der Dungeon-Hintergrund ist eine einfarbige Fläche. Die Vorgabe oben ist wörtlich übernommen und nennt noch 11 Testdateien und die Tilemap-Frage.

### 8a – Modell und Config (120 Tests)

- [ ] **Fähigkeits-Typen** — `model/abilityTypes.ts`, `abilityUpgradeTypes.ts` → `src/config/dungeon/ability_def.gd`, `ability_upgrade_effect.gd` als Resource-Hierarchie je Effekt-Art (12 Varianten, Regel 4) — *portieren*
- [ ] **Effektive Fähigkeits-Werte** — `model/computeEffectiveAbilityStats.ts` (+ Test, 33) → `src/domain/dungeon/ability_stats.gd`, Test — *portieren*
- [ ] **Feuerwelle, Flammenmantel, Meteorschauer (Werte)** — `model/computeFirewaveStats.ts` (+ Test, 5), `computeFlameCloakStats.ts` (+ Test, 7), `computeMeteorShowerStats.ts` (+ Test, 11) → `src/domain/dungeon/…`, Tests — *portieren*
- [ ] **Meteor-Zustand und -Platzierung** — `model/meteorStrike.ts` (+ Test, 5), `meteorSpawnPosition.ts` (+ Test, 6) → `src/domain/dungeon/meteor_strike.gd`, `meteor_spawn_position.gd`, Tests — *portieren* (Rejection-Sampling mit `RandomNumberGenerator`)
- [ ] **Wellen** — `model/waveTypes.ts`, `currentWave.ts` (+ Test, 8) → `src/domain/dungeon/`, Test — *portieren*
- [ ] **Zielwahl** — `model/targeting.ts` (+ Test, 10) → `src/domain/dungeon/targeting.gd`, Test — *portieren*
- [ ] **Level-Up-Auswahl** — `model/selectLevelUpChoices.ts` (+ Test, 16) → `src/domain/dungeon/level_up_choices.gd`, Test — *portieren*
- [ ] **Gegner-Drops** — `model/rollEnemyDrops.ts` (+ Test, 8) → `src/domain/dungeon/enemy_drops.gd`, Test — *portieren*
- [ ] **Gegner-Typen** — `model/enemyTypes.ts` → `src/config/dungeon/enemy_def.gd` mit Unterklassen je Archetyp (`MeleeEnemyDef`, `RangedEnemyDef`, `MageEnemyDef`) statt optionaler Felder (Regel 4) — *portieren*
- [ ] **Dungeon-Config** — `config/dungeon.config.ts` (10 Wellen à 30 s, `defeatAllEnemies`, Welt 3000×1688, Leveling, Loot) → `src/config/dungeon/dungeon_config.gd` + `.tres`, dazu `backgroundColor` (0x3a3a3a) aus `dungeon-tilemap.config.ts` (Beschluss 15) — *portieren*
- [ ] **Fähigkeiten und Upgrades (Werte)** — `config/dungeon-abilities.config.ts` (+ Test, 2), `dungeon-ability-upgrades.config.ts`, `firewave.config.ts`, `flamecloak.config.ts`, `meteorshower.config.ts` → Resources + `.tres`, Config-Tests — *portieren*; Kopplung an `STAT_RANGES.attackDamage.default` beibehalten (Regel 9, der Test sichert das)
- [ ] **Gegner und Sprites (Werte)** — `config/dungeon-enemies.config.ts` (+ Test, 9, `validateEnemyDrops`), `skeleton-melee.config.ts`, `skeleton-archer.config.ts`, `ghostfire.config.ts`, `dungeon-sprites.config.ts` (nur `DUNGEON_ANIMATED_SPRITE_DEFS`; `DUNGEON_SPRITE_DEFS` entfällt, Beschluss 14) → Resources + `.tres` — *portieren*
- [ ] **Dev-Schalter** — `config/dungeon-dev.config.ts` (`disabledAbilityIds`, `startingXp`) → nur wirksam mit `OS.is_debug_build()` — *portieren*

### 8b – Engine und Controller

- [ ] **Welt und Ablauf** — `engine/DungeonWorld.ts` (42 KB) → `src/features/dungeon/dungeon_world.tscn` + Skripte (Spawnen nach Wellenplan, Endbedingung, Pause bei Level-Up) — *ersetzen*
- [ ] **Gegner** — `engine/EnemyController.ts` (65 KB), `animatedEnemySprite.visuals.ts`, `arrowProjectile.visuals.ts`, `ghostfireBeam.visuals.ts` → Gegner-Szenen je Archetyp, Entscheidungen (Abstand, Telegraph, Laser-Treffer-Intervall, Kollisionsauflösung) in `domain/` — *ersetzen (Darstellung) + portieren (Logik)*
- [ ] **Fähigkeiten** — `engine/AbilityController.ts`, `FirewaveController.ts`, `FlameCloakController.ts`, `MeteorShowerController.ts` → Szenen/Skripte unter `src/features/dungeon/abilities/` — *ersetzen*
- [ ] **EXP-Orbs und Item-Drops** — `engine/ExpOrbController.ts`, `ItemDropController.ts` → Szenen — *ersetzen*
- [ ] **Platzhalter und alte Sprites** — `engine/enemyPlaceholder.visuals.ts` (Strichmensch-Fallback), `enemySprite.visuals.ts` (8-Richtungs-Sprites), `model/direction.ts` (+ `direction.test.ts`, 15 Tests), `DUNGEON_SPRITE_DEFS` — *nicht portieren* (Beschluss 14, ungenutzt), siehe Befund
- [ ] **Assets** — `public/assets/enemies/` (3 Ordner, 11 PNGs), `exp_orb/` (2), `sprites/Arrow01(32x32).png` → `assets/` — *kopieren*
- [ ] **Asset-Lizenzen** — beim Kopieren pro Ordner eine Zeile in `docs/asset-lizenzen.md` ergänzen (Phase, Quelle, Lizenz, Status „ungeklärt"): hier `assets/enemies/skeleton_melee`, `assets/enemies/skeleton_archer`, `assets/enemies/ghostfire_mage`, `assets/exp_orb/` und `assets/sprites/Arrow01(32x32).png` — *neu*

### 8c – UI, HUD, Level-Up-Overlay (ohne Tilemap)

- [ ] **Dungeon-UI** — `ui/DungeonScreen.tsx`, `DungeonStartScreen.tsx`, `DungeonHud.tsx`, `DungeonResultScreen.tsx`, `LevelUpOverlay.tsx` → `src/features/dungeon/ui/` (Level-Up-Overlay mit `PROCESS_MODE_WHEN_PAUSED`) — *ersetzen*
- [ ] **Laufzeit-Zustand** — `store/dungeonRunSlice.ts` → Run-Zustand mit typisierten Signalen (`idle`/`running`/`levelUp`/`result`), kein Autoload — *ersetzen*
- [ ] **Dungeon-Hintergrund** — `engine/DungeonWorld.ts` (zeichnet die Hintergrundfläche mit `backgroundColor`) → einfarbige Fläche in der Dungeon-Szene (Welt 3000×1688), Farbe aus `DungeonConfig`, keine Tilemap — *ersetzen* (Beschluss 15)

### Befunde

- **Tilemap zurückgestellt (Beschluss 15):** Im Referenzprojekt steht `DUNGEON_TILEMAP_CONFIG.enabled` auf `false` (leere Map in `backgroundColor`), die Map (75×42 Kacheln à 16 px, Faktor 2, y-Sortierung der Deko) wird standardmäßig nicht gezeichnet. Nicht Teil von Phase 8, nicht portiert und nicht kopiert: `config/dungeon-tilemap.config.ts` (bis auf `backgroundColor`), `shared/tilemap/*` (`loadTiledMap`, `createTilemapView`, `bakeTileLayers`, `gid` + 3 Tests), `public/assets/tilemap/` (`dungeon_arena.tmj`, 3 Tilesets, 61 Objekt-PNGs), `tools/generate-arena-map.mjs`, `objects-catalog.json`. Neubewertung frühestens nach Phase 9; ein Tiled-Import-Addon wird nicht ohne Rückfrage eingebunden.
- **`direction.ts`, `enemySprite.visuals.ts` und `DUNGEON_SPRITE_DEFS` entfallen (Beschluss 14):** `DUNGEON_SPRITE_DEFS` hat nur den Eintrag `goblin` (8 Richtungs-PNGs unter `/assets/enemies/goblin/`), dieser Ordner existiert in `public/assets/enemies/` nicht mehr, und kein Gegner in `dungeon-enemies.config.ts` setzt `spriteId` (alle drei nutzen `animatedSpriteId`, gespiegelt statt 8 Richtungen). Das Briefing zählte `direction.test.ts` bei den „11 Testdateien in dungeon/model" mit. Es sind jetzt 10, die Testzahl von 8a sinkt um 15 (135 → 120).
- **Anbindung nach der Umplanung:** Der Dungeon ist ein Echtzeit-Lauf und die einzige Rohstoffquelle des Spiels. Er deckelt `delta` auf `max_frame_delta_ms` aus der `GameConfig` (Beschluss 24), meldet am Ende ein Ergebnis und bucht es über `GameState.collect_dungeon_loot` (Beute) und `GameState.record_combat_totals` (Schaden, Kills). Danach speichert der `SaveService`. Die Gegner-Drops stehen schon in `dungeon-enemies.config.ts` (heute nur `raw_ore_copper` und `ingot_copper`); Eisen- und Mithril-Erz droppt noch kein Gegner (Beschluss 21).
- `docs/reference/asset-lizenzen.md` listet noch die Goblin-Sprites (Pfad existiert nicht mehr). Die neue `docs/asset-lizenzen.md` führt nur, was tatsächlich in `assets/` liegt; Goblin und `player_sheet.png` kommen dort nicht vor.
- Gegner-IDs sind historisch benannt: Wellen und Config nutzen `goblin_ranged` und `cultist_mage`, die Sprites heißen `skeleton_archer` und `ghostfire`. Die Zuordnung steht in `animatedSpriteId`. IDs 1:1 übernehmen, damit Config und Tests deckungsgleich bleiben.
- `EnemyDef` hat archetypspezifische optionale Felder (`contactDamage?`, `arrowDamage?`, `laserDamage?` …). Genau das nennt Regel 4 als Anti-Muster: je Archetyp eine eigene Resource-Klasse mit Pflichtfeldern.
- `AbilityUpgradeEffect` ist eine Union aus 12 Varianten. Ebenfalls Regel 4: Basisklasse plus eine Unterklasse je Effekt, `apply` ohne `type`-String-Vergleich.
- `dungeon-dev.config.ts` steht im Referenzprojekt leer (nichts deaktiviert) und trägt den Hinweis „NICHT für den Release befüllt lassen". In Godot nur im Debug-Build wirksam machen.
- Engine-Dateien sind sehr groß (`EnemyController.ts` 65 KB, `DungeonWorld.ts` 42 KB). Empfehlung: 8b in mehrere Commits je Controller aufteilen (Regel 7), jeweils mit Check.
- Pause beim Level-Up ist `DungeonWorld.isPaused` mit `pauseOnLevelUp`. In Godot `get_tree().paused`, das Overlay `PROCESS_MODE_WHEN_PAUSED`. Die Referenz lässt UI-Effekte im Overlay weiterlaufen (`pauseEffectsOnLevelUp: false`), das geht in Godot mit demselben Prozessmodus.

---

## Phase 9 – Effekte und Politur

> **Vorgabe:** Phase 9 – Effekte und Politur. Das Effects-Framework nicht portieren; mit Godot-Bordmitteln nachbauen (Tween, Partikel, Camera2D-Shake, Shader/`modulate`). Werte aus effects.config als Resource übernehmen. Renderer-Wahl neu bewerten.

Quellen liegen unter `features/effects/`.

- [ ] **Effekt-Werte** — `config/effects.config.ts` (`EFFECTS_CONFIG`, `EFFECTS_QUALITY_PRESETS`) → `src/config/effects_config.gd` + `.tres` (eigene Export-Gruppe je Effekt), Config-Test — *portieren (Werte)*
- [ ] **Treffer-Blitz** — `effects/hitFlash.ts` (3 Tests) → `modulate`-Tween oder Shader — *ersetzen*
- [ ] **Rückstoß und Stauchung** — `effects/knockback.ts` (4), `squash.ts` (4) → Tween — *ersetzen*
- [ ] **Screen-Shake** — `effects/screenShake.ts` (4) → `Camera2D`-Offset-Tween — *ersetzen*
- [ ] **Schadenszahlen** — `effects/damageNumbers.ts` (17) → Label-Szene mit Tween (Pool nur bei Bedarf) — *ersetzen*
- [ ] **Partikel, Schweif, Schockwelle, Glühen** — `effects/particles.ts`, `trail.ts`, `shockwave.ts`, `glow.ts` → `GPUParticles2D`/`CPUParticles2D`, `Line2D` — *ersetzen*
- [ ] **Boden-Schatten** — `effects/groundShadow.ts` → Sprite oder `_draw`-Ellipse — *ersetzen*
- [ ] **Laser, EXP-Orb-Effekte** — `effects/laserFx.ts` (3), `expOrbFx.ts` (11) → Tween und Shader — *ersetzen*
- [ ] **Hitstop und Zeit** — `core/timeScale.ts` (6) → `Engine.time_scale` oder gezielte Prozessverzögerung — *ersetzen*
- [ ] **Framework-Kern** — `core/EffectsManager.ts`, `pools.ts` (4), `tween.ts` (8), `colors.ts`, `types.ts` — *nicht portieren* (Godot bringt Tween und Node-Pooling mit)
- [ ] **Einstellungen** — `core/settings.ts` (`localStorage`), `ui/EffectSettings.tsx` → `Settings`-Autoload und Adapter (Phase 10), UI als Szene — *ersetzen*
- [ ] **Debug-Panel** — `debug/EffectDebugPanel.tsx` → Debug-Szene, nur Debug-Build — *ersetzen*
- [ ] **Renderer-Wahl neu bewerten** — `gl_compatibility` gegen Forward+/Mobile (Partikelzahl, Shader, Zielhardware) — Entscheidung mit Messung, Ergebnis in `NOTES.md`

### Befunde

- Die 64 TS-Tests dieser Phase spezifizieren Verhalten des Frameworks (z. B. Pool-Obergrenze, Tween-Easing, Zeitskalierung). Sie werden nicht 1:1 portiert, weil das Framework wegfällt. Reine Rechenteile (Schadenszahl-Position, Rückstoß-Strecke) können als GUT-Tests mit den Werten aus `effects.config` bleiben.
- `prefersReducedMotion()` (Screen-Shake und Hitstop standardmäßig aus) liest im Browser eine Systemeinstellung. Ein Gegenstück in Godot ist mir nicht bekannt, vor dem Einbauen prüfen. Fallback: eigene Einstellung ohne Systemvorgabe.
- Die Referenz hat zwei getrennte Schadenszahl-Stile (`damageNumbers.*` im Dungeon, `bossFight.damageNumbers.*` im Boss-Kampf). Beide Werte-Gruppen übernehmen, `damage_number_kind` aus Phase 7 wählt den Stil.
- `view25d` (Boden-Stauchung 0,6, Fußpunkt 0,9, Schatten) steckt in `effects.config`, wird aber schon in Phase 8 gebraucht (Schatten, y-Sortierung). Falls nötig die Werte in Phase 8 vorziehen und hier nur noch feintunen.

---

## Phase 10 – Plattform

> **Vorgabe:** Phase 10 – Plattform. Vollbild (F11/Alt+Enter) im Adapter, Pause bei Fokusverlust, Einstellungen, Windows-Export-Preset, GodotSteam-Machbarkeit prüfen, Asset-Lizenzen, Entscheidung zum Supabase-Adapter.

Grundlage ist `docs/reference/steam-readiness-audit.md` (Momentaufnahme, siehe Befund) und `docs/reference/asset-lizenzen.md`.

- [ ] **Vollbild** — Audit S8/S12 (`BossArenaScreen.tsx`, `DungeonScreen.tsx` Knöpfe) → `src/adapters/display_adapter.gd` (`DisplayServer`), Actions `toggle_fullscreen` auf F11 und Alt+Enter — *ersetzen*
- [ ] **Pause bei Fokusverlust** — Audit S14 → `NOTIFICATION_APPLICATION_FOCUS_OUT`/`_IN` mit `get_tree().paused`, Config-Wert „läuft ohne Fokus weiter" — *neu*
- [ ] **Einstellungen** — `Settings`-Autoload (Effekt-Qualität, Screen-Shake, Schadenszahlen, Vollbild) mit eigener Datei in `user://` über einen Adapter — *ersetzen* (statt `localStorage`)
- [ ] **Windows-Export-Preset** — `export_presets.cfg` (bleibt versioniert, `export_credentials.cfg` ist ignoriert) — *neu*
- [ ] **GodotSteam-Machbarkeit** — Audit S7 (`PlatformServices` fehlt) → Prüfbericht: Version für Godot 4.7, GDExtension oder Modul-Build, Aufwand; Schnittstelle in `src/adapters/` — *prüfen, nicht einbauen*
- [ ] **Asset-Lizenzen** — Audit S9, `docs/asset-lizenzen.md` (seit Phase 0 angelegt, seit Phase 5 je kopiertem Ordner eine Zeile) → alle Zeilen vor dem Export auf geklärt bringen — *braucht Angaben von dir*
- [ ] **Entscheidung Supabase-Adapter** — `core/supabase/client.ts`, `core/auth/*`, `core/api/*`, `features/auth/*` — *Entscheidung*: lokal bleiben (nichts tun) oder eine `SaveRepository`-Implementierung gegen Supabase bauen

### Befunde

- **Das Audit ist älter als der Referenzstand.** Es nennt serverseitigen Offline-Fortschritt (`resolve-actions`, `maxActiveGapMs`), normalisierte Tabellen statt JSON und einen Pflicht-Login als offene Konflikte. Der heutige Referenzcode hat bereits den lokalen Tick-Loop mit Delta-Cap (`gameConfig.maxTickDeltaMs`) und einen Ein-Block-Spielstand (`CharacterSaveData`, Schema v5). Als Quelle für offene Fragen taugt vor allem: S7, S9, S11–S15.
- **Asset-Lizenzen sind ungeklärt.** `docs/reference/asset-lizenzen.md` sagt je Zeile „Quelle zu prüfen". Entschieden (Beschluss 17): Bei jedem Kopieren von Assets (Phase 5, 7, 8) kommt pro Ordner eine Zeile in `docs/asset-lizenzen.md`, Status „ungeklärt"; geklärt wird vor dem Export. Die Quellen kennt nur Daniel.
- **S13 Eingabe-Abstraktion** (Rebind-UI) und **S15** (`maxTickDeltaMs` als eigener konfigurierbarer Wert) sind mit Regel 3 und `GameConfig` (`max_frame_delta_ms`) bereits abgedeckt. Nur ein Rebind-UI fehlt, falls gewünscht.
- **S11 Auflösung:** Stretch `canvas_items` mit Aspect `keep` ist in `project.godot` gesetzt. Die `devicePixelRatio`-Frage des Audits entfällt in Godot.

---

## Nicht portieren (Gesamtliste)

| Bereich | Quelle | Grund |
|---|---|---|
| Holzfäller, Bergbau, Sägewerk | `features/gathering-woodcutting/*`, `features/gathering-mining/*`, `features/processing-sawmill/*` (Panels, Talente-Tabs), `woodcutting.config.ts`, `mining.config.ts`, `sawmill.config.ts` (je 3 Tests), die drei Sägewerk-Rezepte aus `recipes.config.ts` | Umplanung: kein Idle-Spiel, Rohstoffquelle ist der Dungeon |
| Gathering | `gathering.ts` (7 Tests), `gatheringNodes.config.ts` (6 Tests) | Umplanung: nichts wird mehr gesammelt |
| Talente | `woodcuttingTalents.ts`, `miningTalents.ts`, `sawmillTalents.ts` (33 Tests), Talentpunkte, `spend_talent_point`, `can_spend_talent_point` | Umplanung: Talente gab es nur für Holzfäller, Bergbau und Sägewerk |
| Zeitbasiertes Herstellen und Tick-Engine | `processing.ts` (11 Tests), `actionModifiers.ts` (5), `progressionEngine.ts` (7), `devTools.config.ts`, `tickIntervalMs` und `autosaveIntervalMs` aus `game.config.ts` | Umplanung: Herstellen ist sofort, es gibt keinen Tick und keinen Autosave-Timer. Übrig bleibt `maxTickDeltaMs` als `max_frame_delta_ms` für Dungeon und Boss |
| Idle-Zustand im Spielstand | `yieldProgress`, `activeAction`, `bankedProgressMs`, `accountResourceTotals` | Umplanung: kein laufender Fortschritt, keine Rohstoff-Summen |
| Idle-UI | Hooks `useNow` und `useSkillActionPanel`, `ActionRow.tsx`, `formatActionDuration.ts` (5 Tests) | Umplanung: keine Aktionen mit Dauer und Fortschrittsbalken (`formatActionDuration` zeigte nur die Schmelzzeit an) |
| Holz-Items und Skill „combat“ | Items `raw_log_normal`, `raw_log_oak`, `raw_log_iron`, `plank_normal`, `plank_oak`, `plank_iron`; Skills `woodcutting`, `mining`, `sawmill`, `combat` | Umplanung; „combat“ ist im Referenzcode ungenutzt |
| Auth und Server | `features/auth/*`, `core/auth/*`, `core/supabase/*`, `core/api/auth.ts`, `characters.ts`, `errors.ts`, `items.ts`, `recipes.ts`, `gatheringNodes.ts`, `talents.ts`, `gridMove.ts`, `bossLoot.ts`, `bossResults.ts`, `accountStats.ts`; Ordner `supabase/` | Kein Login, kein Server (Regel 11); `GameContent` ersetzt die Inhalts-Abfragen |
| Save-Migrationen | `saveMigrationV1ToV2` (9 Tests), `V2ToV3` (4), `V3ToV4` (4), `V4ToV5` (4) | Schema beginnt bei Version 1 |
| Legacy-Item-IDs | `saveItemIdRenames` (5 Tests), `legacyIds`, `LEGACY_BOSS_LOOT_ITEM_IDS` | Keine alten Spielstände |
| Server-Plausibilität | `findAccountStatsPatchViolation`, `findItemUpgradesPatchViolation` (13 Tests) | Beschluss 7: kein Client, dem zu misstrauen wäre; `SaveData.from_dict` prüft die Struktur beim Laden |
| Client/Server-Abgleich | `storageGridSync` (10 Tests), `revision`, `expectedRevision` | Beschluss 8: Server-Mechanik, lokal ein Prozess und eine Datei |
| Effects-Framework | `features/effects/core/*` (außer Werten) | Durch Engine-Mittel ersetzt (Phase 9) |
| Alte Spieler-Sprite-Schiene und Dev-Szene | `PlayerSprite.ts`, `spriteSheet.ts`, `PlayerDevScene.ts`, `PlayerDevScreen.tsx`, `PlayerRowGridPreview.tsx`, `player_sheet.png`, `fireball.visuals.ts` | Boss-Kampf nutzt den Wizard |
| Passwort-Reset und Abmelden | `PasswordResetFlow.tsx`, Teile von `ProfileScreen.tsx` | Kein Konto |
| Web-Reste | `index.css` (→ Theme), React-Hook `useOwnedItems`, `main.tsx` | Ersetzt durch Szenen, Signale, `GameContent.validate()` |
| Dungeon-Platzhalter und tote Sprite-Schiene | `enemyPlaceholder.visuals.ts`, `enemySprite.visuals.ts`, `direction.ts` (15 Tests), `DUNGEON_SPRITE_DEFS` | Beschluss 14: ungenutzt, siehe Phase 8 |
| Tilemap | `config/dungeon-tilemap.config.ts` (bis auf `backgroundColor`), `shared/tilemap/*` (3 Tests), `public/assets/tilemap/`, `tools/generate-arena-map.mjs`, `objects-catalog.json` | Beschluss 15: zurückgestellt, Neubewertung frühestens nach Phase 9 |
| Kleinere Streichungen | `currentHp` (Beschluss 10), Tap-zum-Drehen für Touch (Beschluss 11), Bildschirm-Knopf „Feuerball werfen" (Beschluss 13) | Totes Feld bzw. Web-Rest, für Desktop entbehrlich |
| Root-Dokumente | `PRD-auth-account-stats-v1.md`, `public/assets/sprites/fireball/PRD_Feuerball_Animation.md` | Nicht kopiert; bei Bedarf in der Referenz nachlesen |

## Offene Entscheidungen (Übersicht)

**Status: alle 32 Punkte entschieden.** Die Punkte 1–18 stammen aus der Abnahme von Phase 0 (Punkt 4 bis 6 sind durch die Umplanung „kein Idle-Spiel" geändert oder entfallen), die Punkte 19–24 aus der Umplanung, die Punkte ab 25 aus den Berichten zu 4a und 4b (29 bis 31 gelten für 5a, ab 32 für 5b). Bei Punkt 16 ist das Vorgehen entschieden, der Renderer selbst fällt in Phase 9. Die Beschlüsse 5, 7–15 und 19–31 weichen vom Referenzverhalten ab und stehen als Einträge in `NOTES.md`.

| # | Phase | Frage | Vorschlag | Entscheidung |
|---|---|---|---|---|
| 1 | 1 | Ort der Config-Tests (`tests/config/`, `tests/features/`, `tests/ui/`) | Neue Test-Ordner, die `src/config`, `src/features`, `src/ui` spiegeln | Config-Tests in `tests/config/`, UI-Tests in `tests/ui/`, Feature-Tests in `tests/features/` (spiegeln `src/`). `CLAUDE.md` nennt die Struktur entsprechend. |
| 2 | 1 | `StatRange.max` optional: `has_max` oder `INF`? | `PATTERNS.md` festlegen | `StatRange` mit `min_value` und `max_value`; `max_value = INF` bedeutet „kein Cap" (kein `has_max`). |
| 3 | 1/2 | Ausrüstungs-Stats am Item (Pflichtfeld) oder eigene Resource? | Am Item; Validierung „ID/Typ passt" entfällt | Ausrüstungs-Stats als Pflichtfeld `stats` direkt am Item; die Validierung „ID/Typ passt" entfällt. |
| 4 | 2 | `actionSpeedMultiplier` (Referenz: 20) | Default 1, nur im Debug-Build wirksam | Entfällt (kein Dev-Multiplikator mehr). |
| 5 | 2 | Fünf Skill-Config-Klassen oder eine `SkillConfig`? | Eine Klasse mit optionalem Talentbaum | Eine Klasse `SkillConfig` (`max_level`, Level-Kurve) für Schmelzen und Schmieden; kein Talentbaum, keine optionalen Felder. |
| 6 | 3 | Drei Talent-Module oder ein generisches? | Ein Modul, die 33 Tests parametrisiert | Entfällt (keine Talente). |
| 7 | 3/4 | Server-Plausibilitätsprüfungen (`find…PatchViolation`) | Streichen, in `NOTES.md` begründen | Die `find…PatchViolation`-Prüfungen (Account-Stats, Item-Upgrades) werden gestrichen. Stattdessen prüft `SaveData.from_dict` die Struktur beim Laden (Typen, unbekannte Item-IDs, negative Mengen, unbekannte `schema_version`) und liefert `Outcome` mit stabilen Fehlercodes. |
| 8 | 4 | `storageGridSync`, `revision` | Streichen (nur eine Datei, ein Prozess) | `storageGridSync`, `revision`, `expectedRevision` werden gestrichen. |
| 9 | 4 | Boss-Versuche und Siege im lokalen Spielstand? | `SaveData` um Zähler erweitern oder Anzeige streichen | `SaveData` bekommt `boss_records`: je `boss_id` eine typisierte Klasse mit `attempts` und `wins` (`int`). Profil und Account-Stats summieren daraus. Abweichung vom TS-Schema v5. |
| 10 | 5 | `currentHp` (totes Feld) in `SaveData`? | Weglassen | `currentHp` wird weggelassen. |
| 11 | 6 | Tap-zum-Drehen für Touch | Streichen | Tap-zum-Drehen (Touch) wird gestrichen. |
| 12 | 7 | Arena 1800×1013 im Fenster 1920×1080 | Zentrieren, Rand dunkel füllen | Arena-Koordinaten bleiben 1:1; die Arena wird per `Camera2D`-Zoom ins Fenster eingepasst (1800×1013 ist 16:9 wie 1920×1080, praktisch ohne Rand). Das entspricht dem Fit-Verhalten von `arenaViewport.ts`. |
| 13 | 7 | Bildschirm-Knopf „Feuerball werfen" | Streichen | Der Knopf wird gestrichen. Der Hinweistext im Boss-Panel wird korrekt geschrieben: Linksklick = Feuerball, Leertaste = Blink. |
| 14 | 8 | `direction.ts` (+ 15 Tests, derzeit ungenutzt) | Nur bei Bedarf portieren, sonst streichen und die Zahl 11 → 10 vermerken | `direction.ts`, `enemySprite.visuals.ts` und `DUNGEON_SPRITE_DEFS` werden gestrichen (ungenutzt). Phase 8a hat 10 statt 11 Testdateien, die Testzahl sinkt um 15. |
| 15 | 8 | Tilemap: Addon, Neuaufbau oder Konverter | **Vor jedem Addon fragen**; Default der Referenz ist „Tilemap aus" | Tilemap ist zurückgestellt und nicht Teil von Phase 8. Der Dungeon-Hintergrund ist eine einfarbige Fläche (`backgroundColor` aus der Config). Tilemap-Assets, `shared/tilemap`, `tools/generate-arena-map.mjs` und die 3 Tilemap-Tests werden nicht portiert und nicht kopiert. Neubewertung frühestens nach Phase 9; ein Addon nur nach Rückfrage. |
| 16 | 9 | Renderer (`gl_compatibility` oder anderer) | Messen, dann entscheiden | Renderer: in Phase 9 mit Messung entscheiden. |
| 17 | 10 | Asset-Lizenzen und -Quellen | Von dir, ab Phase 5 pro Asset eine Zeile | `docs/asset-lizenzen.md` (Ordner/Datei, Phase, Quelle, Lizenz, Status, zunächst „ungeklärt"). In den Phasen 5, 7 und 8 kommt beim Kopieren pro Ordner eine Zeile dazu. |
| 18 | 10 | Supabase-Adapter | Lokal bleiben | Es gibt keinen Supabase-Adapter; das Projekt bleibt lokal. |
| 19 | 2–6 | Umfang des Spiels | Vorgabe (Umplanung) | Nur Schmelze, Schmiede, Dungeon, Boss, Charakter und Profil. Alles aus der Entfällt-Liste (siehe „Umplanung" oben und „Nicht portieren") ist gestrichen. |
| 20 | 4a | Schmelzen: mit Produktionszeit oder sofort? | Vorgabe (Umplanung) | Schmelzen ist wie Schmieden ein sofortiges Herstellen ohne Produktionszeit. Eingabe, Ausgabe, Level-Anforderung und XP bleiben 1:1 aus `recipes.config.ts`. |
| 21 | 2/8 | Woher kommt das Erz? | Vorgabe (Umplanung) | Erz kommt nur aus Dungeon-Drops. Die Schmelz-Rezepte für Eisen- und Mithril-Erz bleiben als Config-Daten, sind aber unerreichbar, bis ein Gegner das Erz droppt. Die Drops stellt der Nutzer später in der Gegner-Config ein. |
| 22 | 5 | Wann wird gespeichert? | Vorgabe (Umplanung) | Nach jeder Spieleraktion, bei Lauf- oder Kampfende, bei `NOTIFICATION_WM_CLOSE_REQUEST` und bei Fokusverlust. Kein Autosave-Timer, kein Tick. |
| 23 | 5 | Wie lassen sich Schmelze und Schmiede vor dem Dungeon testen? | Vorgabe (Umplanung) | Debug-Item-Geber, nur im Debug-Build, in Phase 5. |
| 24 | 7/8 | Wer deckelt `delta`, wenn es keinen Tick gibt? | Vorgabe (Umplanung) | Die Echtzeit-Läufe (Dungeon, Boss) deckeln `delta` auf `max_frame_delta_ms` aus der `GameConfig`. |
| 25 | 4a/4b | Kaputtes Ergebnis-Item beim Schmelzen: welcher Code? | `SMELTING_UNKNOWN_RECIPE` (spart einen Code) | Eigener Code `SMELTING_UNKNOWN_OUTPUT_ITEM` (Config-Fehler am Ergebnis-Item, nach `GameContent.validate()` unmöglich). `SMELTING_UNKNOWN_RECIPE` bleibt der unbekannten Rezept-ID vorbehalten. Der `push_error` nennt Rezept und Item. |
| 26 | 4b | Verfallene Dungeon-Beute bei voller Kategorie | `apply_dungeon_loot` gibt die verfallenen Posten zurück, damit die UI sie anzeigen kann | `apply_dungeon_loot` bleibt wie in der Referenz (gibt nichts zurück). Stattdessen macht `GameContent.validate()` den Fall unmöglich: Je Inventar-Kategorie darf es nicht mehr verschiedene Stackable-Items geben, als `INVENTORY_SLOT_CAP` (16) erlaubt. |
| 27 | 4b | Woher kommt die Instanz-ID der Boss-Beute? | `boss-loot-<n>` mit Zähler `boss_loot_claim_count` in `SaveData` | `boss-loot-<n>`, Zähler `boss_loot_claim_count` in `SaveData` (≥ 0). `plan_boss_loot_claim` bildet die ID aus dem Zähler, `apply_boss_loot_claim` erhöht ihn. Zwei Claims ergeben verschiedene IDs, `crafted-<n>` kollidiert nie. Kommt eine dritte Quelle für Ausrüstungs-Instanzen dazu, wird auf einen gemeinsamen Zähler umgestellt. |
| 28 | 3/4b | Reparatur mit Item ohne Form: ändern oder im Laden ablehnen? | (a) `SaveData.from_dict` lehnt solche Items ab, die Reparatur bleibt 1:1; (b) die Reparatur ignoriert Items ohne Form (Abweichung) | (a): Die Reparatur (`repair_grid_layouts`) bleibt 1:1 wie in der Referenz, ohne Abweichung. `SaveData.from_dict` lehnt stattdessen Items ab, die in einem Raster nichts zu suchen haben: unbekannte Item-ID (`SAVE_UNKNOWN_ITEM`), Nicht-Ausrüstung (`SAVE_GRID_CONTAINS_NON_EQUIPMENT`) und Ausrüstung ohne gültige Form (`GRID_UNKNOWN_ITEM`). |
| 29 | 5a | Beschädigte Spielstand-Datei: was geschieht? | Der `SaveService` speichert nach einem Ladefehler nicht, bis der Spieler entschieden hat; „Neu anfangen" sichert die Datei und beginnt neu | Wie vorgeschlagen. Zwei Wege: „Neu anfangen" (die beschädigte Datei wird vorher in `savegame.corrupt-<Zeit>.json` umbenannt, nie gelöscht und nie eine frühere Sicherung überschrieben) und „Beenden" (nichts wird angefasst). Das Umbenennen ist eine Funktion des `SaveRepository` (Regel 3, `set_aside_corrupt_save`), die Zeit kommt als Parameter. Bis zur Entscheidung speichert nichts, auch nicht bei Fokusverlust oder Schließen. |
| 30 | 5a | Wiederherstellen aus der `.tmp`-Datei? | Ja, nur bei fehlender Hauptdatei und bestandener Prüfung | Ja, als eigener Commit vor allem anderen in 5a. Fehlt die Hauptdatei und liegt eine `.tmp` daneben, die die volle Prüfung von `SaveData.from_dict` besteht, wird sie geladen. Existiert die Hauptdatei, wird die `.tmp` ignoriert. Fehlt die Hauptdatei und ist die `.tmp` ungültig (Absturz beim allerersten Speichern), ist es ein neuer Charakter. |
| 31 | 5a | `SMELTING_INVENTORY_FULL` nach Beschluss 26 entfernen? | Behalten, solange `InventoryStock` die Slot-Regel kennt | `SMELTING_INVENTORY_FULL` bleibt als Sicherung samt Platzprüfung im Plan. |
| 32 | 5b | Zeilenenden: `gdformat` schreibt unter Windows CRLF, das Repository ist LF | `tools/format.ps1`: erst `gdformat`, dann LF ohne BOM | Wie vorgeschlagen, als eigener erster Commit von 5b. `tools/format.ps1` ruft `gdformat src tests` auf und wandelt danach alle `.gd`-Dateien in `src` und `tests` auf LF um (UTF-8 ohne BOM, ohne Inhaltsänderung; `[IO.File]::WriteAllText` mit `UTF8Encoding($false)`, weil `Set-Content` in Windows PowerShell 5.1 ein BOM schreibt, an dem `gdlint` scheitert). Einmal ausgeführt: `git ls-files --eol` zeigt nur noch `w/lf` und `w/none`. `CLAUDE.md`, `README.md` und `tools/check.ps1` nennen `format.ps1` statt `gdformat` direkt. |
