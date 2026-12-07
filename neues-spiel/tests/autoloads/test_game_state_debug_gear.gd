extends GameStateTestCase

# Neu (PRD Item-Affixe 4.1, Etappe 10): Der Debug-Weg (`add_debug_equipment_to_storage`) gibt
# Rüstung und Schmuck nie ohne gewürfelte Werte aus. Die Werte kommen aus der Herkunft des Teils
# (`GearOrigin`: der Boss oder der erste Dungeon, der es gibt, Stufe 1), gewürfelt mit
# `quality_rng`; Qualität und Effekt bleiben die des Aufrufs. Stäbe, Rahmen und Taschen würfeln
# nichts. Fenster aus den Configs: Krypta Stufe 1 = T6 bis T4, Warlock Stufe 1 = T5 bis T4.


func _gear() -> GearAffixStore:
	return game_state.save_data.meta_progression.gear


func test_a_neutral_piece_comes_with_rolled_values_of_the_crypt() -> void:
	start_with(character_with_inventory({}))
	var first_free := "debug-0"

	var outcome := game_state.add_debug_equipment_to_storage("gear_ring")

	assert_true(outcome.is_ok, outcome.message)
	var item_affixes := _gear().get_affixes(first_free)
	assert_not_null(item_affixes)
	if item_affixes == null:
		return
	assert_eq(item_affixes.origin_id, "crypt")
	assert_eq(item_affixes.affixes.size(), GearAffixConfig.AFFIXES_PER_PIECE)
	for rolled in item_affixes.get_all():
		assert_between(rolled.tier, 4, 6, String(rolled.affix_id))
	assert_saved_once()


func test_a_set_piece_comes_with_rolled_values_of_its_boss() -> void:
	start_with(character_with_inventory({}))

	game_state.add_debug_equipment_to_storage("warlock_helm")

	var item_affixes := _gear().get_affixes("debug-0")
	assert_not_null(item_affixes)
	if item_affixes == null:
		return
	assert_eq(item_affixes.origin_id, "warlock")
	for rolled in item_affixes.get_all():
		assert_between(rolled.tier, 4, 5, String(rolled.affix_id))


func test_the_values_are_rolled_with_the_quality_rng() -> void:
	start_with(character_with_inventory({}))
	game_state.quality_rng.seed = 5
	game_state.add_debug_equipment_to_storage("gear_head")
	game_state.quality_rng.seed = 5
	game_state.add_debug_equipment_to_storage("gear_head")
	var expected_rng := RandomNumberGenerator.new()
	expected_rng.seed = 5

	var expected := GearOrigin.roll_affixes("gear_head", game_content, expected_rng)

	assert_eq(_gear().get_affixes("debug-0").to_dict(), expected.to_dict())
	assert_eq(_gear().get_affixes("debug-1").to_dict(), expected.to_dict())


func test_quality_and_effect_stay_those_of_the_call() -> void:
	start_with(character_with_inventory({}))

	game_state.add_debug_equipment_to_storage("gear_ring", ItemQuality.Tier.ARTWORK, "crit_ember")
	game_state.add_debug_equipment_to_storage("gear_hands")

	assert_eq(game_state.save_data.item_qualities, {"debug-0": ItemQuality.Tier.ARTWORK})
	assert_eq(game_state.save_data.item_artwork_effects, {"debug-0": "crit_ember"})
	assert_not_null(_gear().get_affixes("debug-0"))
	assert_not_null(_gear().get_affixes("debug-1"))


func test_the_counter_of_found_gear_does_not_move() -> void:
	start_with(character_with_inventory({}))

	game_state.add_debug_equipment_to_storage("gear_ring")

	assert_eq(_gear().next_number, 0)


func test_staffs_frames_and_bags_roll_nothing() -> void:
	start_with(character_with_inventory({}))

	for item_id: String in ["novice_staff", "copper_setting_frame", "bag_ore"]:
		assert_true(game_state.add_debug_equipment_to_storage(item_id).is_ok, item_id)

	assert_eq(_gear().pieces.size(), 0)


func test_a_full_storage_changes_nothing() -> void:
	var full := SaveFixture.with_no_room(character_with_inventory({}), game_content)
	start_with(full)
	var state_before := game_state.save_data

	var outcome := game_state.add_debug_equipment_to_storage("gear_ring")

	assert_rejected_without_effect(outcome, ErrorCodes.GRID_NO_SPACE, state_before)


func test_the_save_with_a_debug_piece_passes_the_load_check() -> void:
	start_with(character_with_inventory({}))
	game_state.add_debug_equipment_to_storage("warlock_ring", ItemQuality.Tier.GOOD)

	var reloaded := SaveData.from_dict(
		SaveFixture.through_json(game_state.save_data.to_dict()), game_content
	)

	assert_true(reloaded.is_ok, "%s: %s" % [reloaded.code, reloaded.message])


# Etappe 11: `add_debug_gear_piece` legt ein Stück mit genau den gewählten Werten ins Lager
# (`DebugGearPiece.plan`), mit Qualität; ein Kunstwerk ohne Effekt ist gültig.


func _chosen_affixes() -> Array[RolledAffix]:
	return [RolledAffix.create(&"fire_damage", 1, 1.0), RolledAffix.create(&"life_regen", 6, 0.0)]


func test_a_chosen_piece_lands_in_storage_with_its_values_and_quality() -> void:
	start_with(character_with_inventory({}))

	var outcome := game_state.add_debug_gear_piece(
		"gear_head",
		ItemQuality.Tier.MASTERWORK,
		RolledAffix.create(&"life", 2, 0.7),
		_chosen_affixes(),
		3
	)

	assert_true(outcome.is_ok, outcome.message)
	var item_affixes := _gear().get_affixes("debug-0")
	assert_not_null(item_affixes)
	if item_affixes == null:
		return
	assert_eq(item_affixes.base_value.to_dict(), {"affix": "life", "tier": 2, "t": 0.7})
	assert_eq(item_affixes.affixes.size(), 2)
	assert_eq(item_affixes.socket_count, 3)
	assert_eq(game_state.save_data.item_qualities, {"debug-0": ItemQuality.Tier.MASTERWORK})
	assert_saved_once()


func test_an_invalid_chosen_piece_changes_nothing() -> void:
	start_with(character_with_inventory({}))
	var state_before := game_state.save_data

	var outcome := game_state.add_debug_gear_piece(
		"gear_head",
		ItemQuality.Tier.NORMAL,
		RolledAffix.create(&"crit_chance", 2, 0.5),
		_chosen_affixes(),
		0
	)

	assert_rejected_without_effect(outcome, ErrorCodes.GEAR_DEBUG_INVALID_PIECE, state_before)


func test_an_artwork_without_effect_passes_the_load_check() -> void:
	start_with(character_with_inventory({}))
	game_state.add_debug_gear_piece(
		"gear_head",
		ItemQuality.Tier.ARTWORK,
		RolledAffix.create(&"barrier", 1, 0.5),
		_chosen_affixes(),
		4
	)

	var reloaded := SaveData.from_dict(
		SaveFixture.through_json(game_state.save_data.to_dict()), game_content
	)

	assert_true(reloaded.is_ok, "%s: %s" % [reloaded.code, reloaded.message])
	if not reloaded.is_ok:
		return
	var reloaded_save := (reloaded as LoadedSave).save_data
	assert_eq(
		reloaded_save.meta_progression.gear.get_affixes("debug-0").to_dict(),
		_gear().get_affixes("debug-0").to_dict()
	)
	assert_eq(reloaded_save.item_qualities, {"debug-0": ItemQuality.Tier.ARTWORK})
