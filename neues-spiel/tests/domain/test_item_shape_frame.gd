extends GutTest

# Neu, ohne TS-Vorlage: Rahmen (PRD Juwelier). Ein Rahmen schreibt seine Form mit "X" = Rahmenfeld
# (belegt), "O" = Bonusfeld (frei) und "." = leer. `get_cells()` liefert nur die X, die O kommen
# aus `get_bonus_cells()`. Der Keilrahmen hat 11 Rahmenfelder und 9 Bonusfelder.

const WEDGE: Array[String] = [".XXX..", "XOOOX.", "XOOOOX", ".XOOX.", "..XX.."]


func _wedge_rows() -> PackedStringArray:
	return PackedStringArray(WEDGE)


func _as_set(cells: Array[Vector2i]) -> Dictionary[Vector2i, bool]:
	var cell_set: Dictionary[Vector2i, bool] = {}
	for cell in cells:
		cell_set[cell] = true
	return cell_set


func test_the_wedge_has_11_frame_cells_and_9_bonus_cells() -> void:
	var shape := ItemShape.from_rows(_wedge_rows())

	assert_eq(shape.get_cells().size(), 11)
	assert_eq(shape.get_bonus_cells().size(), 9)
	assert_eq(shape.validate(), [] as Array[String])


func test_the_bonus_cells_sit_at_their_place_inside_the_pattern() -> void:
	var bonus_cells := ItemShape.from_rows(_wedge_rows()).get_bonus_cells()

	assert_true(bonus_cells.has(Vector2i(1, 1)))
	assert_true(bonus_cells.has(Vector2i(4, 2)))
	assert_true(bonus_cells.has(Vector2i(3, 3)))
	assert_false(bonus_cells.has(Vector2i(0, 1)), "ein Rahmenfeld ist kein Bonusfeld")


func test_a_shape_without_bonus_cells_has_none() -> void:
	var shape := ItemShape.from_rows(PackedStringArray(["XX", "XX"]))

	assert_true(shape.get_bonus_cells().is_empty())
	assert_false(shape.has_bonus_cells())


func test_frame_cells_may_touch_only_at_the_corners() -> void:
	# Beim Keilrahmen hängen (1,0) und (0,1) nur diagonal zusammen.
	assert_eq(ItemShape.describe_rows_problem(_wedge_rows()), "")


func test_cells_touching_only_at_the_corners_are_still_rejected_without_bonus_cells() -> void:
	assert_string_contains(
		ItemShape.describe_rows_problem(PackedStringArray(["X.", ".X"])), "hängen nicht zusammen"
	)


func test_an_open_frame_is_rejected() -> void:
	# Das O oben links grenzt an ein ".".
	var rows := PackedStringArray([".XXX..", "XOOOX.", "XOOOOX", ".XOOX.", "..XO.."])

	assert_string_contains(ItemShape.describe_rows_problem(rows), "offen")


func test_a_bonus_cell_at_the_edge_of_the_pattern_is_open() -> void:
	var rows := PackedStringArray(["XXX", "XOO", "XXX"])

	assert_string_contains(ItemShape.describe_rows_problem(rows), "offen")


func test_a_frame_without_frame_cells_is_rejected() -> void:
	assert_string_contains(
		ItemShape.describe_rows_problem(PackedStringArray(["OO"])), "keine belegte Zelle"
	)


func test_frame_cells_that_do_not_touch_at_all_are_rejected() -> void:
	var rows := PackedStringArray(["XXXXX", "XOOOX", "XXXXX", ".....", "X...."])

	assert_string_contains(ItemShape.describe_rows_problem(rows), "hängen nicht zusammen")


func test_an_unknown_symbol_is_still_rejected_and_the_message_names_o() -> void:
	assert_string_contains(
		ItemShape.describe_rows_problem(PackedStringArray(["XO?"])), "X, O und ."
	)


func test_a_simple_square_frame_is_valid() -> void:
	var rows := PackedStringArray(["XXX", "XOX", "XXX"])

	assert_eq(ItemShape.describe_rows_problem(rows), "")
	assert_eq(ItemShape.from_rows(rows).get_bonus_cells(), [Vector2i(1, 1)] as Array[Vector2i])


func test_the_bonus_cells_are_shifted_like_the_frame_cells() -> void:
	# Das Raster hat links eine leere Spalte: Rahmenfelder und Bonusfeld rücken zusammen nach links.
	var rows := PackedStringArray([".XXX", ".XOX", ".XXX"])
	var shape := ItemShape.from_rows(rows)

	assert_true(_as_set(shape.get_cells()).has(Vector2i(0, 0)))
	assert_eq(shape.get_bonus_cells(), [Vector2i(1, 1)] as Array[Vector2i])
