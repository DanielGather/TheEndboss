extends GameStateTestCase

# Neu (PRD Barriere/Schwarzglut/Verderben 7, Etappe 10): Der Dev-Geber legt eine verderbte Rune
# mit gewählter Stufe, Bonus und Element ins Lager (nur über die Regeln, Spielstand lädt danach),
# und ein Bonus gilt als gefunden, sobald der Spieler eine verderbte Rune mit ihm hat – im Lager
# oder im Stab, auch aus einem schon vorhandenen Spielstand (`FoundItems.record` liest den
# Bestand der verderbten Runen). Die Enzyklopädie zeigt ungefundene Boni als „???“.


func _found_key(bonus_id: StringName) -> String:
	return FoundItems.corruption_bonus_key(bonus_id)


func test_the_dev_giver_puts_a_corrupted_rune_with_its_bonus_into_storage() -> void:
	start_with(character_with_inventory({}))

	var outcome := game_state.add_debug_corrupted_rune(
		&"heavy_ember", 4, &"element_imprint", Element.Kind.FROST
	)

	assert_true(outcome.is_ok, outcome.message)
	var piece := game_state.get_corrupted_runes().get_rune("corrupted-rune-0")
	assert_not_null(piece)
	assert_eq([piece.rune_id, piece.level, piece.bonus_id], [&"heavy_ember", 4, &"element_imprint"])
	assert_eq(piece.bonus_element, Element.Kind.FROST)
	var in_storage := false
	for grid_entry in game_state.save_data.storage_grid:
		in_storage = in_storage or grid_entry.instance_id == "corrupted-rune-0"
	assert_true(in_storage)
	assert_saved_once()


func test_a_given_piece_survives_saving_and_loading() -> void:
	start_with(character_with_inventory({}))
	game_state.add_debug_corrupted_rune(&"pierce", 3, &"guide_rune", Element.Kind.NONE)
	game_state.add_debug_corrupted_rune(&"heavy_ember", 1, &"", Element.Kind.NONE)

	var reloaded := SaveData.from_dict(game_state.save_data.to_dict(), game_content)

	assert_true(reloaded.is_ok, reloaded.message)
	var pieces := (reloaded as LoadedSave).save_data.meta_progression.corrupted_runes
	assert_eq(pieces.runes.size(), 2)
	assert_eq(pieces.get_rune("corrupted-rune-0").bonus_id, &"guide_rune")


func test_invalid_pieces_change_nothing() -> void:
	start_with(character_with_inventory({}))
	var state_before := game_state.save_data

	for invalid: Array in [
		[&"heavy_ember", 5, &"", Element.Kind.NONE],
		[&"heavy_ember", 0, &"", Element.Kind.NONE],
		[&"heavy_ember", 2, &"no_such_bonus", Element.Kind.NONE],
		[&"heavy_ember", 2, &"element_imprint", Element.Kind.NONE],
		[&"heavy_ember", 2, &"guide_rune", Element.Kind.FIRE],
	]:
		var outcome := game_state.add_debug_corrupted_rune(
			invalid[0], invalid[1], invalid[2], invalid[3]
		)
		assert_false(outcome.is_ok, str(invalid))
		assert_eq(outcome.code, ErrorCodes.SAVE_INVALID_CORRUPTED_RUNES, str(invalid))
	assert_rejected_without_effect(
		game_state.add_debug_corrupted_rune(&"no_such_rune", 1, &"", Element.Kind.NONE),
		ErrorCodes.RUNE_CORRUPT_NOT_SUPPORT,
		state_before
	)


func test_the_dev_giver_can_give_a_frame_of_type_protection() -> void:
	start_with(character_with_inventory({}))
	var frame_id := ""
	for item in game_content.items:
		if item is GridEquipmentItemDef and (item as GridEquipmentItemDef).frame != null:
			frame_id = item.id
			break

	var outcome := game_state.add_debug_equipment_to_storage(
		frame_id, ItemQuality.Tier.NORMAL, "", "schutz"
	)

	assert_true(outcome.is_ok, outcome.message)
	var frame_types := game_state.save_data.meta_progression.frame_types
	assert_eq(frame_types.get("debug-0", ""), "schutz")
	var resolved := FrameTypeRoll.resolve("debug-0", frame_types, game_content.frame_types)
	assert_eq(resolved.display_name, "Schutz", "das Spiel liest denselben Typ")


func test_a_bonus_counts_as_found_once_a_piece_carries_it() -> void:
	start_with(character_with_inventory({}))
	var before := FoundItems.get_hidden_corruption_bonus_names(game_state.save_data, game_content)
	assert_has(before, "Leitrune")

	game_state.add_debug_corrupted_rune(&"pierce", 3, &"guide_rune", Element.Kind.NONE)

	var found := game_state.save_data.meta_progression.found_item_ids
	assert_has(found, _found_key(&"guide_rune"))
	var after := FoundItems.get_hidden_corruption_bonus_names(game_state.save_data, game_content)
	assert_does_not_have(after, "Leitrune")
	assert_eq(after.size(), before.size() - 1)


func test_a_piece_without_bonus_finds_nothing() -> void:
	start_with(character_with_inventory({}))
	game_state.add_debug_corrupted_rune(&"pierce", 4, &"", Element.Kind.NONE)

	for found_id in game_state.save_data.meta_progression.found_item_ids:
		assert_false(found_id.begins_with(_found_key(&"")), found_id)
	assert_eq(
		FoundItems.get_hidden_corruption_bonus_names(game_state.save_data, game_content).size(), 15
	)


func test_an_existing_save_with_a_socketed_piece_records_its_bonus() -> void:
	# Ein Spielstand, in dem das Stück nur noch in den Daten der verderbten Runen steht (z. B. in
	# einem Stab): Beim Laden wird der Bonus gemerkt.
	var base := character_with_inventory({})
	var store := CorruptedRunes.create_empty().with_new_rune(
		&"pierce", 3, &"glass_core", Element.Kind.NONE
	)
	var save_data := base.with_meta_progression(base.meta_progression.with_corrupted_runes(store))

	var recorded := FoundItems.record(save_data, game_content)

	assert_has(recorded.meta_progression.found_item_ids, _found_key(&"glass_core"))
	assert_same(FoundItems.record(recorded, game_content), recorded, "nichts Neues: derselbe Stand")
