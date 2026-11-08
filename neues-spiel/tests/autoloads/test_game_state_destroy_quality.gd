extends GameStateTestCase

# Neu, ohne TS-Vorlage (PRD Crafting-Qualität 6, Etappe 2): Zerstören räumt Qualität und
# Kunstwerk-Effekt der Instanz mit auf. Der Mitleids-Zähler gehört dem Beruf und bleibt.


func _find_ring() -> GridItemEntry:
	for grid_entry in game_state.save_data.storage_grid:
		if grid_entry.item_id == "copper_ring":
			return grid_entry
	return null


func test_destroying_an_artwork_ring_removes_its_quality_and_effect() -> void:
	start_with(character_with_inventory({}))
	game_state.add_debug_equipment_to_storage("copper_ring", ItemQuality.Tier.ARTWORK, "twin_fire")
	var ring_instance_id := _find_ring().instance_id

	var outcome := game_state.destroy_item(ring_instance_id)

	assert_true(outcome.is_ok, outcome.message)
	assert_false(game_state.save_data.item_qualities.has(ring_instance_id))
	assert_false(game_state.save_data.item_artwork_effects.has(ring_instance_id))
	assert_null(_find_ring())


func test_destroying_one_ring_keeps_the_quality_data_of_the_other() -> void:
	start_with(character_with_inventory({}))
	game_state.add_debug_equipment_to_storage("copper_ring", ItemQuality.Tier.ARTWORK, "twin_fire")
	game_state.add_debug_equipment_to_storage("copper_ring", ItemQuality.Tier.ARTWORK, "ember_core")
	var destroyed_instance_id := _find_ring().instance_id

	game_state.destroy_item(destroyed_instance_id)

	assert_eq(game_state.save_data.item_qualities.size(), 1)
	assert_eq(game_state.save_data.item_artwork_effects.size(), 1)
	assert_false(game_state.save_data.item_qualities.has(destroyed_instance_id))


func test_destroying_keeps_the_pity_counter_of_the_skill() -> void:
	var pity: Dictionary[Skills.SkillType, int] = {Skills.SkillType.JEWELCRAFTING: 12}
	start_with(
		character_with_inventory({}).with_quality_data(
			{} as Dictionary[String, int], {} as Dictionary[String, String], pity
		)
	)
	game_state.add_debug_equipment_to_storage("copper_ring", ItemQuality.Tier.ARTWORK, "twin_fire")

	game_state.destroy_item(_find_ring().instance_id)

	assert_eq(game_state.save_data.quality_pity[Skills.SkillType.JEWELCRAFTING], 12)
