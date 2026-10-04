class_name GridFixture
extends RefCounted
## Test-Hilfe für die Raster-Tests: die drei Formen der Referenz-Tests (square, bar, corner), kurze
## Konstruktoren für Einträge und Platzierungen und eine Textform für ganze Raster, damit ein Test
## ein Layout in einem assert_eq prüft. "a:square@0,0/0" heißt: Instanz a, Item square, Spalte 0,
## Zeile 0, Drehung 0.

const SMALL_GRID: Vector2i = Vector2i(3, 3)


## square = 2 x 2, bar = 3 in einer Reihe, corner = L aus 3 Zellen (TEST_SHAPES in der Referenz).
static func shapes() -> Dictionary[String, ItemShape]:
	var shape_by_item_id: Dictionary[String, ItemShape] = {
		"square": ItemShape.from_rows(PackedStringArray(["XX", "XX"])),
		"bar": ItemShape.from_rows(PackedStringArray(["XXX"])),
		"corner": ItemShape.from_rows(PackedStringArray(["X.", "XX"])),
	}
	return shape_by_item_id


## Die Zellen der Testform `item_id`, wie sie `InventoryGrid` als Form bekommt.
static func cells(item_id: String) -> Array[Vector2i]:
	return shapes()[item_id].get_cells()


static func entry(
	instance_id: String, item_id: String, column: int, row: int, quarter_turns: int = 0
) -> GridItemEntry:
	return GridItemEntry.create(instance_id, item_id, column, row, quarter_turns)


static func placement(column: int, row: int, quarter_turns: int = 0) -> GridPlacement:
	return GridPlacement.create(column, row, quarter_turns)


static func describe(entries: Array[GridItemEntry]) -> Array[String]:
	var descriptions: Array[String] = []
	for grid_entry in entries:
		descriptions.append(
			(
				"%s:%s@%d,%d/%d"
				% [
					grid_entry.instance_id,
					grid_entry.item_id,
					grid_entry.column,
					grid_entry.row,
					grid_entry.rotation_quarter_turns
				]
			)
		)
	return descriptions
