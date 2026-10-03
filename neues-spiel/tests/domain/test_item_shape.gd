extends GutTest

# Portiert aus inventoryGrid.test.ts (TheIdle), 4 Tests: "parseShapeRows" (2) und
# "describeShapeRowsProblem" (2). Sie gehören in der Referenz zur Raster-Logik (Phase 3). Hier
# stehen sie schon in Phase 2, weil `shape` ein Pflichtfeld jeder Ausrüstung ist und `ItemShape`
# sich deshalb selbst prüfen muss. Phase 3 hat entsprechend 4 Tests weniger.
#
# Unterschied zur Referenz: Zellen sind `Vector2i` (x = Spalte, y = Zeile) statt `GridCell`, und
# "ungültig" ist eine leere Zellenliste bzw. ein leerer Problemtext statt `null`.

# parse_rows


func test_rows_turn_into_normalized_cell_offsets() -> void:
	var cells := ItemShape.parse_rows(PackedStringArray(["X.", "XX"]))

	assert_eq(cells, [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)] as Array[Vector2i])


func test_empty_uneven_unknown_symbol_and_disconnected_shapes_are_rejected() -> void:
	var no_cells: Array[Vector2i] = []

	assert_eq(ItemShape.parse_rows(PackedStringArray()), no_cells)
	assert_eq(ItemShape.parse_rows(PackedStringArray(["XX", "X"])), no_cells)
	assert_eq(ItemShape.parse_rows(PackedStringArray(["X?"])), no_cells)
	assert_eq(ItemShape.parse_rows(PackedStringArray(["..", ".."])), no_cells)
	assert_eq(ItemShape.parse_rows(PackedStringArray(["X.X"])), no_cells)


# describe_rows_problem


func test_problem_names_the_cause_of_an_invalid_shape() -> void:
	assert_string_contains(
		ItemShape.describe_rows_problem(PackedStringArray(["X", "XX"])), "unterschiedlich lang"
	)
	assert_string_contains(
		ItemShape.describe_rows_problem(PackedStringArray(["X?"])), "unbekanntes Zeichen"
	)
	assert_string_contains(
		ItemShape.describe_rows_problem(PackedStringArray(["X.X"])), "hängen nicht zusammen"
	)
	assert_string_contains(ItemShape.describe_rows_problem(PackedStringArray()), "keine Zeilen")
	assert_string_contains(
		ItemShape.describe_rows_problem(PackedStringArray(["..", ".."])), "keine belegte Zelle"
	)


func test_a_valid_l_shape_has_no_problem() -> void:
	assert_eq(ItemShape.describe_rows_problem(PackedStringArray(["X.", "X.", "XX"])), "")


# Zusätze: die Resource selbst


func test_empty_columns_and_rows_in_front_do_not_move_the_shape() -> void:
	assert_eq(
		ItemShape.parse_rows(PackedStringArray([".X", ".X"])),
		[Vector2i(0, 0), Vector2i(0, 1)] as Array[Vector2i]
	)
	assert_eq(
		ItemShape.parse_rows(PackedStringArray(["..", ".X"])), [Vector2i(0, 0)] as Array[Vector2i]
	)


func test_cells_of_the_resource_are_the_parsed_rows() -> void:
	var shape := ItemShape.from_rows(PackedStringArray(["XXX"]))

	assert_eq(
		shape.get_cells(), [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)] as Array[Vector2i]
	)


func test_valid_shape_has_no_validation_problems() -> void:
	var shape := ItemShape.from_rows(PackedStringArray(["XX", "XX"]))

	assert_eq(shape.validate(), [] as Array[String])


func test_invalid_shape_is_reported_by_validate() -> void:
	var shape := ItemShape.from_rows(PackedStringArray(["X", "XX"]))

	var problems := shape.validate()

	assert_eq(problems.size(), 1)
	assert_string_contains(problems[0], "unterschiedlich lang")


func test_shape_without_rows_is_reported_by_validate() -> void:
	var problems := ItemShape.new().validate()

	assert_eq(problems.size(), 1)
	assert_string_contains(problems[0], "keine Zeilen")
