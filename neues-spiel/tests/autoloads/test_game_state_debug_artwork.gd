extends GameStateTestCase

# Neu, ohne TS-Vorlage (PRD Crafting-Qualität 8, Etappe 2): Der Debug-Weg legt Ausrüstung mit
# Qualität und Kunstwerk-Effekt ins Lager (`add_debug_equipment_to_storage`). Der Spielstand mit dem
# Ergebnis muss die Ladeprüfung bestehen.


func _find_entry(item_id: String) -> GridItemEntry:
	for grid_entry in game_state.save_data.storage_grid:
		if grid_entry.item_id == item_id:
			return grid_entry
	return null


func test_a_plain_debug_item_gets_no_quality_data() -> void:
	start_with(character_with_inventory({}))

	var outcome := game_state.add_debug_equipment_to_storage("copper_ring")

	assert_true(outcome.is_ok, outcome.message)
	assert_eq(game_state.save_data.item_qualities, {})
	assert_eq(game_state.save_data.item_artwork_effects, {})


func test_an_artwork_ring_gets_quality_and_effect_on_its_instance() -> void:
	start_with(character_with_inventory({}))

	var outcome := game_state.add_debug_equipment_to_storage(
		"copper_ring", ItemQuality.Tier.ARTWORK, "spark_shield"
	)

	assert_true(outcome.is_ok, outcome.message)
	var ring := _find_entry("copper_ring")
	assert_not_null(ring)
	assert_eq(game_state.save_data.item_qualities[ring.instance_id], ItemQuality.Tier.ARTWORK)
	assert_eq(game_state.save_data.item_artwork_effects[ring.instance_id], "spark_shield")
	assert_saved_once()


func test_the_save_with_an_artwork_ring_passes_the_load_check() -> void:
	start_with(character_with_inventory({}))
	game_state.add_debug_equipment_to_storage("copper_ring", ItemQuality.Tier.ARTWORK, "crit_ember")

	var reloaded := SaveData.from_dict(
		SaveFixture.through_json(game_state.save_data.to_dict()), game_content
	)

	assert_true(reloaded.is_ok, "%s: %s" % [reloaded.code, reloaded.message])


func test_an_unknown_effect_is_refused_without_changing_anything() -> void:
	start_with(character_with_inventory({}))
	var state_before := game_state.save_data

	var outcome := game_state.add_debug_equipment_to_storage(
		"copper_ring", ItemQuality.Tier.ARTWORK, "blitzschlag"
	)

	assert_rejected_without_effect(outcome, ErrorCodes.SAVE_INVALID_ARTWORK_EFFECT, state_before)


func test_two_artwork_rings_get_two_instances_with_their_own_effects() -> void:
	start_with(character_with_inventory({}))

	game_state.add_debug_equipment_to_storage("copper_ring", ItemQuality.Tier.ARTWORK, "twin_fire")
	game_state.add_debug_equipment_to_storage("copper_ring", ItemQuality.Tier.ARTWORK, "ember_core")

	var effects: Array[String] = []
	effects.assign(game_state.save_data.item_artwork_effects.values())
	effects.sort()
	assert_eq(effects, ["ember_core", "twin_fire"] as Array[String])
	assert_eq(game_state.save_data.item_artwork_effects.size(), 2)
