class_name GridAddition
extends Outcome
## Erfolg von `InventoryGrid.add_item_to_grid`: das Raster mit dem neuen Item am Ende. Das
## ursprüngliche Raster bleibt unverändert; die `GridItemEntry`-Objekte werden nie verändert und
## dürfen deshalb in beiden Listen stehen.

## Alle Einträge des neuen Rasters, das neue Item zuletzt.
var entries: Array[GridItemEntry] = []


func _init() -> void:
	super(true, "", "")


static func create(grid_entries: Array[GridItemEntry]) -> GridAddition:
	var addition := GridAddition.new()
	addition.entries = grid_entries
	return addition
