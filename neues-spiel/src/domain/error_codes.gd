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

# Item-Upgrade (itemUpgrade.ts)
const ITEM_UPGRADE_UNKNOWN_INSTANCE: String = "ITEM_UPGRADE_UNKNOWN_INSTANCE"
const ITEM_UPGRADE_NOT_UPGRADABLE: String = "ITEM_UPGRADE_NOT_UPGRADABLE"
const ITEM_UPGRADE_MAX_LEVEL: String = "ITEM_UPGRADE_MAX_LEVEL"
const ITEM_UPGRADE_MISSING_MATERIALS: String = "ITEM_UPGRADE_MISSING_MATERIALS"
