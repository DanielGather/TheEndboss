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
- **Mit „Vorgabe" markierte Blöcke** sind der Auftragstext aus dem Projekt-Briefing, wörtlich übernommen. Alles unter „Befunde" stammt aus dem Lesen des Referenzcodes und ist meine Einschätzung, keine Vorgabe.
- **Beschlüsse:** Alle 18 Punkte der Tabelle „Offene Entscheidungen" (ganz unten) sind entschieden. Wo ein Befund in den Phasen noch „Vorschlag" oder „Entscheidung nötig" sagt, gilt die Tabelle. Angepasst sind die Phasen 1, 4 und 8 sowie die Asset-Aufgaben in den Phasen 5, 7, 8 und 10; die Folgen für die Phasen 2 und 3 stehen dort im jeweils betroffenen Punkt. Abweichungen vom Referenzverhalten (Beschlüsse 4–15) stehen in `NOTES.md`.

## Übersicht

| Phase | Titel | TS-Tests zu portieren | Status |
|---|---|---|---|
| 0 | Grundgerüst | – | erledigt |
| 1 | Golden Samples (Stats) | 18 (4 entfallen, Beschluss 3) | offen |
| 2 | Domain-Basis | 56 | offen |
| 3 | Idle-Engine | 68 (6 entfallen, Beschluss 7; + 1 neuer Simulationstest) | offen |
| 4 | Raster, Schmiede, Spielstand | 130 (7 entfallen, Beschluss 7; 36 nicht portiert; + neue `SaveData`-Tests) | offen |
| 5 | Erste spielbare Scheibe | 5 (+ neuer Smoke-Test) | offen |
| 6 | Restliche Idle-UI | 10 (teils ersetzt) | offen |
| 7 | Boss-Arena | 39 | offen |
| 8 | Dungeon | 120 (15 entfallen, Beschluss 14; Tilemap zurückgestellt, 3 Tests nicht portiert) | offen |
| 9 | Effekte und Politur | 64 (Framework wird ersetzt, Tests nur als Wertspezifikation) | offen |
| 10 | Plattform | – | offen |

---

## Phase 0 – Grundgerüst

> **Vorgabe:** Phase 0 – Grundgerüst (dieser Schritt).

