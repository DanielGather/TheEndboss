class_name GridMove
extends RefCounted
## Ein Verschiebewunsch (GridMove in inventoryGrid.ts): welche Instanz in welches Raster an welche
## Lage soll. Gültig oder nicht entscheidet `InventoryGrid.plan_grid_move`.

## Instanz-ID des Items, das verschoben wird (siehe `GridItemEntry.instance_id`).
var instance_id: String
## Das Raster, in das das Item soll (auch das Raster, in dem es schon liegt).
var target_grid: GridLayouts.GridName
## Wohin und wie gedreht: obere linke Ecke der (gedrehten) Form und Drehung.
var placement: GridPlacement


static func create(
	moved_instance_id: String, grid_name: GridLayouts.GridName, target_placement: GridPlacement
) -> GridMove:
	var move := GridMove.new()
	move.instance_id = moved_instance_id
	move.target_grid = grid_name
	move.placement = target_placement
	return move
