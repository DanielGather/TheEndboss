class_name GridPlacement
extends RefCounted
## Wo und wie ein Item im Raster liegt (GridPlacement in inventoryGrid.ts): Position der oberen
## linken Ecke der (gedrehten) Form und Drehung. Eine Platzierung gehört noch zu keinem Item; mit
## Item-ID und Instanz-ID wird daraus ein `GridItemEntry`.

## Spalte der oberen linken Ecke der (gedrehten) Form.
var column: int
## Zeile der oberen linken Ecke der (gedrehten) Form.
var row: int
## Drehung in Vierteldrehungen im Uhrzeigersinn, 0 bis 3.
var rotation_quarter_turns: int
## Ist die Form gespiegelt (links und rechts vertauscht, vor dem Drehen)?
var is_mirrored: bool


static func create(
	grid_column: int, grid_row: int, quarter_turns: int, mirrored: bool = false
) -> GridPlacement:
	assert(
		quarter_turns >= 0 and quarter_turns <= 3, "Drehung muss 0 bis 3 sein: %d" % quarter_turns
	)
	var placement := GridPlacement.new()
	placement.column = grid_column
	placement.row = grid_row
	placement.rotation_quarter_turns = quarter_turns
	placement.is_mirrored = mirrored
	return placement


## Position als Vektor (x = Spalte, y = Zeile).
func get_position() -> Vector2i:
	return Vector2i(column, row)
