extends GutTest

# Neu, ohne TS-Vorlage: `DragState` in InventoryGrids.tsx (TheIdle) hält Eintrag, Herkunftsraster
# und Drehung des gezogenen Items. Hier ist es `GridDragData`, die Daten, die `_get_drag_data` des
# Items an Godots Drag & Drop übergibt und `_can_drop_data`/`_drop_data` der Raster lesen. Die
# Drehung (Action `rotate_item`, Beschluss 38) ändert die Daten während des Ziehens;
# `rotation_changed` sagt dem Raster, dass es die Vorschau neu rechnen muss.


func test_create_keeps_the_item_the_source_grid_and_the_rotation() -> void:
	var drag_data := GridDragData.create("hat-1", "gear_head", GridLayouts.GridName.STORAGE, 2)

	assert_eq(drag_data.instance_id, "hat-1")
	assert_eq(drag_data.item_id, "gear_head")
	assert_eq(drag_data.source_grid, GridLayouts.GridName.STORAGE)
	assert_eq(drag_data.rotation_quarter_turns, 2)


func test_rotating_turns_a_quarter_clockwise() -> void:
	var drag_data := GridDragData.create("hat-1", "gear_head", GridLayouts.GridName.ACTIVE, 0)

	drag_data.rotate_clockwise()

	assert_eq(drag_data.rotation_quarter_turns, 1)


func test_four_quarter_turns_are_a_full_turn() -> void:
	var drag_data := GridDragData.create("hat-1", "gear_head", GridLayouts.GridName.ACTIVE, 0)
	var seen_rotations: Array[int] = []

	for _turn in 4:
		drag_data.rotate_clockwise()
		seen_rotations.append(drag_data.rotation_quarter_turns)

	assert_eq(seen_rotations, [1, 2, 3, 0] as Array[int])


func test_rotating_starts_from_the_rotation_the_item_had() -> void:
	# Ein schon gedrehtes Item dreht beim Ziehen von dort weiter: 3 + 1 ergibt 0.
	var drag_data := GridDragData.create("hat-1", "gear_head", GridLayouts.GridName.ACTIVE, 3)

	drag_data.rotate_clockwise()

	assert_eq(drag_data.rotation_quarter_turns, 0)


func test_rotating_announces_the_change_once_per_turn() -> void:
	var drag_data := GridDragData.create("hat-1", "gear_head", GridLayouts.GridName.ACTIVE, 0)
	watch_signals(drag_data)

	drag_data.rotate_clockwise()
	drag_data.rotate_clockwise()

	assert_signal_emit_count(drag_data, "rotation_changed", 2)


func test_a_new_drag_announces_nothing() -> void:
	var drag_data := GridDragData.create("hat-1", "gear_head", GridLayouts.GridName.ACTIVE, 1)
	watch_signals(drag_data)

	assert_signal_not_emitted(drag_data, "rotation_changed")


func test_the_signal_comes_after_the_rotation_changed() -> void:
	# Wer auf das Signal hört, liest schon die neue Drehung.
	var drag_data := GridDragData.create("hat-1", "gear_head", GridLayouts.GridName.ACTIVE, 0)
	var rotations_seen: Array[int] = []
	var remember_rotation := func() -> void: rotations_seen.append(drag_data.rotation_quarter_turns)
	drag_data.rotation_changed.connect(remember_rotation)

	drag_data.rotate_clockwise()

	assert_eq(rotations_seen, [1] as Array[int])
	# Das Lambda hält `drag_data`: ohne Trennen bliebe ein Referenzzyklus (Leak beim Beenden).
	drag_data.rotation_changed.disconnect(remember_rotation)


func test_the_drag_starts_unmirrored_unless_the_item_was_mirrored() -> void:
	assert_false(
		GridDragData.create("hat-1", "gear_head", GridLayouts.GridName.ACTIVE, 0).is_mirrored
	)
	assert_true(
		GridDragData.create("hat-1", "gear_head", GridLayouts.GridName.ACTIVE, 0, true).is_mirrored
	)


func test_mirroring_toggles_and_announces_the_change() -> void:
	var drag_data := GridDragData.create("hat-1", "gear_head", GridLayouts.GridName.ACTIVE, 0)
	watch_signals(drag_data)

	drag_data.mirror()
	assert_true(drag_data.is_mirrored)
	drag_data.mirror()
	assert_false(drag_data.is_mirrored)

	assert_signal_emit_count(drag_data, "rotation_changed", 2)


func test_mirroring_does_not_change_the_rotation() -> void:
	var drag_data := GridDragData.create("hat-1", "gear_head", GridLayouts.GridName.ACTIVE, 2)

	drag_data.mirror()

	assert_eq(drag_data.rotation_quarter_turns, 2)
