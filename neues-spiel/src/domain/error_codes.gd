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

# Item-Upgrade (itemUpgrade.ts)
const ITEM_UPGRADE_UNKNOWN_INSTANCE: String = "ITEM_UPGRADE_UNKNOWN_INSTANCE"
const ITEM_UPGRADE_NOT_UPGRADABLE: String = "ITEM_UPGRADE_NOT_UPGRADABLE"
const ITEM_UPGRADE_MAX_LEVEL: String = "ITEM_UPGRADE_MAX_LEVEL"
const ITEM_UPGRADE_MISSING_MATERIALS: String = "ITEM_UPGRADE_MISSING_MATERIALS"
