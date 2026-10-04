# Bewusste Abweichungen vom Referenzprojekt

Hier steht, wo das Godot-Projekt bewusst anders ist als das TypeScript-Referenzprojekt (`C:\Programmieren\Privat\TheIdle`), und warum. Regel 11 in `CLAUDE.md`: Verhalten, Config-Werte, Fehlercodes und Kommentare werden 1:1 übernommen, alles andere gehört hierher.

Eintragsform:

```
## <Thema> (Phase N)
**Referenz:** was das Referenzprojekt tut
**Hier:** was das Godot-Projekt stattdessen tut
**Warum:** Begründung
```

## Abweichungen im Spielcode

Die Einträge halten Beschlüsse fest (Nummern aus der Tabelle „Offene Entscheidungen" in `PLAN.md`). Umgesetzt wird jeweils in der genannten Phase.

## Kein Idle-Spiel (Phasen 2–6, Umplanung, Beschluss 19)
**Referenz:** Idle-Spiel mit Tick-Engine (`progressionEngine.ts`, 100-ms-Tick, Autosave-Timer), Gathering (Holzfäller, Bergbau), zeitbasiertem Herstellen (Sägewerk, Schmelzen), Talenten und Talentpunkten. Im Spielstand stehen dafür `activeAction`, `yieldProgress`, `bankedProgressMs` und `accountResourceTotals`.
**Hier:** Handwerk auf Knopfdruck: Schmelzen und Schmieden stellen sofort her, ohne Produktionszeit. Echtzeit gibt es nur in Dungeon und Boss-Kampf. Der Spielstand ändert sich nur durch Spieleraktionen und durch das Ergebnis eines Laufs; `GameState` hat keine `_process`-Schleife, keinen Tick und keinen Autosave-Timer. Es bleiben zwei Skills (Schmelzen, Schmieden) und 11 Items (6 Ressourcen, 5 Ausrüstungsteile). Rohstoffquelle ist der Dungeon. Was entfällt, steht in der Tabelle „Nicht portieren" in `PLAN.md`.
**Warum:** Neues Spielkonzept: TheEndboss ist kein Idle-Spiel mehr.

## Charakterwerte als typisierte Klassen (Phase 1, Beschluss 2 und 3)
**Referenz:** `Record<StatKey, number>` für Basiswerte, Item-Boni und Endwerte, `StatRange.max` ist optional. Die Ausrüstung steht als eigene Liste `EQUIPMENT_ITEM_DEFS` neben `ITEM_DEFS`, dazu `validateEquipmentConfig.ts` (4 Tests) und `validateEquipmentConfigInDev`.
**Hier:** Enum `Stats.StatKey`, die Klassen `StatBlock` (acht Pflichtwerte) und `FinalStats`, `StatRange.max_value = INF` für „kein Cap". Die Ausrüstungs-Stats werden ein Pflichtfeld `stats` am Item (Phase 2). Phase 1 hat 18 portierte Tests statt 22, die vier Tests von `validateEquipmentConfig` entfallen. Die Prüfung auf doppelte IDs übernimmt `GameContent.validate()` (Phase 2).
**Warum:** Regel 4. „ID existiert in `ITEM_DEFS`", „Typ passt" und „jedes Ausrüstungs-Item hat Stats" sind mit dem Pflichtfeld strukturell unmöglich, eine Laufzeitprüfung wäre überflüssig.

## Ausrüstungs-Stats als Parameter (Phase 1)
**Referenz:** `computeStats(base, activeItems, itemDefs)` bekommt die Liste der `EquipmentItemDef` (id, name, icon, stats) und liest `STAT_RANGES` per Import.
**Hier:** `StatCalculator.compute_stats(base_stats, active_items, equipment_stats_by_item_id, character_config)` bekommt die Zuordnung Item-ID → flache Boni als `Dictionary[String, StatBlock]` und die `CharacterConfig` als Parameter. Name und Icon gehören ab Phase 2 zum Item.
**Warum:** Es gibt in Phase 1 noch keine Item-Klassen, und Configs kommen als Parameter (Regel 5). Phase 2 kann die Zuordnung aus `GameContent` liefern, ohne die Signatur zu ändern.

## Config-Validierung (Phase 1)
**Referenz:** `STAT_RANGES` und die Item-Stats haben keine eigene Prüfung außer dem Typsystem.
**Hier:** `StatRange.validate()` (nur endliche Zahlen, `max_value` darf `INF` sein, `min_value` ≤ `max_value`, Basiswert innerhalb der Grenzen), `CharacterConfig.validate()` (alle acht Bereiche vorhanden) und `StatBlock.validate()` (nur endliche Werte, negative erlaubt).
**Warum:** Regel 8 verlangt `validate()` an jeder Config-Klasse. Die Invarianten sind neu und aus den Werten der Referenz abgeleitet (alle bestehenden Werte erfüllen sie).

## Kupferhut: Referenz-Test und Referenz-Config widersprechen sich (Phase 1, entschieden für Phase 2)
**Referenz:** `equipment.config.ts` gibt dem `iron_hat` `maxHp: 5` und `hpRegen: 0.05` (die Kommentare daneben sagen +10 und +0,25). `equipment.config.test.ts` erwartet +10 Leben und +0,25 Leben/s. Der Test ist in TheIdle rot: `npx vitest run src/features/character/config/equipment.config.test.ts` meldet `expected 105 to be 110` (Stand 2026-10-03, Referenzprojekt unverändert). Die Kupferschultern (15 / 0,15) stimmen mit ihrem Test überein.
**Hier:** In Phase 1 folgten die Fixtures in `tests/domain/test_equipment_stats.gd` dem Test (+10 / +0,25). Seit Phase 2 liest der Test die echten Items aus `game_content.tres`; der Kupferhut hat dort +5 Leben und +0,05 Leben/s, der Test erwartet 105 Leben und 1,05 Regeneration.
**Entschieden (Daniel): egal, die Werte werden ohnehin später angepasst.** Phase 2 übernimmt die Config-Werte 1:1 (Regel 11), also `iron_hat` mit +5 Leben und +0,05 Leben/s. Die Erwartung im Kupferhut-Test ist auf diese Werte gesetzt (105 Leben, 1,05 Regeneration bei Basis 100 und 1); erledigt in Phase 2.

## Werkzeug-Eigenheiten aus Phase 1
- Die GDScript-Fallen aus der Portierung stehen mit ihrer Lösung in `PATTERNS.md`: `gdlint`-Grenze von 6 `return` je Funktion, fehlende Default-Werte in `.tres`, `str(110.0)` ergibt `"110.0"`, `Math.round` gegen `roundi`, Umformatierung von Dictionary-Literalen durch `gdformat`.
- **Smoke-Test entfernt:** `SmokeTally` und `test_smoke.gd` (Phase 0) sind weg. Die Phase-1-Tests belegen denselben Unterbau (`class_name`, typisierte Dictionaries, GUT-Lauf) mit echtem Code.
- **Werkzeug aus Phase 2:** gdtoolkit 4.5.0 parst `@abstract` (Godot 4.5+) und formatiert `@abstract class_name Foo` in eine Zeile, deshalb nutzen `ItemDef` und `RecipeDef` es. `gdlint` erlaubt höchstens 20 öffentliche Methoden je Skript. Windows PowerShell 5.1 zerstört mit `Get-Content | Set-Content` die Umlaute (ANSI statt UTF-8); Dateien nur mit Edit/Write oder Python ändern. Die Einzelheiten stehen in `PATTERNS.md`, Abschnitt 10.
- **Test-Hilfe `tests/config/resource_scan.gd`:** findet alle `.tres` einer Resource-Klasse für den Config-Test (Regel 8). Sie liegt in `tests/config/`, weil sie nur dort gebraucht wird.

## Skill-Config (Phase 2, Beschluss 5)
**Referenz:** Fünf getrennte Config-Dateien (`woodcutting`, `mining`, `sawmill`, `smelting`, `smithing`) mit derselben Form (`maxLevel`, `xpPerLevel`; bei Holzfäller, Bergbau und Sägewerk zusätzlich `skillPoints` und `talents`).
**Hier:** Eine Klasse `SkillConfig` (`max_level`, Level-Kurve `xp_per_level`) für Schmelzen und Schmieden, dazu zwei `.tres`. Kein Talentbaum, keine optionalen Felder. Die Werte bleiben unverändert.
**Warum:** Gleiche Form, deshalb genügen eine Klasse und ein Config-Test je Klasse (Regel 8). Holzfäller, Bergbau, Sägewerk und die Talente entfallen (siehe „Kein Idle-Spiel"), damit braucht es weder `skillPoints` noch ein `null` für „kein Talentbaum" (Regel 4).

## Plausibilitätsprüfungen und Strukturprüfung (Phase 3/4a/4b, Beschluss 7)
**Referenz:** `findAccountStatsPatchViolation` (Codes `SAVE_INVALID_ACCOUNT_STATS`, `SAVE_EQUIPMENT_COUNT_DECREASED`, `SAVE_DAMAGE_TOTAL_DECREASED`, `SAVE_DUNGEON_KILLS_DECREASED`) und `findItemUpgradesPatchViolation` (Codes `SAVE_INVALID_ITEM_UPGRADES`, `SAVE_ITEM_UPGRADES_UNKNOWN_INSTANCE`, `SAVE_ITEM_UPGRADE_LEVEL_TOO_HIGH`, `SAVE_ITEM_UPGRADE_DECREASED`) weisen im Server-Pfad (`save-character`) einen manipulierten Client ab.
**Hier:** Beide Prüfungen entfallen samt ihrer Tests (6 und 7) in der Form, in der sie einen Patch gegen den gespeicherten Stand prüften. Entfallen sind alle Codes, die ein Sinken eines Zählers oder einer Stufe melden (`SAVE_EQUIPMENT_COUNT_DECREASED`, `SAVE_DAMAGE_TOTAL_DECREASED`, `SAVE_DUNGEON_KILLS_DECREASED`, `SAVE_ITEM_UPGRADE_DECREASED`, `SAVE_LEVEL_DECREASED`): Es gibt keinen früheren Stand, mit dem eine Datei zu vergleichen wäre. Stattdessen prüft `SaveData.from_dict` (Phase 4b) das Dokument für sich allein und liefert ein `Outcome` mit stabilen Fehlercodes. Wo die Bedeutung gleich ist, sind es die Codes der Referenz: `SAVE_INVALID_ACCOUNT_STATS`, `SAVE_INVALID_SKILL`, `SAVE_INVALID_ITEM_UPGRADES`, `SAVE_ITEM_UPGRADES_UNKNOWN_INSTANCE`, `SAVE_ITEM_UPGRADE_LEVEL_TOO_HIGH`, `SAVE_UNKNOWN_ITEM`, `SAVE_NEGATIVE_QUANTITY`, `SAVE_INVENTORY_CONTAINS_EQUIPMENT`, `SAVE_INVENTORY_CAP_EXCEEDED`, `UNKNOWN_SAVE_SCHEMA_VERSION` und aus dem Raster `GRID_UNKNOWN_ITEM` und `GRID_DUPLICATE_INSTANCE`. Neu sind nur `SAVE_INVALID_STRUCTURE` (Form des Dokuments), `SAVE_GRID_CONTAINS_NON_EQUIPMENT`, `SAVE_INSTANCE_ID_NOT_ISSUED`, `SAVE_INVALID_BOSS_RECORDS`, `SAVE_INVALID_BOSS_LOOT_CLAIM_COUNT` und, beim Speichern und Laden der Datei, `SAVE_FILE_CORRUPT`, `SAVE_READ_FAILED`, `SAVE_WRITE_FAILED`. Die Prüfungen im Einzelnen (Reihenfolge, was geprüft wird) stehen im Kopf von `SaveContentCheck` und `SaveDictReader`.
**Warum:** Lokal gibt es keinen Server und keinen Client, dem zu misstrauen wäre. Eine beschädigte oder von Hand bearbeitete Datei fängt die Strukturprüfung beim Laden ab.

## Lager-Abgleich und Revision (Phase 4, Beschluss 8)
**Referenz:** `storageGridSync.ts` (`mergeCraftedItemsIntoStorage`, `reconcileStorageGrid`, 10 Tests) sowie `revision` und `expectedRevision` (`SAVE_REVISION_CONFLICT`).
**Hier:** Entfällt ersatzlos.
**Warum:** Reine Server-Mechanik: Sie schützt vor einem veralteten Client und vor zwei gleichzeitigen Tabs. Mit einer lokalen Datei und einem einzigen Prozess gibt es das Problem nicht. `smithingCraft` und `bossLootClaim` legen neue Items über `addItemToGrid` ab.

## Boss-Zähler im Spielstand (Phase 4, Beschluss 9)
**Referenz:** Das Spielstand-Schema v5 hat keine Boss-Zähler. `boss_attempts` und `boss_wins` stehen in der Server-Tabelle `boss_encounter_results` (Insert-only, `core/api/bossResults.ts`).
**Hier:** `SaveData` bekommt `boss_records`: je `boss_id` eine typisierte Klasse mit `attempts` und `wins` (`int`). Profil und Account-Stats summieren daraus. Das ist eine Abweichung vom TS-Schema v5.
**Warum:** Ohne Server gibt es die Tabelle nicht, Profil und Account-Stats brauchen die Zähler aber.

## currentHp (Phase 5, Beschluss 10)
**Referenz:** `currentHp` steht im Spielstand, ist aber laut Referenz ein totes Feld („kein Schreiber seit Entfernung des Auto-Kampfs").
**Hier:** Wird weggelassen.
**Warum:** Niemand schreibt es mehr.

## Tap-zum-Drehen (Phase 6, Beschluss 11)
**Referenz:** Touch-Eingabe „Tap zum Drehen" (Schwelle `GRID_ROTATION_UI.clickMaxMovementPx`).
**Hier:** Entfällt. Gedreht wird nur per Action `rotate_item`.
**Warum:** Rest aus der Web-Zeit. Das Steam-Audit (`docs/reference/steam-readiness-audit.md`, Abschnitt 4.2) fand keinen Mobile-Code, nur diese Eingabe-Konvention; für Desktop ist sie entbehrlich.

## Arena im Fenster (Phase 7, Beschluss 12)
**Referenz:** `arenaViewport.ts` (`computeArenaViewport`, `screenToWorld`) passt die Arena (1800×1013) per Fit ins Fenster ein.
**Hier:** Die Arena-Koordinaten bleiben 1:1, die Arena wird per `Camera2D`-Zoom ins Fenster eingepasst. 1800×1013 ist 16:9 wie 1920×1080, es bleibt praktisch kein Rand.
**Warum:** Das entspricht dem Fit-Verhalten von `arenaViewport.ts` und braucht keinen eigenen Viewport-Code.

## Feuerball-Knopf und Hinweistext (Phase 7, Beschluss 13)
**Referenz:** `BossArenaScreen` hat einen Bildschirm-Knopf „Feuerball werfen" (`throwFireball()`). Der Hinweistext in `BossMinigamePanel` sagt „Linksklick oder Leertaste zum Werfen".
**Hier:** Der Knopf entfällt. Der Hinweistext lautet korrekt: Linksklick = Feuerball, Leertaste = Blink.
**Warum:** Im Code feuert nur der Linksklick (gehalten = Dauerfeuer), die Leertaste ist Blink. Der Knopf ist für Desktop-Steam entbehrlich.

## Richtungs-Sprites im Dungeon (Phase 8, Beschluss 14)
**Referenz:** `model/direction.ts` (8 Sektoren, `direction.test.ts` mit 15 Tests), `enemySprite.visuals.ts` und `DUNGEON_SPRITE_DEFS` (einziger Eintrag `goblin` mit 8 Richtungs-PNGs).
**Hier:** Alle drei entfallen. Phase 8a hat 10 statt 11 Testdateien, die Testzahl sinkt um 15 (135 → 120).
**Warum:** Ungenutzt. Der Ordner `public/assets/enemies/goblin/` existiert nicht mehr, und kein Gegner in `dungeon-enemies.config.ts` setzt `spriteId` (alle nutzen `animatedSpriteId`).

## Tilemap (Phase 8, Beschluss 15)
**Referenz:** `DUNGEON_TILEMAP_CONFIG` (Default `enabled: false`), `shared/tilemap/*` (3 Tests), `public/assets/tilemap/` (`dungeon_arena.tmj`, 3 Tilesets, 61 Objekt-PNGs), `tools/generate-arena-map.mjs`, `objects-catalog.json`.
**Hier:** Zurückgestellt, nicht Teil von Phase 8. Der Dungeon-Hintergrund ist eine einfarbige Fläche, `backgroundColor` (0x3a3a3a) wandert in die `DungeonConfig`. Tilemap-Assets, `shared/tilemap`, `generate-arena-map.mjs` und die 3 Tilemap-Tests werden nicht portiert und nicht kopiert. Neubewertung frühestens nach Phase 9; ein Addon nur nach Rückfrage.
**Warum:** Im Referenzprojekt ist die Tilemap per Default aus (leere Map in `backgroundColor`), die einfarbige Fläche entspricht also dem Default-Verhalten. Das spart Addon, Konverter oder Neuaufbau in der größten Phase.

## Schmelzen ohne Produktionszeit (Phase 4a, Beschluss 20)
**Referenz:** Schmelzen läuft über die Zeit-Engine (`processing.ts`): `recipes.config.ts` gibt jedem Rezept eine `action_duration_seconds` (300, 600 und 900 s). Nur die Schmiede stellt sofort her (`smithingCraft.ts`).
**Hier:** Schmelzen ist wie Schmieden ein sofortiges Herstellen ohne Produktionszeit (`plan_smelting_craft`/`apply_smelting_craft`, Vorbild `smithingCraft.ts`, Tests neu geschrieben). Eingabe, Ausgabe, Level-Anforderung und XP bleiben 1:1 aus `recipes.config.ts`, `action_duration_seconds` entfällt.
**Warum:** Es gibt keinen Tick und keinen laufenden Fortschritt mehr; beide Handwerke arbeiten damit gleich.

## Erz nur aus Dungeon-Drops (Phase 2/8, Beschluss 21)
**Referenz:** Erz entsteht beim Bergbau (`gatheringNodes.config.ts`: Kupfer-, Eisen- und Mithril-Erz) und zusätzlich als Dungeon-Drop. Die Gegner in `dungeon-enemies.config.ts` droppen heute nur `raw_ore_copper` und `ingot_copper`.
**Hier:** Erz kommt nur aus Dungeon-Drops. Die Schmelz-Rezepte für Eisen- und Mithril-Erz bleiben als Config-Daten erhalten, sind aber unerreichbar, bis ein Gegner das Erz droppt. Die Drops stellt Daniel später in der Gegner-Config ein.
**Warum:** Der Bergbau entfällt, der Dungeon ist die einzige Rohstoffquelle. Die Rezepte als Daten zu behalten kostet nichts, und die Gegner-Config ist der Ort, an dem Drops ohnehin festgelegt werden.

## Speichern ohne Autosave-Timer (Phase 5, Beschluss 22)
**Referenz:** `autosaveIntervalMs` (10 000 ms) speichert in einem Takt; zusätzlich wird bei abgeschlossenem Zyklus, Aktions-Start und -Stopp, beim Wechsel des Tabs auf unsichtbar und bei `beforeunload` gespeichert.
**Hier:** Der `SaveService` speichert nach jeder Spieleraktion, bei Lauf- oder Kampfende, bei `NOTIFICATION_WM_CLOSE_REQUEST` und bei Fokusverlust. Kein Autosave-Timer, kein Tick.
**Warum:** Der Spielstand ändert sich nur durch Aktionen und Lauf-Ergebnisse. Ein Timer hätte nichts zu speichern, was nicht schon gespeichert ist.

## Debug-Item-Geber (Phase 5, Beschluss 23)
**Referenz:** Rohstoffe für Schmelze und Schmiede kommen aus dem Bergbau, zum Testen beschleunigt durch `devToolsConfig.actionSpeedMultiplier`. Einen Item-Geber gibt es nicht.
**Hier:** Ein Debug-Item-Geber, nur wirksam bei `OS.is_debug_build()`, gibt Erze und Barren.
**Warum:** Ohne Bergbau gibt es vor dem Dungeon keine Rohstoffquelle, Schmelze und Schmiede wären sonst nicht testbar. Dev-Funktionen gehören nur in den Debug-Build (Regel 10).

## Delta in den Echtzeit-Läufen (Phase 7/8, Beschluss 24)
**Referenz:** `gameConfig.maxTickDeltaMs` (1000 ms) deckelt das Delta des Ticks im `gameStore`.
**Hier:** Dungeon und Boss-Kampf deckeln `delta` selbst auf `max_frame_delta_ms` aus der `GameConfig` (Startwert 1000, der Referenzwert). Der `GameState` hat keinen Tick.
**Warum:** Es gibt keinen Tick mehr, aber ein Ruckler oder ein gezogenes Fenster darf in einem Echtzeit-Lauf nicht als großer Zeitsprung gutgeschrieben werden.

## Skills, Items und Rezepte als typisierte Klassen (Phase 2)
**Referenz:** `SkillType` ist ein String-Union mit sechs Skills (dazu `GATHERING_SKILLS` und `RECIPE_SKILLS`). `ItemDef` ist eine Union mit `item_type`, `equipment_slot` und `shape` als Zeilenliste. `RecipeDef` hat `skill_type` und `action_duration_seconds`, `SmithingRecipeDef` ist eine eigene Form.
**Hier:** `Skills.SkillType` ist ein Enum mit `SMELTING` und `SMITHING` (`src/domain/skills.gd`, wie `Stats.StatKey`). `ItemDef` ist abstrakt, `StackableItemDef` (Erze, Barren) und `GridEquipmentItemDef` (Pflichtfelder `equipment_slot`, `shape`, `stats`) sind getrennte Klassen; `consumable` entfällt, weil es kein Verbrauchsgut gibt. `RecipeDef` ist abstrakt mit `SmeltingRecipeDef` (`output_quantity`) und `SmithingRecipeDef` (genau ein Stück); der Skill ergibt sich aus der Klasse, `action_duration_seconds` entfällt. Die Form ist ein `ItemShape` mit Zellen als `Vector2i` statt `GridCell`. Die Emoji-Icons aus `equipment.config.ts` werden nicht übernommen, das Item hat nur `icon_ref`; die Darstellung folgt in Phase 5.
**Warum:** Regel 4. Ein Rohstoff mit Slot, ein Schmelz-Rezept mit Skill „smithing" oder Ausrüstung ohne Form sind nicht darstellbar. Zwei Tests der Referenz entfallen dadurch als Laufzeittest: „rejects a resource item with an equipment_slot set" (ersetzt durch eine Strukturprüfung) und „rejects a non-recipe skill_type" (ersetzt durch eine Prüfung von `get_skill_type()`).

## Config-Validierung strenger als die Referenz (Phase 2)
**Referenz:** Nur die Schmiede-Rezepte werden auf fehlende Zutaten und auf ein `required_level` im Level-Bereich geprüft. Items brauchen nur eine ID und ein `icon_ref`.
**Hier:** `RecipeDef.validate()` verlangt für beide Rezeptarten mindestens eine Zutat und ein Level von mindestens 1, `GameContent.validate()` prüft für beide `required_level` gegen das Höchstlevel des Skills. Jedes Item braucht zusätzlich einen `display_name`.
**Warum:** Dieselben Invarianten für beide Rezeptarten, Regel 8. Alle Werte der Referenz erfüllen sie.

## Mengen-Inventar, Besitz-Zählung und Levelkurve (Phase 2)
**Referenz:** `adjustInventoryQuantity(inventory, itemId, delta, slotCap)` liest `ITEM_DEFS_BY_ID` per Import und schreibt bei einer unbekannten ID `console.error`. `countItemsInGrids(...grids)` nimmt beliebig viele Raster. `leveling.ts` hat eine `DEFAULT_CURVE` (99 Level) für jeden Skill ohne eigene Kurve, `xpForNextLevel` gibt auf dem Höchstlevel `null` zurück.
**Hier:** `InventoryStock.adjust_quantity(inventory, item_id, delta, game_content, slot_cap)` bekommt den Inhalt als Parameter und loggt nicht (der Aufrufer bekommt `false`). `OwnedItems.count_items_in_grids(active_grid, storage_grid)` nimmt die zwei Raster, die es gibt. `LevelCurve` ist eine Klasse mit Instanzmethoden; `default_curve()` bleibt nur als Vergleichswert für die Tests, jeder Skill hat seine Kurve in der `SkillConfig` (`GameContent.get_level_curve`). `xp_for_next_level` gibt `null` zurück (Rückgabetyp `Variant`).
**Warum:** Configs kommen als Parameter (Regel 5), die Domain loggt nicht (Regel 6).

## Kommentar zur Schmiede-Kurve ist veraltet (Phase 2)
**Referenz:** `smithing.config.ts` sagt, die Kurve entspreche „1:1 der bisherigen generischen 99-Level-Formelkurve". Die Werte (60, 120, 180, 500, 614, … 12 500) sind aber von Hand eingestellt und weichen davon ab. Nur die Schmelz-Kurve (50, 131, 232, …) ist die Formelkurve, bei Level 20 gekappt.
**Hier:** Die Config-Werte beider Skills werden 1:1 übernommen (Regel 11). Der Test „Kurve = Formelkurve" gilt nur für das Schmelzen.
**Warum:** Maßgeblich sind die Werte, nicht der Kommentar.

## Raster-Logik (Phase 3)
**Referenz:** `inventoryGrid.ts`: Prüfergebnis `GridCheck` als `{ ok } | { ok: false, code }`; die Form kommt über die Funktion `shapeOf` (`getItemShape` liest `ITEM_DEFS` per Import); die Raster heißen "active"/"storage" (Text), `GridLayouts`, `GridMove` und `GridMoveResult` sind Records; Rastergrößen und Starter-Items sind Konstanten; `addItemToGrid` gibt das neue Raster oder `null` (bei keinem Platz und bei fehlender Form); `validateInventoryGridConfig` wirft beim Start; `findFirstFit` ruft für jede Stelle `checkPlacement`.
**Hier:** `check_placement` und `validate_grid_layout` geben ein `Outcome` mit den `GRID_*`-Codes zurück (alle sechs 1:1, die Texte als Meldung). Die Form kommt als `Dictionary[String, ItemShape]` (Item-ID → Form, `GameContent.get_equipment_shapes_by_item_id()`); `plan_grid_move`, `repair_grid_layouts` und `build_starter_storage_grid` bekommen stattdessen den `GameContent`. Die Raster heißen `GridLayouts.GridName.ACTIVE`/`STORAGE`, Layout, Verschiebewunsch, Plan und Platzierung sind die Klassen `GridLayouts`, `GridMove`, `GridMovePlan` (Erfolg von `plan_grid_move`, mit dem neuen Layout) und `GridPlacement`. Größen und Starter-Items stehen in `InventoryGridConfig` (`Vector2i`, x = Spalten, y = Zeilen). `add_item_to_grid` gibt ein `Outcome` zurück: Erfolg ist ein `GridAddition` mit dem neuen Raster, Fehlschlag `GRID_UNKNOWN_ITEM` (keine Form) oder `GRID_NO_SPACE` (kein Platz); `GRID_NO_SPACE` steht in der Referenz nur in der Codeliste und in der Meldungstabelle und wird dort nirgends erzeugt. `validateInventoryGridConfig` (5 Tests) ist `GameContent.validate()` plus `GridEquipmentItemDef.validate()`: Starter-Items sind Ausrüstung, jede Form passt in ein leeres Raster; "ein Ausrüstungs-Item hat keine Form" meldet das Pflichtfeld `shape`. `find_first_fit` sammelt die belegten Zellen einmal statt `check_placement` je Stelle aufzurufen (gleiches Ergebnis, weniger Parsen).
**Warum:** Regel 4 (Enum statt Text, Pflichtfeld `shape`), 5 (Formen und Größen als Parameter, nichts wird geladen), 6 (Outcome statt `{ ok, code }`). Das billigere `find_first_fit` ist nötig, weil `ItemShape.get_cells()` die Zeilen bei jedem Aufruf neu liest; auf einem 12 x 12-Lager wären es sonst über 500 Prüfungen je Item.

## Drehtests der Referenz erkennen eine Spiegelung nicht (Phase 3)
**Referenz:** Die drei Tests zu `rotateShape` (Balken wird senkrecht, vier Drehungen ergeben die Ausgangsform, Zellenzahl bleibt) bestehen auch, wenn die Funktion x und y vertauscht statt zu drehen.
**Hier:** Zwei zusätzliche Tests rechnen die Drehung eines L von Hand nach (eine Vierteldrehung im Uhrzeigersinn: `["X.", "XX"]` wird `["XX", "X."]`, zwei Vierteldrehungen: `["XX", ".X"]`). Beim Testen mit einer vertauschten Implementierung werden beide rot.
**Warum:** Die Referenz-Tests sind die Spezifikation (Regel 11), aber diese Lücke hätte eine Spiegelung durchgelassen. Das Verhalten der Funktion ist unverändert.

## Reparatur: ein Item ohne Form blockiert die Items dahinter (Phase 3, Befund)
**Referenz:** `repairGridLayouts` prüft jedes Item der Reihe nach mit `checkPlacement` gegen die schon behaltenen. Ein behaltenes Item ohne Form (Config-Fehler, in der Referenz-Absicht "bleibt unverändert, statt zu verschwinden") lässt `checkPlacement` für alle folgenden Items mit `GRID_UNKNOWN_ITEM` scheitern. Sie gelten als verdrängt, und `relocate` findet auch keinen Platz, weil `findFirstFit` am selben Item scheitert.
**Hier:** 1:1 übernommen. Nachgeprüft mit einem Einmal-Skript: aktives Raster `[Item ohne Form, iron_hat (0,0), iron_hat (2,0)]` ergibt aktiv `[Item ohne Form]` und Lager `[iron_hat (0,0), iron_hat (2,0)]`, die beiden Helme verlieren also ihren Platz im aktiven Raster (kein Item geht verloren, die Positionen bleiben).
**Warum / offen:** Wahrscheinlich nicht gewollt, aber das Referenzverhalten. Es tritt nur auf, wenn ein Item ohne Form in einem Raster liegt, also ein Rohstoff oder eine aus der Config entfernte ID. Zwei Auswege standen zur Wahl: (a) `SaveData.from_dict` lehnt Items ohne Form im Raster ab, dann ist der Fall unerreichbar; (b) `repair_grid_layouts` ignoriert Items ohne Form beim Prüfen der anderen (eine Abweichung vom Referenzverhalten).
**Beschluss 28 (Phase 4b, Daniel): (a).** Die Reparatur bleibt 1:1 wie in der Referenz, ohne Abweichung. `SaveData.from_dict` lehnt Items ab, die in einem Raster nichts zu suchen haben: unbekannte Item-ID (`SAVE_UNKNOWN_ITEM`), Nicht-Ausrüstung (`SAVE_GRID_CONTAINS_NON_EQUIPMENT`) und Ausrüstung ohne gültige Form (`GRID_UNKNOWN_ITEM`). Danach ruft es `InventoryGrid.repair_grid_layouts` auf (in der Referenz `withRepairedGrids`), das nur noch Überlappungen und Positionen außerhalb des Rasters zu reparieren hat. Der beschriebene Fall (ein behaltenes Item ohne Form blockiert die Items dahinter) kann über eine Datei nicht mehr entstehen; im Code bleibt er für ein `GameContent` ohne `validate()` möglich, das in einem Release-Build nie vorkommt (Tests laden nur den geprüften Inhalt).

## Item-Upgrade (Phase 3)
**Referenz:** `ITEM_UPGRADE_DEFS` ist eine Liste von Objekten mit `bonusPercent` und `cost: RecipeInput[]` (15 Items, davon 10 Warlock-Teile); `validateItemUpgradesConfig` wirft beim Start; `planItemUpgrade` gibt `{ ok: true, … } | { ok: false, code, message }`; `applyItemUpgrade` gibt `Pick<State, "inventory" | "itemUpgrades">`; `getUpgradeBonusPercent` summiert mit `slice(0, level)`.
**Hier:** `ItemUpgradeConfig` → `ItemUpgradeDef` → `ItemUpgradeStepDef` als Resources (`item_upgrade_config.tres`, `bonus_percent` als `float`, `cost` als `Array[RecipeInput]`). Die Prüfung ist `validate()` jeder Ebene plus `GameContent.validate()` für die Verweise (Eintrag gehört zu einer Ausrüstung, Kosten-Item existiert, jede Ausrüstung hat einen Eintrag). `plan_item_upgrade` gibt ein `Outcome` zurück, Erfolg ist ein `ItemUpgradePlan`; die vier Codes `ITEM_UPGRADE_*` und die Meldungen sind 1:1. `apply_item_upgrade` gibt den ganzen neuen `ItemUpgradeState` zurück. `get_upgrade_bonus_percent` summiert mit `clampi(level, 0, steps.size())` statt `slice`: eine negative Stufe zählt 0 (in JavaScript würde `slice(0, -1)` alle Schritte bis auf den letzten summieren; negative Stufen kommen nicht vor). Der Teil "1,5" des Tests "rejects a cost quantity that is not a whole number above 0" entfällt, `quantity` ist ein `int`. `item_upgrade_config.tres` hatte in Phase 3 die fünf Kupferteile; die zehn Warlock-Einträge (je drei Schritte mit +5 %, Kosten in Eisenbarren) kamen mit den Boss-Items in Phase 4a im selben Commit dazu, sonst wäre `GameContent.validate()` wegen unbekannter Items rot gewesen. Seitdem hat die Config 15 Einträge.
**Warum:** Regel 4, 5, 6 und 8. Die Stärke fließt unverändert über `ActiveItem.upgrade_bonus_percent` und `StatCalculator.scale_item_stats` in die Charakterwerte (Regel 9); die Anbindung an `GameState` folgt in Phase 5.

## Schmelzen: Fehlercodes und Platz im Inventar (Phase 4a)
**Referenz:** Die Zeit-Engine (`resolveProcessing` in processing.ts) prüft nur Level und Material. Die Buchung (`adjustInventoryQuantity`) zieht die Zutaten ab und verwirft das Ergebnis eines neuen Items still, wenn die Kategorie schon 16 verschiedene Items hält. Fehlercodes gibt es für das Schmelzen nicht; die Schmiede hat `SMITHING_*`, `Eligibility` die `RECIPE_*`-Codes.
**Hier:** `SmeltingCraft.plan_smelting_craft` lehnt ab, wenn das Ergebnis nicht ins Inventar passt (`SMELTING_INVENTORY_FULL`), und es wird kein Material verbraucht. Geprüft wird nach dem Abziehen der Zutaten: Verbraucht das Schmelzen eine Zutat ganz, ist ihr Slot frei und das Ergebnis darf ihn belegen; bleibt ein Rest, zählt der Slot weiter. Das Ergebnis eines Items, das schon im Inventar liegt (auch mit Menge 0), passt immer. Fehlercodes: so wenige neue wie möglich. Level und Material melden `RECIPE_LEVEL_TOO_LOW` und `RECIPE_MISSING_MATERIALS` aus `Eligibility.get_recipe_blocker`; neu sind nur `SMELTING_UNKNOWN_RECIPE` (die Rezept-ID gehört zu keinem Schmelz-Rezept, auch nicht zu einem Schmiede-Rezept), `SMELTING_UNKNOWN_OUTPUT_ITEM` und `SMELTING_INVENTORY_FULL`. Ein Rezept, dessen Ergebnis-Item unbekannt ist (Config-Fehler, nach `GameContent.validate()` unmöglich), meldet `SMELTING_UNKNOWN_OUTPUT_ITEM` und loggt Rezept und Item mit `push_error`, damit es nicht als „Inventar voll" erscheint. (Beschluss 25: In 4a meldete dieser Fall noch `SMELTING_UNKNOWN_RECIPE`; ein eigener Code sagt dem Leser des Logs, ob die ID oder die Config falsch ist.) Der Plan enthält das fertig gebuchte Inventar (`SmeltingCraftPlan.inventory_after`), `apply_smelting_craft` kann das Ergebnis also nicht mehr verwerfen. Die Schmiede behält ihre `SMITHING_*`-Codes 1:1 (Regel 11).
**Warum:** Wer nach einem Klick Material verliert und nichts bekommt, hat einen Fehler vor sich, den die Referenz nur nicht sah, weil das Schmelzen im Hintergrund lief. Weniger neue Codes heißt: Die UI übersetzt `RECIPE_*` schon für beide Handwerke.

## GRID_NO_SPACE und GRID_UNKNOWN_ITEM an den Aufrufern (Phase 4a)
**Referenz:** `addItemToGrid` gibt bei „kein Platz" und bei „keine Form" dasselbe `null` zurück; `planSmithingCraft` macht daraus `SMITHING_STORAGE_FULL`, `planBossLootClaim` `BOSS_LOOT_NO_STORAGE_SPACE`, auch wenn in Wahrheit die Form fehlt.
**Hier:** `add_item_to_grid` bleibt mit `Outcome` (Phase 3). `InventoryGrid.add_item_with_full_failure` übersetzt `GRID_NO_SPACE` in den Code des Aufrufers (`plan_smithing_craft`: `SMITHING_STORAGE_FULL`, `plan_boss_loot_claim`: `BOSS_LOOT_NO_STORAGE_SPACE`). `GRID_UNKNOWN_ITEM` kann nach `GameContent.validate()` nicht auftreten (jede Ausrüstung hat eine gültige Form, Rezepte und Beute verweisen nur auf Ausrüstung): Es ist ein Daten- oder Programmierfehler, wird mit Item- und Instanz-ID per `push_error` geloggt und als `Outcome.failure(GRID_UNKNOWN_ITEM)` gemeldet, nicht als „Lager voll" verschluckt (Beschluss von Daniel zu den Fragen aus Phase 3).
**Warum:** Ein Spieler mit vollem Lager braucht eine andere Meldung als ein kaputtes Item. Das `push_error` in der Domain ist eine eng begrenzte Ausnahme zu „die Domain loggt nicht" (PATTERNS, Abschnitt 5): Es gibt an dieser Stelle keinen Aufrufer, der den Fall sonst bemerken würde.

## Boss-Beute als Config (Phase 4a)
**Referenz:** `BossLootDrop` (bossLoot.types.ts) enthält Item-Definition, Stat-Boni, Emoji-Icon, `legacyIds` und `dropChance` an einer Stelle; `bossLoot.ts` leitet daraus `BOSS_LOOT_ITEM_DEFS` (Item-Liste) und `BOSS_LOOT_EQUIPMENT_STATS_DEFS` (Stats) ab. `validateBossLootTables` wirft beim Start.
**Hier:** Die zehn Warlock-Teile sind normale `GridEquipmentItemDef`-Ressourcen (`src/config/items/warlock_*.tres`, Name, Art, Form, Stats 1:1, in `GameContent.items` und mit je einem Eintrag in der `ItemUpgradeConfig`). Die Beutetabelle (`BossLootTable` in `src/config/boss_loot/warlock_loot.tres`) enthält je Teil nur `item_id` und `drop_chance` (`BossLootDrop`), dazu `boss_id` und `offered_item_count`. Die Prüfung ist `BossLootTable.validate()` (eine Tabelle: Pflichtfelder, doppeltes Teil, `drop_chance` ≥ 0 und endlich, `offered_item_count` ≥ 1 und erfüllbar) plus `GameContent.validate()` (eindeutige `boss_id`, jedes Teil ist eine Ausrüstung aus `items` und steht nur in einer Tabelle). Nicht übernommen: `legacyIds` und `LEGACY_BOSS_LOOT_ITEM_IDS` (keine alten Spielstände, Regel 11) samt den zwei Tests „legacy id used by two items" und „legacy id that is also a current item id", das Emoji-Icon (wie bei den übrigen Items) und `BOSS_LOOT_ITEM_DEFS` (die Items stehen direkt in `GameContent`). Der Test „jedes Boss-Item steht in ITEM_DEFS und hat Stat-Werte" ist die Verweisprüfung in `GameContent` plus das Pflichtfeld `stats`.
**Warum:** Regel 4 und 8: Ein Item gibt es einmal (Stats, Upgrade, Form), die Beute verweist nur darauf. Dass in der Referenz alles an einer Stelle stand, war nötig, weil `items.config.ts` und `equipment.config.ts` sonst getrennte Listen gewesen wären; hier gibt es nur noch `GameContent.items`.

## Instanz-ID der Boss-Beute (Phase 4b, Beschluss 27)
**Referenz:** Die Edge Function claim-boss-loot vergibt `boss-loot-${crypto.randomUUID()}` und übergibt sie als Parameter an `planBossLootClaim(storageGrid, bossId, itemId, instanceId)`.
**Hier:** `SaveData` hat einen Zähler `boss_loot_claim_count` (≥ 0). `BossLootClaim.plan_boss_loot_claim(state, boss_id, item_id, game_content)` bildet die ID `boss-loot-<Zähler>` und legt sie in den Plan (`BossLootClaimPlan.instance_id`), `apply_boss_loot_claim` erhöht den Zähler; ein abgelehnter Claim verbraucht keine ID. Der Zustand dafür ist `BossLootClaimState` (Lager + Zähler). Die Signatur hat keinen `instance_id`-Parameter mehr. Die gefertigten Stücke der Schmiede behalten `crafted-<equipment_crafted_count>`; die beiden Präfixe sind getrennt, `crafted-3` und `boss-loot-3` kollidieren nicht. `SaveData.from_dict` lehnt eine ID mit einem der beiden Präfixe ab, deren Nummer den Zähler schon erreicht hat (sonst kollidierte der nächste Fund).
**Warum:** Es gibt lokal keinen Server und keine UUID-Quelle in der Domain (Regel 5: kein `randf()`, keine Zeit), und ein Zähler ist wie bei `crafted-<n>` deterministisch und testbar. **Später:** Kommt eine dritte Quelle für Ausrüstungs-Instanzen dazu, wird auf einen gemeinsamen Zähler umgestellt, statt pro Quelle einen weiteren Zähler und ein weiteres Präfix in `SaveData` zu führen.

## Spielstand: Schema 1, Prüfung beim Laden und lokale Datei (Phase 4b)
**Referenz:** Der Spielstand ist `CharacterSaveData` (Schema v5) als JSON in der Supabase-Tabelle `character_saves`. `migrateCharacterSaveData` bringt alte Schemas hoch und vertraut sonst dem Dokument; nur der Server (`save-character`, `validatePatch`) prüft einen Patch gegen den gespeicherten Stand. Boss-Versuche und -Siege stehen in einer eigenen Server-Tabelle, die Instanz-IDs der Boss-Beute vergibt die Edge Function.
**Hier:** `SaveData` Schema-Version 1 (`skills` für Schmelzen und Schmieden, `inventory`, `active_grid`, `storage_grid`, `account_stats`, `item_upgrades`, `boss_records`, `boss_loot_claim_count`), JSON-Datei `user://savegame.json` über `LocalFileSaveRepository`. Das Dokument hat snake_case-Schlüssel; `to_dict` und `from_dict` sind die einzige Dictionary-Grenze. Keine Migrationen, keine Legacy-Item-IDs (Regel 11). Was das Laden anders macht als die Referenz:
- **Streng:** `SaveDictReader` verlangt genau die Felder des Schemas (ein fehlendes oder unbekanntes Feld ist `SAVE_INVALID_STRUCTURE`, ein Feld aus einem alten Schema würde beim nächsten Speichern still verschwinden) und ganze Zahlen (JSON liefert in Godot nur `float`; 3.0 gilt als 3, 1.5 und alles ab 2 hoch 53 nicht). Die Version wird zuerst geprüft (`UNKNOWN_SAVE_SCHEMA_VERSION`, auch bei fehlendem Feld).
- **Die Datei für sich allein:** `SaveContentCheck` prüft Level ≤ Höchstlevel der `SkillConfig`, Inventar (bekannte Items, keine Ausrüstung, keine negative Menge, Deckel je Kategorie), Raster (bekannte Items, nur Ausrüstung mit gültiger Form, Instanz-IDs über beide Raster eindeutig), Upgrades (Stufe ≥ 0, nur für Instanzen im Raster, höchstens so viele Stufen wie Schritte). Es gibt keinen früheren Stand, daher fallen alle „sinkt nie"-Prüfungen weg (siehe „Plausibilitätsprüfungen", Beschluss 7). Die Level-XP-Zuordnung (passt das Level zur XP?) wird nicht geprüft, wie in der Referenz.
- **Instanz-IDs gegen die Zähler (Beschluss 27):** `crafted-N` nur mit N < `equipment_crafted_count`, `boss-loot-N` nur mit N < `boss_loot_claim_count`, jeweils als Zahl ohne Vorzeichen und ohne führende Nullen; andere Präfixe (die der Starter-Items, `starter-<n>-<item>`) sind ausgenommen. Sonst vergäbe der nächste Fund eine ID, die schon im Raster liegt.
- **Boss-Zähler:** `boss_records` prüft nur `attempts` ≥ `wins` ≥ 0 (`SAVE_INVALID_BOSS_RECORDS`). Eine `boss_id` ohne Beutetabelle bleibt erlaubt: Fiele ein Boss später aus der Config, ginge sonst der ganze Spielstand verloren.
- **Reparatur nach der Prüfung:** `InventoryGrid.repair_grid_layouts` (in der Referenz `withRepairedGrids`) rückt Items, die nach einer Formänderung überlappen oder über den Rand ragen, an die erste freie Stelle; es geht kein Item verloren, Instanz-IDs und Upgrade-Stufen bleiben (Beschluss 28).
- **Datei:** Atomar geschrieben (erst `<Pfad>.tmp`, dann umbenennen; ein Fehler lässt den alten Spielstand unverändert). Godots `rename` ersetzt die Zieldatei; **unter Windows geschieht das durch Entfernen und Verschieben**, ein Absturz genau dazwischen lässt nur die vollständige `.tmp` zurück. **Beschluss 30 (Phase 5a): Das Laden stellt daraus wieder her**, aber nur, wenn die Hauptdatei fehlt und die `.tmp` die volle Prüfung von `SaveData.from_dict` besteht; existiert die Hauptdatei, wird die `.tmp` ignoriert (auch bei einer beschädigten Hauptdatei, die `.tmp` repariert sie nicht), und ist die `.tmp` bei fehlender Hauptdatei ungültig (Absturz beim allerersten Speichern, halb geschrieben), ist es ein neuer Charakter. Das Laden schreibt dabei nie: die `.tmp` bleibt liegen, bis das nächste Speichern sie ersetzt. Eine fehlende Datei ist ein neuer Charakter (`LoadedSave.is_new_character`, `SaveData.create_new` mit den Starter-Items), eine beschädigte Datei `SAVE_FILE_CORRUPT` und eine nicht lesbare `SAVE_READ_FAILED`; **eine beschädigte Datei wird nie überschrieben oder gelöscht**, was der Aufrufer damit macht, entscheidet Phase 5. Das Dokument ist eingerückt und mit sortierten Schlüsseln lesbar; Fließkommazahlen (Schaden) werden mit voller Genauigkeit geschrieben (`JSON.stringify(…, full_precision = true)`), sonst ginge z. B. 0.1 + 0.2 als 0.3 zurück.
**Warum:** Lokal gibt es weder Server noch Client, dem zu misstrauen wäre (Beschluss 7), aber eine Datei kann beschädigt oder von Hand bearbeitet sein, und `create`-Funktionen mit `assert` dürfen nie einen ungültigen Wert bekommen (Regel 4). Ein Fehler beim Laden ist ein `Outcome` mit stabilem Code, nie ein Absturz (Regel 6).

## Zufall mit RandomNumberGenerator (Phase 4a)
**Referenz:** `rollBossLootOffer(lootTable, random)` bekommt `random: () => number` (Zahlen in [0, 1)); die Tests geben Zahlenfolgen vor (`randomSequence(0.05, 0.99)`).
**Hier:** `BossLoot.roll_boss_loot_offer(loot_table, rng)` bekommt einen `RandomNumberGenerator`, jedes gezogene Item verbraucht genau einen Wurf (`randf()`, Werte in [0, 1], der obere Rand fällt wie in der Referenz auf das letzte Item). Eine Zahlenfolge lässt sich einem `RandomNumberGenerator` nicht vorgeben; die Tests nutzen deshalb feste Seeds, deren erste Würfe mit einem Einmal-Skript abgelesen sind (die erwarteten Ergebnisse sind von Hand aus den Gewichten gerechnet, im Kopf der Testdatei), und prüfen die exakten Gewichtsgrenzen („0,10 liegt schon in b") direkt an `pick_weighted_index`.
**Warum:** Regel 5 und der Beschluss zu Würfen: nur mit übergebenem Generator, Tests mit festem Seed.

## Account-Stats, Ereignisse, Skill-Stand und Herstell-Zustand (Phase 4a)
**Referenz:** `CharacterSaveAccountStats`, `ResolveEvent` und `Record<SkillType, { level, xp }>` sind Records bzw. Dictionaries; `SmithingCraftState` ist ein `Pick<ProgressionState, ...>`; die Ergebnisse sind `{ ok: true, … } | { ok: false, code, message }`.
**Hier:** `AccountStats` (mit `CombatRunTotals` als Beitrag eines Laufs), `GameEvent` (Enum `Kind` mit `CRAFTED` und `LEVEL_UP`, Texte 1:1 aus der Referenz: „+1x iron_hat (+30 XP)", „smithing ist jetzt Level 2!"), `SkillProgress`/`SkillSet` (ein Feld je Skill) und `CraftingState`/`CraftResult` sind typisierte Klassen; Pläne sind Unterklassen von `Outcome` (`SmithingCraftPlan`, `SmeltingCraftPlan`, `BossLootClaimPlan`). Die Zähler und der Skill-Stand prüfen ihre Werte in `create` mit `assert` (Programmierfehler); ungültige Dateien lehnt in 4b die Strukturprüfung von `SaveData.from_dict` vorher ab. `findAccountStatsPatchViolation` mit seinen vier Codes entfällt (Beschluss 7, oben).
**Warum:** Regel 4 bis 6. `ProgressionState` gehörte zum Tick und entfällt.

## Dungeon-Beute (Phase 4a)
**Referenz:** `applyDungeonLoot(state, loot)` bucht über die 16-Slot-Regel, zählt gebuchte Ressourcen in `accountResourceTotals` und loggt unbekannte IDs über `console.error` in `adjustInventoryQuantity`.
**Hier:** `DungeonLoot.apply_dungeon_loot(inventory, loot, game_content)` bucht dasselbe, ohne `accountResourceTotals`. Die unbekannte ID meldet die Funktion selbst per `push_error` (die Domain-Funktion `InventoryStock.adjust_quantity` loggt nicht, Phase 2). Die Reihenfolge der Beute entscheidet, welches neue Item noch einen Slot bekommt. Beute eines neuen Items bei voller Kategorie verfiele wie in der Referenz still; **Beschluss 26** macht den Fall unmöglich, statt ihn zu melden: `GameContent.validate()` lehnt Inhalt ab, in dem es je Inventar-Kategorie mehr verschiedene Stackable-Items gibt als `INVENTORY_SLOT_CAP` (16, Ausrüstung zählt nicht). Mit gültigem Inhalt passt jedes Item, das es gibt, immer ins Inventar (Test: alle anderen Items gehalten, das letzte passt trotzdem). `apply_dungeon_loot` und `InventoryStock` behalten die Slot-Regel als Sicherung; die Tests dafür nutzen absichtlich ungültigen Inhalt mit mehr als 16 Rohstoffen (`SmeltingFixture`). Folge: `SMELTING_INVENTORY_FULL` kann mit gültigem Inhalt nicht mehr auftreten.
**Warum:** Beschluss 19 (kein `accountResourceTotals`); das stille Verfallen ist Referenzverhalten, und anders als beim Schmelzen geht dabei kein Material verloren.

## Werkzeug und Projekteinstellungen (Phase 0)

Das sind keine Abweichungen im Spielverhalten, aber Festlegungen und Eigenheiten, die man später sonst suchen würde.

- **gdformat schreibt unter Windows CRLF.** Formatiert `gdformat` eine Datei um, steht danach CRLF im Arbeitsverzeichnis, obwohl `.editorconfig` LF verlangt. Im Repository landet trotzdem LF, weil `.gitattributes` `* text=auto eol=lf` setzt. Git meldet dabei einmalig „CRLF will be replaced by LF". Die Meldung ist harmlos. Eine Datei, die `gdformat` nicht ändert, bleibt unverändert.
- **gdtoolkit 4.5.0 versteht die Godot-4.7-Syntax, die wir bisher nutzen.** Geprüft am Smoke-Test (Phase 0, inzwischen entfernt): `Dictionary[String, int]` wird von `gdformat` und `gdlint` geparst. Die Phase-1-Klassen bestätigen es (`Dictionary[String, StatBlock]`, `Dictionary[Stats.StatKey, float]`-Literale, Sonderzeichen in Strings). Sollte ein späteres Skript eine Syntax enthalten, die sie nicht lesen, wird es nicht verbogen, sondern hier eingetragen (Regel in `CLAUDE.md`).
- **GUT ist auf 9.7.1 gepinnt** (`addons/gut`, Tag `v9.7.1` von github.com/bitwes/Gut; Stand 2026-10-04). Phase 0 bis 3 liefen mit 9.6.1, das bei jedem Testlauf „may not be compatible with Godot 4.7.2" meldete. Das Update (eigener Commit, Regel 7) tauschte nur `addons/gut`: 322 Tests wie vorher, die Warnung ist weg. Ein weiteres Update ist wieder eine eigene Änderung.
- **`.gitignore`:** Zusätzlich zu `.godot/` und `/android/` sind `*.translation` und `export_credentials.cfg` ausgeschlossen. `export_presets.cfg` bleibt bewusst versioniert, weil Phase 10 ein Windows-Export-Preset braucht und die Datei keine Zugangsdaten enthält (die stehen in `export_credentials.cfg`).
- **Renderer `gl_compatibility`** für das reine 2D-Spiel (größte Hardware-Reichweite). In Phase 9 neu bewerten.
- **Aus der alten `project.godot` nicht übernommen:** die 3D-Physik-Einstellung (Jolt) und der D3D12-Treiber. Beides ist für ein reines 2D-Spiel mit `gl_compatibility` ohne Wirkung. Das Icon (`icon.svg`) bleibt.
- **`godot --path .` startet noch nicht.** Es gibt bis Phase 5 keine Hauptszene, Godot beendet sich mit „no main scene defined". Geprüft wird bis dahin mit `--import` und `tools/check.ps1`.
- **Altbestand `scenes/` und `scripts/`:** `scenes/main.tscn` und `scripts/player.gd` stammten aus dem Vorgänger-Projekt „Neues Spiel" (ein Quadrat mit Pfeiltasten-Steuerung) und gehörten nicht zur Zielstruktur. Sie wurden nach der Abnahme von Phase 0 gelöscht, ebenso die unversionierten Asset-Kopien unter `assets/` (nur `.gitkeep` bleibt). Assets werden pro Phase kopiert, siehe `docs/asset-lizenzen.md`.

## Spielname (Phase 0)

**Referenz:** Das Spiel heißt TheIdle.
**Hier:** Das Spiel heißt TheEndboss (`config/name` in `project.godot`, bestimmt den Fenstertitel). Das Referenzprojekt behält seinen Namen, alle Verweise darauf bleiben unverändert.
**Warum:** Neuer Spielname. Der `user://`-Pfad ändert sich entsprechend (`%APPDATA%\Godot\app_userdata\TheEndboss`); Spielstände unter dem alten Namen gibt es noch nicht.