- [x] **Projektgerüst** — `project.godot` (gl_compatibility, 1920×1080, `canvas_items`/`keep`, Nearest-Filter, Pixel-Snapping, `untyped_declaration` = Error), `.gitignore`, `.gitattributes`, `.editorconfig`, Ordnerstruktur
- [x] **GUT 9.6.1** — `addons/gut`, Plugin aktiv, `.gutconfig.json`
- [x] **Test-Runner** — `tools/run_tests.ps1` (Exit 2 bei nicht ladbaren Skripten), `tools/check.ps1` (gdformat → gdlint → Tests)
- [x] **Smoke-Test** — `SmokeTally` + `tests/domain/test_smoke.gd`, drei Gegenproben (rot → Exit 1, untypisiert → Exit 2, frische `class_name` ohne Import → grün)
- [x] **CLAUDE.md**, **docs/reference/** (Momentaufnahme von Steam-Audit und Asset-Lizenzen), **PLAN.md**, **NOTES.md**, **README.md**

Der Smoke-Test (`src/domain/smoke_tally.gd`, `tests/domain/test_smoke.gd`) kann in Phase 1 entfernt werden, sobald echte Domain-Tests den Unterbau belegen.

---

## Phase 1 – Golden Samples (Stats)

> **Vorgabe:** Phase 1 – Golden Samples (Stats). Quellen: stats.ts, character.config.ts, computeStats.ts, equipment.config.ts, validateEquipmentConfig.ts (+ Tests). Ergebnis: Outcome/Fehlercodes, Config-Resource, pure Domain-Funktion, typisierte Klasse statt Dictionary, Config-Test – alles dokumentiert in PATTERNS.md.

Diese Phase legt die Muster fest, die alle späteren Phasen kopieren. `docs/migration/PATTERNS.md` entsteht hier. Test-Ordner (Beschluss 1): `tests/config/`, `tests/ui/` und `tests/features/` spiegeln `src/config`, `src/ui` und `src/features`; ein Ordner wird mit dem ersten Test darin angelegt.

- [x] **Outcome + Fehlercodes** — neu (Regel 6) → `src/domain/outcome.gd`, `src/domain/error_codes.gd`, `tests/domain/test_outcome.gd` — *neu, Grundlage für alle Phasen*
- [x] **Charakterwerte (Definition)** — `features/character/model/stats.ts` (`StatKey`, `STAT_DEFS`, `formatStatValue`) → `src/domain/stats.gd` (Enum `StatKey`, Definitionen, `format_stat_value`) — *portieren*
- [x] **Basiswerte und Grenzen** — `features/character/config/character.config.ts` (`STAT_RANGES`) → `src/config/character_config.gd` + `.tres` mit `StatRange` (`min_value`, `max_value`; `max_value = INF` heißt „kein Cap", kein `has_max`; Beschluss 2), `tests/config/test_character_config.gd` (lädt `.tres`, ruft `validate()`) — *portieren*
- [x] **Statistik-Berechnung** — `features/character/model/computeStats.ts` (+ `computeStats.test.ts`, 15 Tests) → `src/domain/stat_calculator.gd`, typisierte Klassen `StatBlock`, `ActiveItem`, `StatBreakdown`, `FinalStats` (kein untypisiertes Dictionary), `tests/domain/test_stat_calculator.gd` — *portieren*
- [ ] **Ausrüstungs-Stats** — `features/character/config/equipment.config.ts` (+ `equipment.config.test.ts`, 3 Tests) → Pflichtfeld `stats` (typisierter Stat-Satz) direkt am Ausrüstungs-Item statt einer eigenen `EQUIPMENT_ITEM_DEFS`-Liste (Beschluss 3). Phase 1 baut die Stats-Klasse und lässt die 3 Tests mit Fixtures laufen; die fünf Kupferteile als `.tres` entstehen mit den Items in Phase 2 — *portieren*

### Befunde

- `legacyIds` an `EquipmentItemDef` (und `saveItemIdRenames`) nicht portieren (Regel 11).
- `percentBonus` hat im Referenzcode keine Quelle und ist immer 0. Das Feld bleibt trotzdem in `StatBreakdown`, weil `StatRow` generisch dafür gebaut ist. 1:1 übernehmen.
- `StatRange.max` ist im Referenzprojekt optional („kein Cap", z. B. Leben, Schaden). **Entschieden (Beschluss 2):** `max_value = INF` bedeutet „kein Cap", kein `has_max` und kein `null` (Regel 4). Das Muster kommt in `PATTERNS.md`.
- `formatStatValue` rundet mit `Math.round((value + Number.EPSILON) * 100) / 100`. `Math.round` rundet bei .5 immer auf, `roundf` weg von null. Für positive Werte gleich, den `+EPSILON`-Trick aber mit übernehmen (der Kommentar nennt 1,005 und 0,25 als Anlass).
- **Keine Abhängigkeit auf Phase 2 mehr:** Zwei der vier Tests von `validateEquipmentConfig.test.ts` brauchten die echte Item-Config. Mit Beschluss 3 entfallen alle vier Tests (siehe nächster Punkt).
- **Entschieden (Beschluss 3):** Die Ausrüstung bekommt das Pflichtfeld `stats` direkt am Item. „ID existiert in `ITEM_DEFS`", „Typ passt" und „jedes Ausrüstungs-Item hat Stats" sind damit strukturell unmöglich (Regel 4). `validateEquipmentConfig.ts` (4 Tests) und `validateEquipmentConfigInDev` (console.warn beim Start) werden nicht portiert, Phase 1 hat 18 statt 22 Tests. Übrig bleibt die Prüfung auf doppelte IDs, sie liegt in `GameContent.validate()` (Phase 2).
- `equipment.config.ts` importiert `BOSS_LOOT_EQUIPMENT_STATS_DEFS`. Phase 1 deckt nur die fünf Kupferteile ab, die Boss-Beute-Stats kommen mit Phase 4.
- `characterStore.ts` (React-Selector) und `shared/types/characterStatValues.ts` (strukturelle Kopie von `StatKey` wegen der TS-Importregel) entfallen: *ersetzen* durch `GameState.get_final_stats()` (Phase 5) und den einen `StatBlock`.

---

## Phase 2 – Domain-Basis

> **Vorgabe:** Phase 2 – Domain-Basis. Quellen: leveling, skillLevelCurves, eligibility, items.config, inventoryCategories, inventoryStock, ownedItems, game.config, devTools.config, gatheringNodes.config, recipes.config, woodcutting/mining/sawmill/smelting/smithing.config. Besonderheiten: Items als Resource-Hierarchie, Ausrüstung mit Pflichtfeld `shape` (Regel 4); alle Configs als `.tres` plus Config-Test; Configs gebündelt als `GameContent`.

Quellen liegen unter `shared/game-rules/`, sofern nicht anders angegeben.

- [ ] **Skill-Typen** — `shared/types/database.ts` (`SkillType`, `GATHERING_SKILLS`, `RECIPE_SKILLS`, `RecipeInput`) → `src/domain/skill_type.gd` (Enum), `src/domain/recipe_input.gd` — *portieren*; die Supabase-Zeilentypen derselben Datei (`CharacterRow`, `CharacterSaveRow`, `AccountStatsViewRow`, `BossEncounterResultRow`) *nicht portieren*
- [ ] **Leveling** — `leveling.ts` (+ `leveling.test.ts`, 6 Tests) → `src/domain/level_curve.gd`, Test — *portieren* (`LevelCurve`, `build_formula_curve`, `build_table_curve`, `apply_xp`, `xp_progress_fraction`)
- [ ] **Level-Kurven je Skill** — `skillLevelCurves.ts` → `src/domain/skill_level_curves.gd` oder Methode an `GameContent` — *portieren*
- [ ] **Berechtigung** — `eligibility.ts` (+ `eligibility.test.ts`, 4 Tests) → `src/domain/eligibility.gd`, Test — *portieren*; `RecipeBlockerCode` wird Teil von `ErrorCodes` (`RECIPE_LEVEL_TOO_LOW`, `RECIPE_MISSING_MATERIALS`)
- [ ] **Items** — `items.config.ts` (+ `items.config.test.ts`, 6 Tests) → `src/config/item_def.gd` (Basis), `StackableItemDef`, `GridEquipmentItemDef` mit Pflichtfeldern `shape` und `stats` (Beschluss 3), `src/config/items/*.tres` (12 Ressourcen + 5 Ausrüstungsteile), Config-Test — *portieren*
- [ ] **Inventar-Kategorien** — `inventoryCategories.ts` → `src/domain/inventory_category.gd` — *portieren* (`INVENTORY_SLOT_CAP = 16`)
- [ ] **Mengen-Inventar** — `inventoryStock.ts` (+ `inventoryStock.test.ts`, 10 Tests) → `src/domain/inventory_stock.gd`, Test — *portieren*
- [ ] **Besitz-Zählung** — `ownedItems.ts` (+ `ownedItems.test.ts`, 4 Tests) → `src/domain/owned_items.gd`, Test — *portieren*
- [ ] **Spiel-Zeitwerte** — `game.config.ts` (`tickIntervalMs` 100, `maxTickDeltaMs` 1000, `autosaveIntervalMs` 10 000) → `src/config/game_config.gd` + `.tres`, Config-Test — *portieren*
- [ ] **Dev-Werkzeuge** — `devTools.config.ts` → `src/config/dev_tools_config.gd` + `.tres`, Config-Test — *portieren*, aber siehe Befund zum Wert 20
- [ ] **Sammel-Nodes** — `gatheringNodes.config.ts` (+ `gatheringNodes.config.test.ts`, 6 Tests) → `src/config/gathering_node_def.gd` + `.tres` (6 Nodes), Config-Test — *portieren*
- [ ] **Rezepte (Sägewerk, Schmelze)** — `recipes.config.ts` (+ `recipes.config.test.ts`, 7 Tests) → `src/config/recipe_def.gd` + `.tres` (6 Rezepte), Config-Test — *portieren*
- [ ] **Skill-Configs** — `woodcutting.config.ts` (3 Tests), `mining.config.ts` (3), `sawmill.config.ts` (3), `smelting.config.ts` (2), `smithing.config.ts` (2) → `src/config/skill_config.gd` + 5 `.tres` (Level-Kurve, Skillpunkte, optionaler Talentbaum), Config-Tests — *portieren*
- [ ] **GameContent** — neu → `src/config/game_content.gd` + `.tres`, bündelt alle Configs und prüft Verweise (`validate()`: doppelte IDs, unbekannte Item-IDs in Nodes und Rezepten, Ausrüstung nie als Zeit-Rezept-Ergebnis) — ersetzt die `validate*`-Aufrufe aus `main.tsx` — *ersetzen*

### Befunde

- **Reihenfolge:** `ownedItems.ts` braucht `GridItemEntry` aus `inventoryGrid.ts` (Phase 4), ebenso `ProgressionState` in Phase 3. Vorschlag: den kleinen typisierten `GridItemEntry` (`instance_id`, `item_id`, `column`, `row`, `rotation_quarter_turns`) schon in Phase 2 als eigene Datei anlegen.
- **Import-Zyklus entfällt:** `items.config.ts` importiert `BOSS_LOOT_ITEM_DEFS` aus `bossLoot.ts`. Mit `GameContent` als gebündeltem Objekt gibt es den Zyklus nicht mehr. Die Boss-Items kommen in Phase 4 als normale `GridEquipmentItemDef`-Ressourcen dazu.
- **`devToolsConfig.actionSpeedMultiplier` steht im Referenzprojekt auf 20** (Kommentar: vor dem Release auf 1 zurücksetzen, wird nicht automatisch erkannt). Entscheidung vor Phase 2 nötig: Default 1 und nur im Debug-Build wirksam (`OS.is_debug_build()`), oder 1:1 übernehmen. Ergebnis in `NOTES.md`.
- Die fünf Skill-Configs haben dieselbe Form (`maxLevel`, `xpPerLevel`, bei Holzfäller/Bergbau/Sägewerk zusätzlich `skillPoints` und `talents`). Vorschlag: eine Resource-Klasse `SkillConfig` mit optionalem `TalentTreeConfig` statt fünf Klassen. Regel 8 verlangt dann nur einen Test je Klasse, aber alle fünf `.tres` laden. Smelting und Smithing haben keinen Talentbaum (`null` = fachlich „keiner").
- Die Reihenfolge der Kurven-Länge ist eine Invariante: `xpPerLevel.length == maxLevel - 1` (steht in jedem `validate*`).
- Item-Icon-Farben sind im Referenzprojekt fest in `ItemIcon.tsx` einkodiert (Verstoß gegen Regel 8). In Phase 5 als Config-Resource anlegen.
- Der Config-Test pro Resource-Klasse braucht einen Ort. Vorschlag: `tests/config/` (spiegelt `src/config/`). Das geht über die Zeile „tests spiegelt src/domain und src/adapters" in `CLAUDE.md` hinaus und ist deshalb eine Entscheidung.

---

## Phase 3 – Idle-Engine

> **Vorgabe:** Phase 3 – Idle-Engine. Quellen: gathering, processing, actionModifiers, woodcutting-/mining-/sawmillTalents, accountStats, progressionEngine, ResolveEvent. Besonderheiten: `apply_tick(state, elapsed_ms, content)` rein; Integer-Centi-Mathe 1:1; zusätzlich ein Simulationstest (1000 Ticks à 100 ms), erwartete Werte aus der Config nachgerechnet.

Quellen liegen unter `shared/game-rules/`, sofern nicht anders angegeben.

- [ ] **Sammeln** — `gathering.ts` (+ `gathering.test.ts`, 7 Tests) → `src/domain/gathering.gd` (`resolve_gathering`), Test — *portieren*
- [ ] **Herstellen mit Zeit** — `processing.ts` (+ `processing.test.ts`, 11 Tests) → `src/domain/processing.gd` (`resolve_processing`), Test — *portieren*
- [ ] **Aktions-Modifikatoren** — `actionModifiers.ts` (+ `actionModifiers.test.ts`, 5 Tests) → `src/domain/action_modifiers.gd`, Test — *portieren*
- [ ] **Talent-Regeln** — `woodcuttingTalents.ts`, `miningTalents.ts`, `sawmillTalents.ts` (je 11 Tests) → `src/domain/talent_rules.gd`, die 33 Tests der drei Dateien parametrisiert — *portieren* (Beschluss 6, siehe Befund)
- [ ] **Account-Stats** — `accountStats.ts` (+ `accountStats.test.ts`, 11 Tests, davon 6 für `findAccountStatsPatchViolation`) → `src/domain/account_stats.gd` (typisierte Klasse), Test mit den übrigen 5 — *portieren*; `findAccountStatsPatchViolation` entfällt samt Tests (Beschluss 7)
- [ ] **Fortschritts-Engine** — `progressionEngine.ts` (+ `progressionEngine.test.ts`, 7 Tests) → `src/domain/progression_engine.gd` (`apply_tick(state, elapsed_ms, content) -> TickResult`), typisierte Klasse `ProgressionState`, Test — *portieren*
- [ ] **Ereignisse** — `types/resolveActions.ts` (`ResolveEvent`) → `src/domain/resolve_event.gd` (Enum-Typ statt String) — *portieren*
- [ ] **Simulationstest** — neu → `tests/domain/test_idle_simulation.gd` (1000 Ticks à 100 ms, Erwartung aus der Config nachgerechnet, nicht aus dem eigenen Code) — *neu*

### Befunde

- **Talent-Module sind strukturelle Kopien:** `woodcuttingTalents.ts`, `miningTalents.ts` und `sawmillTalents.ts` unterscheiden sich nach Normalisierung nur im Config-Namen und in der Zeilenumbruch-Formatierung einer Zeile. Vorschlag: ein `talent_rules.gd`, das den Talentbaum aus der `SkillConfig` liest. Die 3 × 11 Tests bleiben als parametrisierte Fälle erhalten. Das ist eine bewusste Abweichung, also in `NOTES.md` vermerken.
- **`ProgressionState` ist ein `Pick<CharacterSaveData, …>`** und hängt damit an den Spielstand-Typen aus Phase 4 (`storageGrid`, `accountStats`, `yieldProgress` …). Vorschlag: `ProgressionState` in Phase 3 als eigene typisierte Klasse anlegen, die `SaveData` in Phase 4 zusammensetzt. `GridItemEntry` siehe Phase 2.
- **Server-Plausibilitätsprüfung entfällt (Beschluss 7):** `findAccountStatsPatchViolation` (Codes `SAVE_INVALID_ACCOUNT_STATS`, `SAVE_EQUIPMENT_COUNT_DECREASED`, `SAVE_DAMAGE_TOTAL_DECREASED`, `SAVE_DUNGEON_KILLS_DECREASED`) existierte nur, damit `save-character` einen manipulierten Client abweist. Lokal gibt es keinen Client, dem zu misstrauen wäre. Die Struktur prüft stattdessen `SaveData.from_dict` beim Laden (Phase 4). Die vier Codes werden nicht übernommen.
- **Zahlentyp-Fallen bei „Integer-Centi-Mathe 1:1":** JavaScript kennt nur `number`. In GDScript ist `int / int` eine Ganzzahldivision (mit Warnung `INTEGER_DIVISION`), `Math.floor` entspricht `floori`, `Math.round` rundet bei negativen .5-Werten anders als `roundi`. Alle Werte der Engine sind nichtnegativ, dort stimmen sie überein. In `PATTERNS.md` festhalten: Centi-Werte als `int`, Division bewusst über `floori()`.
- `applyTick` gibt dieselbe Objekt-Referenz zurück, wenn nichts zu tun ist (`gameStore` prüft darauf: `result.state === input`). In Godot stattdessen ein explizites Flag im `TickResult` (z. B. `changed: bool`).
- `Math.random`-Parameter (`random: () => number`) kommen in der Referenz überall vor. Regel 5: `RandomNumberGenerator` als Parameter. Gilt ab hier für alle Würfel-Funktionen.
- `activeAction.startedAt` (ISO-String) wird im Referenzprojekt nirgends zur Berechnung genutzt (kein Offline-Fortschritt). Beim Anlegen von `SaveData` in Phase 4 prüfen, ob das Feld gebraucht wird.

---

## Phase 4 – Raster, Schmiede, Spielstand

> **Vorgabe:** Phase 4 – Raster, Schmiede, Spielstand. Quellen: inventoryGrid, itemUpgrade (+ Config), smithingCraft, smithingRecipes, bossLoot*, dungeonLoot, characterSave. Besonderheiten: `SaveData` mit Schema-Version 1 = Form des TS-Schemas v5, `to_dict`/`from_dict` als einzige Dictionary-Grenze; `SaveRepository` + `LocalFileSaveRepository` (JSON, `user://`, atomar); Server-Sync-Logik (storageGridSync, expectedRevision) nur portieren, wenn lokal nötig, sonst begründet in NOTES.md streichen.

Quellen liegen unter `shared/game-rules/`, sofern nicht anders angegeben.

- [ ] **Raster-Logik** — `inventoryGrid.ts` (+ `inventoryGrid.test.ts`, 49 Tests), `inventoryGrid.config.ts` → `src/domain/inventory_grid.gd` (`GridCell`, `ItemShape`, `GridPlacement`, `GridLayouts`, `GridMove`, `check_placement`, `find_first_fit`, `plan_grid_move`, `repair_grid_layouts`, `build_starter_storage_grid`), `src/config/inventory_grid_config.gd` + `.tres` (aktiv 4×6, Lager 12×12, Starter-Items), Tests — *portieren*
- [ ] **Item-Upgrade** — `itemUpgrade.ts` (+ `itemUpgrade.test.ts`, 24 Tests), `itemUpgrades.config.ts` (+ `itemUpgrades.config.test.ts`, 10 Tests) → `src/domain/item_upgrade.gd` (`plan_item_upgrade`, `apply_item_upgrade`), `src/config/item_upgrade_config.gd` + `.tres`, Tests — *portieren*; `findItemUpgradesPatchViolation` entfällt samt 7 Tests (Beschluss 7), es bleiben 17 + 10 Tests
- [ ] **Schmiede-Herstellen** — `smithingCraft.ts` (+ `smithingCraft.test.ts`, 13 Tests) → `src/domain/smithing_craft.gd` (`plan_smithing_craft`, `apply_smithing_craft`), Test — *portieren*
- [ ] **Schmiede-Rezepte** — `smithingRecipes.config.ts` (+ `smithingRecipes.config.test.ts`, 9 Tests) → `src/config/smithing_recipe_def.gd` + `.tres` (5 Rezepte), Config-Test — *portieren*
- [ ] **Boss-Beute** — `bossLoot.ts` (+ `bossLoot.test.ts`, 19 Tests), `bossLoot.types.ts`, `boss-loot/warlock.loot.ts` → `src/config/boss_loot_table.gd`, `boss_loot_drop.gd`, `warlock_loot.tres`, `src/domain/boss_loot.gd` (`roll_boss_loot_offer` mit `RandomNumberGenerator`), Tests — *portieren*; `legacyIds` und `LEGACY_BOSS_LOOT_ITEM_IDS` *nicht portieren*
- [ ] **Boss-Beute abholen** — `bossLootClaim.ts` (+ `bossLootClaim.test.ts`, 5 Tests) → `src/domain/boss_loot_claim.gd`, Test — *portieren* (Codes `BOSS_LOOT_UNKNOWN_BOSS`, `BOSS_LOOT_ITEM_NOT_DROPPABLE`, `BOSS_LOOT_NO_STORAGE_SPACE` 1:1)
- [ ] **Dungeon-Beute buchen** — `dungeonLoot.ts` (+ `dungeonLoot.test.ts`, 8 Tests) → `src/domain/dungeon_loot.gd`, Test — *portieren*
- [ ] **Spielstand** — `types/characterSave.ts` → `src/domain/save_data.gd` (`SaveData`, `schema_version` = 1 entspricht TS-Schema v5, `to_dict`/`from_dict`) mit `boss_records` (je `boss_id` eine typisierte Klasse mit `attempts` und `wins`, beide `int`; Beschluss 9, Abweichung vom TS-Schema v5), Test — *portieren*; `migrateCharacterSaveData` und die V1–V4-Typen *nicht portieren*. **Strukturprüfung (Beschluss 7):** `from_dict` prüft Typen, unbekannte Item-IDs, negative Mengen und unbekannte `schema_version` und liefert ein `Outcome` mit stabilen Fehlercodes (neu in `error_codes.gd`), je Ablehnungsfall ein Test — *neu*
- [ ] **Persistenz-Adapter** — neu → `src/adapters/save_repository.gd` (abstrakte Basis), `src/adapters/local_file_save_repository.gd` (JSON in `user://`, `.tmp` dann umbenennen), `tests/adapters/…` — *ersetzen* (statt Supabase-`character_saves`)

### Befunde

- **`storageGridSync`, `revision` und `expectedRevision` sind reine Server-Mechanik und entfallen (Beschluss 8).** `mergeCraftedItemsIntoStorage` verhindert, dass ein veralteter Client dem Server Ausrüstung unterschiebt, `reconcileStorageGrid` gleicht danach ab, `revision`/`SAVE_REVISION_CONFLICT` fangen zwei gleichzeitige Tabs ab. Mit einer lokalen Datei und einem einzigen Prozess entfällt das Problem, die 10 Tests von `storageGridSync.test.ts` werden nicht portiert. Der Teil von `placeNewItems`, der neue Items an die gewünschte Stelle legt, braucht keinen Ersatz: `smithingCraft` und `bossLootClaim` nutzen `addItemToGrid`.
- **`findItemUpgradesPatchViolation` entfällt (Beschluss 7)**, wie `findAccountStatsPatchViolation` in Phase 3. Die Codes `SAVE_INVALID_ITEM_UPGRADES`, `SAVE_ITEM_UPGRADES_UNKNOWN_INSTANCE`, `SAVE_ITEM_UPGRADE_LEVEL_TOO_HIGH` und `SAVE_ITEM_UPGRADE_DECREASED` werden nicht übernommen, 7 Tests entfallen. Stattdessen prüft `SaveData.from_dict` die Struktur beim Laden (siehe Punkt „Spielstand"). Die neuen Fehlercodes legt diese Phase in `error_codes.gd` an.
- **Lücke im Spielstand-Schema v5, entschieden (Beschluss 9):** `boss_attempts` und `boss_wins` stehen im Referenzprojekt **nicht** im Spielstand, sondern in der Server-Tabelle `boss_encounter_results` (`core/api/bossResults.ts`, Insert-only). `SaveData` bekommt deshalb `boss_records`: je `boss_id` eine typisierte Klasse mit `attempts` und `wins` (`int`). Profil und Account-Stats summieren daraus. Abweichung vom TS-Schema v5, in `NOTES.md`.
- `GameContent` aus Phase 2 enthält ab hier auch die Boss-Items als Ausrüstungs-Ressourcen mit Stats (ersetzt `BOSS_LOOT_ITEM_DEFS` und `BOSS_LOOT_EQUIPMENT_STATS_DEFS`). Danach Phase-1/2-Tests zu „jedes Ausrüstungs-Item hat Stats" und „jedes Ausrüstungs-Item hat einen Upgrade-Eintrag" (`validateItemUpgradesConfig`) auf den vollen Bestand laufen lassen.
- **Plan/Apply-Muster ist schon da:** `planSmithingCraft`/`applySmithingCraft`, `planItemUpgrade`/`applyItemUpgrade`, `planBossLootClaim`, `planGridMove`. Die Ergebnis-Union (`{ ok: true, … } | { ok: false, code }`) wird zu `Outcome` plus einer typisierten Plan-Klasse (Regel 4/5/6). Muster in `PATTERNS.md` aus Phase 1 kopieren.
- Der Kommentar „Bewusst ohne Laufzeit-Import von items.config.ts" in `bossLoot.ts`/`bossLootClaim.ts` ist ein TS-Zyklus-Workaround. Entfällt (siehe Phase 2).
- `smithingCraft.ts` vergibt Instanz-IDs als `crafted-<equipmentCraftedCount>`. Das 1:1 übernehmen: der Zähler sinkt nie, die IDs bleiben eindeutig. Die Begründung „der Server erkennt neue Stücke an unbekannten IDs" entfällt als Motiv, die Regel bleibt.
- Die Starter-Items (`iron_hat`, `copper_gloves`, `copper_boots`) landen im Lager eines neuen Charakters. Im Referenzprojekt legt die Edge Function `create-character` den Start-Spielstand an. Lokal: `SaveData.create_new()` oder Ähnliches.

---

## Phase 5 – Erste spielbare Scheibe

> **Vorgabe:** Phase 5 – Erste spielbare Scheibe. Autoload `GameState` (Zustand + Signale), Tick-Akkumulator in `_process` (gedeckelt auf `max_tick_delta_ms`), Autosave-Timer, Hauptszene + Navigation + Feature-Flags (Resource), zentrales Theme, UI-Bausteine aus shared/ui, Holzfäller-Panel, Item-Icons. Nur die benötigten Assets kopieren. Smoke-Test, der die Hauptszene instanziiert und Ticks simuliert.

- [ ] **GameState (Autoload)** — `core/state/gameStore.ts` → `src/autoloads/game_state.gd`: Zustand, Signale (`stats_changed`, `skill_changed`, `inventory_changed`, `grid_changed`, `events_added` …), `get_final_stats()`, Tick-Akkumulator in `_process` (Delta gedeckelt auf `max_tick_delta_ms`), Autosave-Timer, Aktionen `start_action`, `stop_action`, `craft_smithing_recipe`, `upgrade_item`, `spend_talent_point`, `move_grid_item`, `claim_boss_loot`, `record_combat_totals`, `collect_dungeon_loot`, `reset_progress` — *ersetzen* (Persistenz lokal statt Supabase)
- [ ] **SaveService (Autoload)** — neu → `src/autoloads/save_service.gd`, dünner Wrapper über `SaveRepository` — *ersetzen*
- [ ] **Feature-Flags** — `features.config.ts` → `src/config/feature_flags.gd` + `.tres`, Config-Test — *portieren*
- [ ] **Hauptszene + Navigation** — `App.tsx`, `app/featureRegistry.ts` → `src/features/main/main.tscn` + `main.gd` (Seitenleiste, Eintrag je aktivem Feature, „läuft im Hintergrund"-Punkt) — *ersetzen*
- [ ] **Theme** — `index.css` (25 KB) → `src/ui/theme.tres`, Container statt fester Pixelpositionen — *ersetzen*
- [ ] **UI-Bausteine** — `shared/ui/Panel.tsx`, `ProgressBar.tsx`, `SkillBadge.tsx`, `ActionRow.tsx` → `src/ui/panel.tscn`, `progress_bar.tscn`, `skill_badge.tscn`, `action_row.tscn` — *ersetzen*
- [ ] **Item-Icon** — `shared/ui/ItemIcon.tsx`, `itemImages.config.ts` → `src/ui/item_icon.tscn`, Icon-Farben als Config-Resource (`src/config/item_icon_config.gd` + `.tres`) — *ersetzen*
- [ ] **Dauer-Format** — `shared/ui/formatActionDuration.ts` (+ `formatActionDuration.test.ts`, 5 Tests) → `src/ui/format_action_duration.gd`, `tests/ui/test_format_action_duration.gd` — *portieren*
- [ ] **Holzfäller-Panel** — `features/gathering-woodcutting/WoodcuttingPanel.tsx`, `WoodcuttingTalents.tsx` → `src/features/woodcutting/woodcutting_panel.tscn` + Skript, Tab „Talente" — *ersetzen*
- [ ] **Loot-Panel** — `app/LootPanel.tsx` → `src/features/loot/loot_panel.tscn` (16 Slots, „n / 16 belegt") — *ersetzen*
- [ ] **Assets** — `public/assets/items/` (4 PNGs: `copper_ore`, `iron_ore`, `copper_ingot`, `iron_ingot`) → `assets/items/` — *kopieren, sonst nichts*
- [ ] **Asset-Lizenzen** — beim Kopieren pro Ordner eine Zeile in `docs/asset-lizenzen.md` ergänzen (Phase, Quelle, Lizenz, Status „ungeklärt"): hier `assets/items/` — *neu*
- [ ] **Smoke-Test** — neu → `tests/features/test_main_smoke.gd`: Hauptszene instanziieren, Ticks simulieren, Holzfäller-Aktion läuft und bringt Holz und XP — *neu*

### Befunde

- Zu ersetzen oder ersatzlos wegfallend aus `gameStore.ts`: `revision`, `SAVE_REVISION_CONFLICT`, `reloadFromServer`, `gridMoveInFlight`/`inFlightPersist` (gab es nur wegen der Server-Aufrufe), `flushOnUnload` (`beforeunload`) → `NOTIFICATION_WM_CLOSE_REQUEST`, `visibilitychange` → `NOTIFICATION_APPLICATION_FOCUS_OUT`/`_IN`. Die Referenz setzt beim Zurückkehren die Zeitbasis neu (kein Nachholen), das Delta-Cap erledigt in Godot der Akkumulator.
- Im Referenzprojekt laufen `spendTalentPoint`, `moveGridItem` und `claimBossLoot` über Edge Functions. **Lokal gibt es dafür noch keinen Code**: `GameState` muss sie selbst mit den Domain-Regeln ausführen. Talente brauchen zusätzlich `can_spend_talent_point` (liegt in Phase 3). Da das Holzfäller-Panel den Talente-Tab enthält, gehört `spend_talent_point` in diese Phase.
- `events` im Store wird auf `MAX_KEPT_EVENTS = 20` gekappt. Übernehmen.
- `withoutRetiredActiveAction` (verwirft ein altes `smithing`-`activeAction`) ist Legacy-Behandlung und entfällt, weil `SaveData` bei Schema 1 neu beginnt.
- `currentHp` ist laut Referenz ein totes Feld („kein Schreiber seit Entfernung des Auto-Kampfs"). In `SaveData` weglassen oder bewusst mitführen, dann in `NOTES.md`.
- Die Initialisierung des Referenzprojekts ruft alle `validate*` nur im Dev-Modus (`main.tsx`). In Godot: `GameContent.validate()` beim Start im Debug-Build, Fehler laut ausgeben.
- `useSkillActionPanel` (React-Hook) rechnet den Fortschrittsbalken über dieselbe Modifikator-Funktion wie der Tick. Gleiche Quelle beibehalten: das Panel liest `ActionModifiers`, nicht eine eigene Formel.
- Assets: Nur die vier Item-PNGs werden in dieser Phase gebraucht. Für Holz, Bretter und Mithril gibt es im Referenzprojekt keine Bilder, es sind Farb-Platzhalter. Lizenzlage aller Assets siehe Phase 10.

---

## Phase 6 – Restliche Idle-UI

> **Vorgabe:** Phase 6 – Restliche Idle-UI. Bergbau, Sägewerk, Schmelzen, Schmiede, Charakter-Screen, Raster-UI (Drag & Drop mit Godot-Bordmitteln, Rotation per Action `rotate_item`), Item-Tooltip, Upgrade-Panel, Profil ohne Auth (Fortschritt zurücksetzen, Account-Stats).

- [ ] **Bergbau** — `features/gathering-mining/MiningPanel.tsx`, `MiningTalents.tsx` → `src/features/mining/` — *ersetzen*
- [ ] **Sägewerk** — `features/processing-sawmill/SawmillPanel.tsx`, `SawmillTalents.tsx` → `src/features/sawmill/` — *ersetzen*
- [ ] **Rezept-Bausteine** — `shared/ui/RecipeLayout.tsx`, `RecipeList.tsx`, `RecipeDetailHeader.tsx`, `RecipeMaterials.tsx`, `RecipeIcon.tsx`, `recipeUi.config.ts`, `equipmentSlotLabels.ts` → `src/ui/recipe_*.tscn`, `src/config/recipe_ui_config.gd` + `.tres` — *ersetzen*
- [ ] **Schmelzen** — `features/processing-smelting/SmeltingPanel.tsx`, `ui/SmeltingRecipeDetail.tsx` → `src/features/smelting/` — *ersetzen*
- [ ] **Schmiede** — `features/crafting-smithing/SmithingPanel.tsx`, `ui/RecipeDetail.tsx`, `config/smithingUi.config.ts` → `src/features/smithing/`, UI-Texte als Config-Resource — *ersetzen*
- [ ] **Charakter-Screen** — `features/character/ui/CharacterScreen.tsx`, `StatList.tsx`, `StatRow.tsx`, `ItemStatList.tsx` → `src/features/character/` — *ersetzen*
- [ ] **Raster-UI** — `features/inventory-grid/ui/GridBoard.tsx`, `InventoryGrids.tsx`, `config/inventoryGridUi.config.ts` → `src/features/inventory_grid/` (Drag & Drop mit `_get_drag_data`/`_can_drop_data`/`_drop_data`, Rotation per Action `rotate_item`, Vorschau grün/rot), UI-Werte als Config-Resource — *ersetzen*
- [ ] **Raster-Geometrie** — `features/inventory-grid/ui/gridGeometry.ts` (+ `gridGeometry.test.ts`, 10 Tests) → `src/domain/grid_geometry.gd` (`get_shape_bounds`, `pointer_to_grid_position`), Test — *portieren*; `placeTooltip` und `isPointerInside` *ersetzen* durch Godot-Tooltip und `Control`-Rechteck
- [ ] **Item-Tooltip** — `features/inventory-grid/ui/ItemTooltip.tsx` → `_make_custom_tooltip` an der Item-Zelle — *ersetzen*
- [ ] **Upgrade-Panel** — `features/inventory-grid/ui/UpgradePanel.tsx` → `src/features/inventory_grid/upgrade_panel.tscn` (Rechtsklick wählt, Kosten und Stärke der nächsten Stufe) — *ersetzen*
- [ ] **Profil ohne Auth** — `features/profile/ui/ProfileScreen.tsx`, `ResetProgressButton.tsx` (zweistufige Bestätigung), `AccountStatsPanel.tsx` → `src/features/profile/` — *ersetzen*; `PasswordResetFlow.tsx`, Abmelden und E-Mail-Anzeige *nicht portieren*

### Befunde

- Der Tap-zum-Drehen für Touch (`GRID_ROTATION_UI.clickMaxMovementPx`) ist ein Rest aus der Web-Zeit. Das Audit (`docs/reference/steam-readiness-audit.md`, Abschnitt 4.2) fand keinen Mobile-Code, nur diese Eingabe-Konvention. Für Desktop entbehrlich, Entscheidung in dieser Phase.
- `rotateKey: "r"` steht im Referenzprojekt als Config-Wert. In Godot Action `rotate_item` in der InputMap (Regel 3), kein Tastenwert in der Config.
- Die Rechtsklick-Auswahl und die UI-Farben (`GRID_TILE_UI`, `GRID_PREVIEW_UI`, `GRID_TOOLTIP_UI`) sind reine Darstellungswerte: ins Theme oder in eine Config-Resource (Regel 8).
- **`AccountStatsPanel`:** `total_character_level` ist im Referenzprojekt ein DB-Trigger (Summe aller Skill-Level), Boss-Zähler siehe Lücke in Phase 4. Lokal: Gesamtlevel aus `SaveData` berechnen.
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
- [ ] **Account-Stats-Anbindung** — `BossMinigamePanel.handleEncounterEnd` (`reportBossEncounterResult`, `recordCombatTotals`) → `GameState.record_combat_totals` und lokale Boss-Zähler — *ersetzen*, siehe Lücke in Phase 4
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
- `reportBossEncounterResult` schreibt Sieg oder Niederlage in eine Server-Tabelle. Lokal siehe Phase 4.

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
- **S13 Eingabe-Abstraktion** (Rebind-UI) und **S15** (`maxTickDeltaMs` als eigener konfigurierbarer Wert) sind mit Regel 3 und `GameConfig` bereits abgedeckt. Nur ein Rebind-UI fehlt, falls gewünscht.
- **S11 Auflösung:** Stretch `canvas_items` mit Aspect `keep` ist in `project.godot` gesetzt. Die `devicePixelRatio`-Frage des Audits entfällt in Godot.

---

## Nicht portieren (Gesamtliste)

| Bereich | Quelle | Grund |
|---|---|---|
| Auth und Server | `features/auth/*`, `core/auth/*`, `core/supabase/*`, `core/api/auth.ts`, `characters.ts`, `errors.ts`, `items.ts`, `recipes.ts`, `gatheringNodes.ts`, `talents.ts`, `gridMove.ts`, `bossLoot.ts`, `bossResults.ts`, `accountStats.ts`; Ordner `supabase/` | Kein Login, kein Server (Regel 11); `GameContent` ersetzt die Inhalts-Abfragen |
| Save-Migrationen | `saveMigrationV1ToV2` (9 Tests), `V2ToV3` (4), `V3ToV4` (4), `V4ToV5` (4) | Schema beginnt bei Version 1 |
| Legacy-Item-IDs | `saveItemIdRenames` (5 Tests), `legacyIds`, `LEGACY_BOSS_LOOT_ITEM_IDS` | Keine alten Spielstände |
| Server-Plausibilität | `findAccountStatsPatchViolation`, `findItemUpgradesPatchViolation` (13 Tests) | Beschluss 7: kein Client, dem zu misstrauen wäre; `SaveData.from_dict` prüft die Struktur beim Laden |
| Client/Server-Abgleich | `storageGridSync` (10 Tests), `revision`, `expectedRevision` | Beschluss 8: Server-Mechanik, lokal ein Prozess und eine Datei |
| Effects-Framework | `features/effects/core/*` (außer Werten) | Durch Engine-Mittel ersetzt (Phase 9) |
| Alte Spieler-Sprite-Schiene und Dev-Szene | `PlayerSprite.ts`, `spriteSheet.ts`, `PlayerDevScene.ts`, `PlayerDevScreen.tsx`, `PlayerRowGridPreview.tsx`, `player_sheet.png`, `fireball.visuals.ts` | Boss-Kampf nutzt den Wizard |
| Passwort-Reset und Abmelden | `PasswordResetFlow.tsx`, Teile von `ProfileScreen.tsx` | Kein Konto |
| Web-Reste | `index.css` (→ Theme), React-Hooks (`useNow`, `useOwnedItems`, `useSkillActionPanel`), `main.tsx` | Ersetzt durch Szenen, Signale, `GameContent.validate()` |
| Dungeon-Platzhalter und tote Sprite-Schiene | `enemyPlaceholder.visuals.ts`, `enemySprite.visuals.ts`, `direction.ts` (15 Tests), `DUNGEON_SPRITE_DEFS` | Beschluss 14: ungenutzt, siehe Phase 8 |
| Tilemap | `config/dungeon-tilemap.config.ts` (bis auf `backgroundColor`), `shared/tilemap/*` (3 Tests), `public/assets/tilemap/`, `tools/generate-arena-map.mjs`, `objects-catalog.json` | Beschluss 15: zurückgestellt, Neubewertung frühestens nach Phase 9 |
| Kleinere Streichungen | `currentHp` (Beschluss 10), Tap-zum-Drehen für Touch (Beschluss 11), Bildschirm-Knopf „Feuerball werfen" (Beschluss 13) | Totes Feld bzw. Web-Rest, für Desktop entbehrlich |
| Root-Dokumente | `PRD-auth-account-stats-v1.md`, `public/assets/sprites/fireball/PRD_Feuerball_Animation.md` | Nicht kopiert; bei Bedarf in der Referenz nachlesen |

## Offene Entscheidungen (Übersicht)

**Status: alle 18 Punkte entschieden** (Phase 0 abgenommen). Bei Punkt 16 ist das Vorgehen entschieden, der Renderer selbst fällt in Phase 9. Die Beschlüsse 4–15 weichen vom Referenzverhalten ab und stehen als Einträge in `NOTES.md`.

| # | Phase | Frage | Vorschlag | Entscheidung |
|---|---|---|---|---|
| 1 | 1 | Ort der Config-Tests (`tests/config/`, `tests/features/`, `tests/ui/`) | Neue Test-Ordner, die `src/config`, `src/features`, `src/ui` spiegeln | Config-Tests in `tests/config/`, UI-Tests in `tests/ui/`, Feature-Tests in `tests/features/` (spiegeln `src/`). `CLAUDE.md` nennt die Struktur entsprechend. |
| 2 | 1 | `StatRange.max` optional: `has_max` oder `INF`? | `PATTERNS.md` festlegen | `StatRange` mit `min_value` und `max_value`; `max_value = INF` bedeutet „kein Cap" (kein `has_max`). |
| 3 | 1/2 | Ausrüstungs-Stats am Item (Pflichtfeld) oder eigene Resource? | Am Item; Validierung „ID/Typ passt" entfällt | Ausrüstungs-Stats als Pflichtfeld `stats` direkt am Item; die Validierung „ID/Typ passt" entfällt. |
| 4 | 2 | `actionSpeedMultiplier` (Referenz: 20) | Default 1, nur im Debug-Build wirksam | Dev-Multiplikator: Default 1.0, nur wirksam bei `OS.is_debug_build()`; der Referenzwert 20 wird nicht übernommen. |
| 5 | 2 | Fünf Skill-Config-Klassen oder eine `SkillConfig`? | Eine Klasse mit optionalem Talentbaum | Eine Klasse `SkillConfig` mit optionalem Talentbaum. |
| 6 | 3 | Drei Talent-Module oder ein generisches? | Ein Modul, die 33 Tests parametrisiert | Ein generisches `talent_rules.gd`; die 33 Tests der drei Talent-Dateien werden parametrisiert übernommen. |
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
