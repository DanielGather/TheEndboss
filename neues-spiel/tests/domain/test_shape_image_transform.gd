extends GutTest

# Neu (PRD Stäbe/Runen/Passivbaum 8.3, Etappe 8): Das Bild eines Items dreht und spiegelt sich mit
# seiner Form. `ShapeUtil.build_image_transform` bildet einen Punkt des ungedrehten Bilds (in
# Pixeln, eine Zelle = `cell_px`) dorthin ab, wo `ShapeUtil.transform_cells` die Zelle hinlegt.

const CELL: float = 44.0
## L-Form der Stiefel und das T des Knochenzepters.
const SHAPES: Array[PackedStringArray] = [
	["X.", "XX"],
	["XXX", ".X.", ".X.", ".X."],
	["XXX"],
	["XX", "XX", "XX"],
]


func _cells_of(rows: PackedStringArray) -> Array[Vector2i]:
	return ItemShape.parse_rows(rows)


func test_without_rotation_the_image_stays_where_it_is() -> void:
	var transform := ShapeUtil.build_image_transform(Vector2i(2, 3), 0, false, CELL)

	assert_eq(transform, Transform2D.IDENTITY)


func test_every_cell_of_the_image_lands_on_its_transformed_cell() -> void:
	for rows in SHAPES:
		var cells := _cells_of(rows)
		var bounds := GridGeometry.get_shape_bounds(cells)
		for quarter_turns in 4:
			for is_mirrored: bool in [false, true]:
				var moved_cells := ShapeUtil.transform_cells(cells, quarter_turns, is_mirrored)
				var transform := ShapeUtil.build_image_transform(
					bounds, quarter_turns, is_mirrored, CELL
				)
				for index in cells.size():
					var cell_center := (Vector2(cells[index]) + Vector2(0.5, 0.5)) * CELL
					var landed := Vector2i((transform * cell_center / CELL).floor())
					assert_eq(
						landed,
						moved_cells[index],
						"%s, %d Drehungen, gespiegelt %s" % [rows, quarter_turns, is_mirrored]
					)


func test_the_transformed_image_fills_the_bounds_of_the_transformed_shape() -> void:
	# Ein 3×1-Bild steht nach einer Vierteldrehung in 1×3 Zellen, ab (0, 0).
	var transform := ShapeUtil.build_image_transform(Vector2i(3, 1), 1, false, CELL)
	var corners: Array[Vector2] = [
		transform * Vector2.ZERO,
		transform * Vector2(3 * CELL, 0.0),
		transform * Vector2(3 * CELL, CELL),
		transform * Vector2(0.0, CELL),
	]
	var area := Rect2(corners[0], Vector2.ZERO)
	for corner in corners:
		area = area.expand(corner)

	assert_almost_eq(area.position, Vector2.ZERO, Vector2.ONE * 0.001)
	assert_almost_eq(area.size, Vector2(CELL, 3 * CELL), Vector2.ONE * 0.001)
