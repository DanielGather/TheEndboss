extends GutTest

# Neu, ohne TS-Vorlage: GridItemEntry ist in TheIdle ein Interface in inventoryGrid.ts. Phase 2
# legt es schon an, weil ownedItems.ts es braucht; die Raster-Logik (Phase 3) und der Spielstand
# (Phase 4b) nutzen dieselbe Klasse.


func test_create_sets_every_field() -> void:
	var entry := GridItemEntry.create("crafted-3", "iron_hat", 2, 5, 1)

	assert_eq(entry.instance_id, "crafted-3")
	assert_eq(entry.item_id, "iron_hat")
	assert_eq(entry.column, 2)
	assert_eq(entry.row, 5)
	assert_eq(entry.rotation_quarter_turns, 1)


func test_the_position_is_a_vector_of_column_and_row() -> void:
	var entry := GridItemEntry.create("a", "iron_hat", 2, 5, 0)

	assert_eq(entry.get_position(), Vector2i(2, 5))


func test_every_quarter_turn_from_0_to_3_is_accepted() -> void:
	for quarter_turns: int in [0, 1, 2, 3]:
		var entry := GridItemEntry.create("a", "iron_hat", 0, 0, quarter_turns)

		assert_eq(entry.rotation_quarter_turns, quarter_turns)
