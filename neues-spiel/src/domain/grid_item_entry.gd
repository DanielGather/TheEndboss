class_name GridItemEntry
extends RefCounted
## Eine Item-Instanz in einem Raster (GridItemEntry in inventoryGrid.ts): welches Item, wo und wie
## gedreht. Dasselbe Item darf mehrfach vorkommen, jede Instanz hat ihre eigene ID (z. B.
## "crafted-3"). Ob eine Instanz im aktiven Raster oder im Lager liegt, sagt die Liste, in der sie
## steht. Die Form ist gedreht und, wenn `is_mirrored`, vorher gespiegelt (`ShapeUtil`).

## Eindeutige ID dieser Instanz, auch im Spielstand gespeichert.
var instance_id: String
## ID des Items (siehe `ItemDef.id`).
var item_id: String
## Spalte der oberen linken Ecke der (gedrehten) Form.
var column: int
## Zeile der oberen linken Ecke der (gedrehten) Form.
var row: int
## Drehung in Vierteldrehungen im Uhrzeigersinn, 0 bis 3.
var rotation_quarter_turns: int
## Ist die Form gespiegelt (links und rechts vertauscht, vor dem Drehen)?
var is_mirrored: bool
## Wie viele Stück dieser Instanz ein Stapel (Material) hält; 1 bei allem, was nicht stapelt.
var count: int


static func create(
	instance: String,
	item: String,
	grid_column: int,
	grid_row: int,
	quarter_turns: int,
	mirrored: bool = false,
	stack_count: int = 1
) -> GridItemEntry:
	assert(
		quarter_turns >= 0 and quarter_turns <= 3, "Drehung muss 0 bis 3 sein: %d" % quarter_turns
	)
	assert(stack_count >= 1, "Ein Eintrag hält mindestens ein Stück: %d" % stack_count)
	var entry := GridItemEntry.new()
	entry.instance_id = instance
	entry.item_id = item
	entry.column = grid_column
	entry.row = grid_row
	entry.rotation_quarter_turns = quarter_turns
	entry.is_mirrored = mirrored
	entry.count = stack_count
	return entry


## Position als Vektor (x = Spalte, y = Zeile).
func get_position() -> Vector2i:
	return Vector2i(column, row)


## Die Lage dieser Instanz ohne die IDs (Spalte, Zeile, Drehung, Spiegelung).
func get_placement() -> GridPlacement:
	return GridPlacement.create(column, row, rotation_quarter_turns, is_mirrored)


## Dieselbe Instanz mit einer anderen Stückzahl.
func with_count(new_count: int) -> GridItemEntry:
	return GridItemEntry.create(
		instance_id, item_id, column, row, rotation_quarter_turns, is_mirrored, new_count
	)


## Dieselbe Instanz (ID, Item, Stückzahl) an einer anderen Stelle.
func with_placement(new_placement: GridPlacement) -> GridItemEntry:
	return GridItemEntry.create(
		instance_id,
		item_id,
		new_placement.column,
		new_placement.row,
		new_placement.rotation_quarter_turns,
		new_placement.is_mirrored,
		count
	)
