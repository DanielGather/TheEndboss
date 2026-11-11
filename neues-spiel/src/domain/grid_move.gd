class_name GridMove
extends RefCounted
## Ein Verschiebewunsch (GridMove in inventoryGrid.ts): welche Instanz in welches Raster (oder in
## das Innenraster welcher Tasche) an welche Lage soll. Gültig oder nicht entscheidet
## `InventoryGrid.plan_grid_move`.

## Instanz-ID des Items, das verschoben wird (siehe `GridItemEntry.instance_id`).
var instance_id: String
## Das Raster, in das das Item soll (auch das Raster, in dem es schon liegt). Gilt nur, wenn
## `target_bag_id` leer ist.
var target_grid: GridLayouts.GridName
## Die Instanz-ID der Tasche, in deren Innenraster das Item soll; leer = eines der zwei Raster.
var target_bag_id: String = ""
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


## Ein Verschiebewunsch in das Innenraster dieser Tasche.
static func create_in_bag(
	moved_instance_id: String, bag_instance_id: String, target_placement: GridPlacement
) -> GridMove:
	assert(not bag_instance_id.is_empty(), "Eine Tasche braucht ihre Instanz-ID.")
	var move := GridMove.create(moved_instance_id, GridLayouts.GridName.STORAGE, target_placement)
	move.target_bag_id = bag_instance_id
	return move


## Der Name des Containers, in den das Item soll (`ContainerIds`).
func get_target_container_id() -> String:
	if not target_bag_id.is_empty():
		return target_bag_id
	return ContainerIds.of_grid(target_grid)
