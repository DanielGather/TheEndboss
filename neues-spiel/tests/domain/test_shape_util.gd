extends GutTest

# Keine Vorlage in TheIdle (Spiegeln gibt es dort nicht). Die erwarteten Zellen sind von Hand
# gerechnet: Spiegeln = an der senkrechten Achse (x wird zu -x), dann Drehen im Uhrzeigersinn
# ((x, y) wird zu (-y, x)), danach auf (0, 0) normalisiert.


func _as_set(cells: Array[Vector2i]) -> Dictionary[Vector2i, bool]:
	var cell_set: Dictionary[Vector2i, bool] = {}
	for cell in cells:
		cell_set[cell] = true
	return cell_set


func _boot() -> Array[Vector2i]:
	# Schuh: ["X.", "X.", "XX"]
	return [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(1, 2)]


func test_mirroring_swaps_left_and_right() -> void:
	var mirrored := ShapeUtil.transform_cells(_boot(), 0, true)

	# [".X", ".X", "XX"]
	var expected_cells: Array[Vector2i] = [
		Vector2i(1, 0), Vector2i(1, 1), Vector2i(1, 2), Vector2i(0, 2)
	]
	assert_eq(_as_set(mirrored), _as_set(expected_cells))


func test_mirroring_twice_returns_the_original_shape() -> void:
	var twice := ShapeUtil.transform_cells(ShapeUtil.transform_cells(_boot(), 0, true), 0, true)

	assert_eq(_as_set(twice), _as_set(_boot()))


func test_four_quarter_turns_return_the_original_shape() -> void:
	var turned := _boot()
	for _turn in 4:
		turned = ShapeUtil.transform_cells(turned, 1, false)

	assert_eq(_as_set(turned), _as_set(_boot()))


func test_a_mirrored_shape_is_mirrored_first_and_then_rotated() -> void:
	# Gespiegelt: (1,0),(1,1),(1,2),(0,2). Eine Vierteldrehung (x, y) -> (-y, x): (0,1),(-1,1),(-2,1),
	# (-2,0). Normalisiert (+2 in x): (2,1),(1,1),(0,1),(0,0), also ["X..", "XXX"].
	# Erst drehen, dann spiegeln ergäbe ["XXX", "..X"].
	var cells := ShapeUtil.transform_cells(_boot(), 1, true)

	var expected_cells: Array[Vector2i] = [
		Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)
	]
	assert_eq(_as_set(cells), _as_set(expected_cells))


func test_the_result_always_starts_at_the_origin() -> void:
	for mirrored: bool in [false, true]:
		for quarter_turns in InventoryGrid.ROTATIONS:
			var cells := ShapeUtil.transform_cells(_boot(), quarter_turns, mirrored)
			var min_column := 99
			var min_row := 99
			for cell in cells:
				min_column = mini(min_column, cell.x)
				min_row = mini(min_row, cell.y)
			assert_eq(Vector2i(min_column, min_row), Vector2i.ZERO)


func test_transforming_keeps_the_cell_count_and_the_given_shape() -> void:
	var original := _boot()

	var cells := ShapeUtil.transform_cells(original, 3, true)

	assert_eq(cells.size(), 4)
	assert_eq(original, _boot())


func test_a_symmetric_shape_does_not_change_when_mirrored() -> void:
	var square: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]

	assert_eq(_as_set(ShapeUtil.transform_cells(square, 0, true)), _as_set(square))


func test_an_empty_shape_stays_empty() -> void:
	var no_cells: Array[Vector2i] = []

	assert_true(ShapeUtil.transform_cells(no_cells, 1, true).is_empty())


# Bonusfelder: Sie werden mit derselben Verschiebung wie die Rahmenfelder normalisiert.


func test_bonus_cells_follow_the_frame_when_rotated_and_mirrored() -> void:
	# Quadrat-Rahmen 3x3 mit einem Bonusfeld in der Mitte rechts oben versetzt: ["XXX", "XOX", "XXX"].
	var frame_cells: Array[Vector2i] = [
		Vector2i(0, 0),
		Vector2i(1, 0),
		Vector2i(2, 0),
		Vector2i(0, 1),
		Vector2i(2, 1),
		Vector2i(0, 2),
		Vector2i(1, 2),
		Vector2i(2, 2)
	]
	var bonus_cells: Array[Vector2i] = [Vector2i(1, 1)]

	for mirrored: bool in [false, true]:
		for quarter_turns in InventoryGrid.ROTATIONS:
			var moved := ShapeUtil.transform_bonus_cells(
				frame_cells, bonus_cells, quarter_turns, mirrored
			)
			assert_eq(moved, [Vector2i(1, 1)] as Array[Vector2i])


func test_a_bonus_cell_keeps_its_place_relative_to_the_frame_cells() -> void:
	# ["XX.", "XO."]-artig ist kein gültiger Rahmen, für die Mathematik genügt es: Das Bonusfeld liegt
	# rechts unten neben dem Rahmen. Nach einer Vierteldrehung liegt es links unten.
	var frame_cells: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)]
	var bonus_cells: Array[Vector2i] = [Vector2i(1, 1)]

	var moved := ShapeUtil.transform_bonus_cells(frame_cells, bonus_cells, 1, false)

	# Rahmen gedreht: (0,0)->(0,0), (1,0)->(0,1), (0,1)->(-1,0), normalisiert (+1 in x): (1,0), (1,1),
	# (0,0).
	# Bonus (1,1) -> (-1,1) -> (0,1).
	assert_eq(moved, [Vector2i(0, 1)] as Array[Vector2i])


func test_no_bonus_cells_stay_none() -> void:
	var frame_cells: Array[Vector2i] = [Vector2i(0, 0)]
	var no_cells: Array[Vector2i] = []

	assert_true(ShapeUtil.transform_bonus_cells(frame_cells, no_cells, 2, true).is_empty())
