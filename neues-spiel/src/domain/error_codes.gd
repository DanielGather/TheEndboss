class_name ErrorCodes
extends RefCounted
## Alle Fehlercodes an einer Stelle (Regel 6). Der Wert ist immer gleich dem Namen, damit der
## Code im Log und im Spielstand stabil bleibt. Codes aus dem Referenzprojekt (TheIdle) werden
## 1:1 übernommen. Ein neuer Code kommt in der Phase dazu, die ihn zum ersten Mal erzeugt.

# Rezepte (eligibility.ts)
const RECIPE_LEVEL_TOO_LOW: String = "RECIPE_LEVEL_TOO_LOW"
const RECIPE_MISSING_MATERIALS: String = "RECIPE_MISSING_MATERIALS"

# Raster (inventoryGrid.ts)
const GRID_ITEM_NOT_FOUND: String = "GRID_ITEM_NOT_FOUND"
const GRID_OUT_OF_BOUNDS: String = "GRID_OUT_OF_BOUNDS"
const GRID_OVERLAP: String = "GRID_OVERLAP"
const GRID_NO_SPACE: String = "GRID_NO_SPACE"
const GRID_UNKNOWN_ITEM: String = "GRID_UNKNOWN_ITEM"
const GRID_DUPLICATE_INSTANCE: String = "GRID_DUPLICATE_INSTANCE"

# Schmieden (smithingCraft.ts)
const SMITHING_UNKNOWN_RECIPE: String = "SMITHING_UNKNOWN_RECIPE"
const SMITHING_LEVEL_TOO_LOW: String = "SMITHING_LEVEL_TOO_LOW"
const SMITHING_MISSING_MATERIALS: String = "SMITHING_MISSING_MATERIALS"
const SMITHING_STORAGE_FULL: String = "SMITHING_STORAGE_FULL"

# Boss-Beute abholen (bossLootClaim.ts)
const BOSS_LOOT_UNKNOWN_BOSS: String = "BOSS_LOOT_UNKNOWN_BOSS"
const BOSS_LOOT_ITEM_NOT_DROPPABLE: String = "BOSS_LOOT_ITEM_NOT_DROPPABLE"
const BOSS_LOOT_NO_STORAGE_SPACE: String = "BOSS_LOOT_NO_STORAGE_SPACE"

# Boss-Ergebnis buchen (neu: in TheIdle schreibt der Server es, reportBossEncounterResult)
const BOSS_RESULT_UNKNOWN_BOSS: String = "BOSS_RESULT_UNKNOWN_BOSS"

# Schmelzen (neu: in TheIdle schmilzt die Zeit-Engine, processing.ts). Level und Material nutzen
# RECIPE_LEVEL_TOO_LOW und RECIPE_MISSING_MATERIALS.
const SMELTING_UNKNOWN_RECIPE: String = "SMELTING_UNKNOWN_RECIPE"
const SMELTING_UNKNOWN_OUTPUT_ITEM: String = "SMELTING_UNKNOWN_OUTPUT_ITEM"
const SMELTING_INVENTORY_FULL: String = "SMELTING_INVENTORY_FULL"

# Spielstand lesen (SaveData.from_dict). Die Codes der Referenz (save-character, characterSave.ts)
# gelten hier mit gleicher Bedeutung; neu sind die, die dort nur ein Typ ausdrückt.
const UNKNOWN_SAVE_SCHEMA_VERSION: String = "UNKNOWN_SAVE_SCHEMA_VERSION"
const SAVE_INVALID_STRUCTURE: String = "SAVE_INVALID_STRUCTURE"
const SAVE_INVALID_SKILL: String = "SAVE_INVALID_SKILL"
const SAVE_INVALID_ACCOUNT_STATS: String = "SAVE_INVALID_ACCOUNT_STATS"
const SAVE_INVALID_BOSS_RECORDS: String = "SAVE_INVALID_BOSS_RECORDS"
const SAVE_INVALID_BOSS_LOOT_CLAIM_COUNT: String = "SAVE_INVALID_BOSS_LOOT_CLAIM_COUNT"
const SAVE_INVALID_DUNGEON_PROGRESS: String = "SAVE_INVALID_DUNGEON_PROGRESS"
const SAVE_UNKNOWN_ITEM: String = "SAVE_UNKNOWN_ITEM"
const SAVE_NEGATIVE_QUANTITY: String = "SAVE_NEGATIVE_QUANTITY"
const SAVE_INVENTORY_CONTAINS_EQUIPMENT: String = "SAVE_INVENTORY_CONTAINS_EQUIPMENT"
const SAVE_INVENTORY_CAP_EXCEEDED: String = "SAVE_INVENTORY_CAP_EXCEEDED"
const SAVE_GRID_CONTAINS_NON_EQUIPMENT: String = "SAVE_GRID_CONTAINS_NON_EQUIPMENT"
const SAVE_INSTANCE_ID_NOT_ISSUED: String = "SAVE_INSTANCE_ID_NOT_ISSUED"
const SAVE_INVALID_ITEM_UPGRADES: String = "SAVE_INVALID_ITEM_UPGRADES"
const SAVE_ITEM_UPGRADES_UNKNOWN_INSTANCE: String = "SAVE_ITEM_UPGRADES_UNKNOWN_INSTANCE"
const SAVE_ITEM_UPGRADE_LEVEL_TOO_HIGH: String = "SAVE_ITEM_UPGRADE_LEVEL_TOO_HIGH"

# Spielstand-Datei (neu: in TheIdle speichert Supabase, hier LocalFileSaveRepository)
const BALANCING_EXPORT_FAILED: String = "BALANCING_EXPORT_FAILED"
const SUPABASE_NOT_CONNECTED: String = "SUPABASE_NOT_CONNECTED"
const SAVE_FILE_CORRUPT: String = "SAVE_FILE_CORRUPT"
const SAVE_READ_FAILED: String = "SAVE_READ_FAILED"
const SAVE_WRITE_FAILED: String = "SAVE_WRITE_FAILED"
const SAVE_NO_LOAD_FAILURE: String = "SAVE_NO_LOAD_FAILURE"

# Patchnotes (neu: Versionsvergleich und Einstellungsdatei)
const INVALID_GAME_VERSION: String = "INVALID_GAME_VERSION"
const SETTINGS_WRITE_FAILED: String = "SETTINGS_WRITE_FAILED"

# Spielzustand (GameState). In TheIdle hat jede Aktion ihren eigenen "kein Charakter"-Code
# (SMITHING_NO_CHARACTER, ITEM_UPGRADE_NO_CHARACTER, BOSS_LOOT_NO_CHARACTER); hier gibt es einen.
const GAME_STATE_NOT_LOADED: String = "GAME_STATE_NOT_LOADED"

# Level-up im Dungeon (neu, Upgrade-System)
const UPGRADE_UNKNOWN: String = "UPGRADE_UNKNOWN"

# Item-Upgrade (itemUpgrade.ts)
const ITEM_UPGRADE_UNKNOWN_INSTANCE: String = "ITEM_UPGRADE_UNKNOWN_INSTANCE"
const ITEM_UPGRADE_NOT_UPGRADABLE: String = "ITEM_UPGRADE_NOT_UPGRADABLE"
const ITEM_UPGRADE_MAX_LEVEL: String = "ITEM_UPGRADE_MAX_LEVEL"
const ITEM_UPGRADE_MISSING_MATERIALS: String = "ITEM_UPGRADE_MISSING_MATERIALS"
