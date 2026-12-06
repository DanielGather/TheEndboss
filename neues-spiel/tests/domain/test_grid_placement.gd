extends GutTest

# Neu, ohne TS-Vorlage: GridPlacement ist in TheIdle ein Interface in inventoryGrid.ts (Spalte,
# Zeile, Drehung). Ein `GridItemEntry` hat dieselben drei Felder plus die IDs; `get_placement()`
# liefert die Lage allein.


func test_create_sets_every_field() -> void:
	var placement := GridPlacement.create(2, 5, 3)

	assert_eq(placement.column, 2)
	assert_eq(placement.row, 5)
	assert_eq(placement.rotation_quarter_turns, 3)


func test_the_position_is_a_vector_of_column_and_row() -> void:
	assert_eq(GridPlacement.create(2, 5, 0).get_position(), Vector2i(2, 5))


func test_every_quarter_turn_from_0_to_3_is_accepted() -> void:
	for quarter_turns: int in [0, 1, 2, 3]:
		assert_eq(GridPlacement.create(0, 0, quarter_turns).rotation_quarter_turns, quarter_turns)


func test_an_entry_hands_out_its_placement() -> void:
	var entry := GridItemEntry.create("crafted-3", "gear_head", 2, 5, 1)

	var placement := entry.get_placement()

	assert_eq(placement.column, 2)
	assert_eq(placement.row, 5)
	assert_eq(placement.rotation_quarter_turns, 1)


func test_a_placement_is_not_mirrored_unless_said_so() -> void:
	assert_false(GridPlacement.create(2, 5, 1).is_mirrored)
	assert_true(GridPlacement.create(2, 5, 1, true).is_mirrored)


func test_an_entry_hands_out_its_mirroring_with_the_placement() -> void:
	var entry := GridItemEntry.create("crafted-3", "gear_head", 2, 5, 1, true)

	assert_true(entry.is_mirrored)
	assert_true(entry.get_placement().is_mirrored)
