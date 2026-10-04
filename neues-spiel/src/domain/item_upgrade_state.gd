class_name ItemUpgradeState
extends RefCounted
## Der Teil des Spielstands, den Verbessern liest und schreibt (ItemUpgradeState in itemUpgrade.ts:
## `Pick<CharacterSaveData, "inventory" | "activeGrid" | "storageGrid" | "itemUpgrades">`). Die
## Funktionen in `ItemUpgrade` verändern ihn nie, `apply_item_upgrade` gibt einen neuen zurück.

## Menge je Item-ID im Mengen-Inventar (Ressourcen und Barren).
var inventory: Dictionary[String, int] = {}
## Items im aktiven Raster.
var active_grid: Array[GridItemEntry] = []
## Items im Lager.
var storage_grid: Array[GridItemEntry] = []
## Stufe je Item-Instanz (Instanz-ID -> Stufe). Eine fehlende Instanz hat Stufe 0.
var item_upgrades: Dictionary[String, int] = {}


static func create(
	quantities: Dictionary[String, int],
	active_entries: Array[GridItemEntry],
	storage_entries: Array[GridItemEntry],
	levels_by_instance_id: Dictionary[String, int]
) -> ItemUpgradeState:
	var state := ItemUpgradeState.new()
	state.inventory = quantities
	state.active_grid = active_entries
	state.storage_grid = storage_entries
	state.item_upgrades = levels_by_instance_id
	return state
