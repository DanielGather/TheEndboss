extends GutTest

# Neu, ohne TS-Vorlage: GridItemEntry ist in TheIdle ein Interface in inventoryGrid.ts. Phase 2
# legt es schon an, weil ownedItems.ts es braucht; die Raster-Logik (Phase 3) und der Spielstand
# (Phase 4b) nutzen dieselbe Klasse.


func test_create_sets_every_field() -> void:
	var entry := GridItemEntry.create("crafted-3", "gear_head", 2, 5, 1)

	assert_eq(entry.instance_id, "crafted-3")
	assert_eq(entry.item_id, "gear_head")
	assert_eq(entry.column, 2)
	assert_eq(entry.row, 5)
	assert_eq(entry.rotation_quarter_turns, 1)


func test_the_position_is_a_vector_of_column_and_row() -> void:
	var entry := GridItemEntry.create("a", "gear_head", 2, 5, 0)

	assert_eq(entry.get_position(), Vector2i(2, 5))


func test_every_quarter_turn_from_0_to_3_is_accepted() -> void:
	for quarter_turns: int in [0, 1, 2, 3]:
		var entry := GridItemEntry.create("a", "gear_head", 0, 0, quarter_turns)

		assert_eq(entry.rotation_quarter_turns, quarter_turns)


func test_an_entry_holds_one_piece_unless_told_otherwise() -> void:
	assert_eq(GridItemEntry.create("a", "gear_head", 0, 0, 0).count, 1)


func test_a_stack_keeps_its_count() -> void:
	assert_eq(GridItemEntry.create("a", "raw_ore_copper", 0, 0, 0, false, 27).count, 27)


func test_with_count_changes_only_the_count() -> void:
	var stack := GridItemEntry.create("a", "raw_ore_copper", 2, 3, 1, true, 27)

	var smaller := stack.with_count(5)

	assert_eq(smaller.count, 5)
	assert_eq(smaller.instance_id, "a")
	assert_eq(smaller.get_position(), Vector2i(2, 3))
	assert_eq(smaller.rotation_quarter_turns, 1)
	assert_true(smaller.is_mirrored)
	assert_eq(stack.count, 27)


func test_with_placement_moves_the_entry_and_keeps_the_stack() -> void:
	var stack := GridItemEntry.create("a", "raw_ore_copper", 2, 3, 1, false, 27)

	var moved := stack.with_placement(GridPlacement.create(4, 5, 2, true))

	assert_eq(moved.get_position(), Vector2i(4, 5))
	assert_eq(moved.rotation_quarter_turns, 2)
	assert_true(moved.is_mirrored)
	assert_eq(moved.count, 27)
