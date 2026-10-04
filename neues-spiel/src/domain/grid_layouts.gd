class_name GridLayouts
extends RefCounted
## Die beiden Raster des Ausrüstungs-Inventars (GridLayouts in inventoryGrid.ts): das aktive Raster,
## dessen Items für die Charakterwerte zählen, und das Lager als Reserve. Die Rastergrößen stehen
## in der `InventoryGridConfig`.
##
## Wie die `GridItemEntry`-Objekte wird auch ein `GridLayouts` nie verändert: `InventoryGrid` gibt
## bei einer Änderung ein neues zurück (`with_grid`), die Listen werden nicht kopiert.

## Die zwei Raster. Das Enum ersetzt die Texte "active" und "storage" der Referenz (Regel 4).
enum GridName {
	ACTIVE,
	STORAGE,
}

## Items im aktiven Raster (zählen für die Charakterwerte).
var active_grid: Array[GridItemEntry] = []
## Items im Lager (zählen nicht).
var storage_grid: Array[GridItemEntry] = []


static func create(
	active_entries: Array[GridItemEntry], storage_entries: Array[GridItemEntry]
) -> GridLayouts:
	var layouts := GridLayouts.new()
	layouts.active_grid = active_entries
	layouts.storage_grid = storage_entries
	return layouts


## Die Einträge des Rasters mit diesem Namen.
func get_grid(grid_name: GridName) -> Array[GridItemEntry]:
	var grid_entries: Array[GridItemEntry] = []
	match grid_name:
		GridName.ACTIVE:
			grid_entries = active_grid
		GridName.STORAGE:
			grid_entries = storage_grid
		_:
			assert(false, "Unbekanntes Raster: %d" % grid_name)
	return grid_entries


## Neue Layouts, in denen das Raster `grid_name` durch `new_entries` ersetzt ist. Das andere Raster
## ist dieselbe Liste wie hier.
func with_grid(grid_name: GridName, new_entries: Array[GridItemEntry]) -> GridLayouts:
	if grid_name == GridName.ACTIVE:
		return GridLayouts.create(new_entries, storage_grid)
	return GridLayouts.create(active_grid, new_entries)
