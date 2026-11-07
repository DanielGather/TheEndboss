extends GameStateTestCase

# Neu, ohne TS-Vorlage (PRD Crafting-Qualität 3 und 8, Etappe 3): `GameState` würfelt die Qualität
# beim Herstellen von Schmuck (mit dem eigenen Zufallsgenerator `quality_rng`, in Tests mit festem
# Seed), speichert sie an der Instanz und bietet die Dev-Werkzeuge: Qualität erzwingen,
# Verteilung würfeln (ohne Material und ohne Speichern), Mitleids-Zähler anzeigen und zurücksetzen.

const TIER := ItemQuality.Tier


func _start_rich(inventory: Dictionary[String, int] = {"ingot_copper": 100}) -> void:
	start_with(character_with_inventory(inventory))
	game_state.quality_rng.seed = 123


func _crafted_ring() -> GridItemEntry:
	for grid_entry in game_state.save_data.storage_grid:
		if grid_entry.item_id == "copper_ring":
			return grid_entry
	return null


# Würfeln beim Herstellen


func test_crafting_a_ring_stores_the_rolled_quality_on_the_instance_and_saves_once() -> void:
	_start_rich()
	game_state.debug_force_next_quality(TIER.FINE, "")

	var outcome := game_state.craft_jewelcrafting_recipe("craft_copper_ring")

	assert_true(outcome.is_ok, outcome.message)
	var ring := _crafted_ring()
	assert_eq(game_state.save_data.item_qualities[ring.instance_id], TIER.FINE)
	assert_saved_once()


func test_crafting_a_frame_stores_no_quality_and_keeps_the_pity() -> void:
	_start_rich()

	game_state.craft_jewelcrafting_recipe("craft_copper_setting_frame")

	assert_eq(game_state.save_data.item_qualities, {})
	assert_eq(game_state.get_quality_pity(Skills.SkillType.JEWELCRAFTING), 0)


func test_the_result_of_crafting_with_a_random_roll_passes_the_load_check() -> void:
	_start_rich({"ingot_copper": 400})
	for craft_index in 40:
		assert_true(game_state.craft_jewelcrafting_recipe("craft_copper_ring").is_ok)

	var reloaded := SaveData.from_dict(
		SaveFixture.through_json(game_state.save_data.to_dict()), game_content
	)

	assert_true(reloaded.is_ok, "%s: %s" % [reloaded.code, reloaded.message])


func test_the_pity_counter_is_saved_with_the_game() -> void:
	_start_rich()
	game_state.debug_force_next_quality(TIER.GOOD, "")

	game_state.craft_jewelcrafting_recipe("craft_copper_ring")

	assert_eq(game_state.get_quality_pity(Skills.SkillType.JEWELCRAFTING), 1)
	assert_eq(game_state.save_data.to_dict()["quality_pity"], {"jewelcrafting": 1})


func test_the_30th_craft_without_a_masterwork_is_at_least_a_masterwork() -> void:
	var pity: Dictionary[Skills.SkillType, int] = {Skills.SkillType.JEWELCRAFTING: 29}
	start_with(
		character_with_inventory({"ingot_copper": 10}).with_quality_data(
			{} as Dictionary[String, int], {} as Dictionary[String, String], pity
		)
	)

	game_state.craft_jewelcrafting_recipe("craft_copper_ring")

	var tier: int = game_state.save_data.item_qualities.get(
		_crafted_ring().instance_id, TIER.NORMAL
	)
	assert_gte(tier, TIER.MASTERWORK)
	assert_eq(game_state.get_quality_pity(Skills.SkillType.JEWELCRAFTING), 0)


# Dev: Qualität erzwingen


func test_a_forced_quality_counts_for_the_next_ring_only() -> void:
	_start_rich()
	game_state.debug_force_next_quality(TIER.MASTERWORK, "")

	game_state.craft_jewelcrafting_recipe("craft_copper_ring")
	var first_ring_id := _crafted_ring().instance_id
	assert_false(game_state.has_forced_quality())
	game_state.craft_jewelcrafting_recipe("craft_copper_ring")

	assert_eq(game_state.save_data.item_qualities[first_ring_id], TIER.MASTERWORK)
	assert_eq(game_state.save_data.item_qualities.size() <= 2, true)


func test_a_frame_does_not_use_up_a_forced_quality() -> void:
	_start_rich()
	game_state.debug_force_next_quality(TIER.GOOD, "")

	game_state.craft_jewelcrafting_recipe("craft_copper_setting_frame")

	assert_true(game_state.has_forced_quality())


func test_a_forced_artwork_needs_a_known_effect() -> void:
	_start_rich()

	var without_effect := game_state.debug_force_next_quality(TIER.ARTWORK, "")
	var unknown_effect := game_state.debug_force_next_quality(TIER.ARTWORK, "blitzschlag")
	var valid := game_state.debug_force_next_quality(TIER.ARTWORK, "melting_point")

	assert_eq(without_effect.code, ErrorCodes.SAVE_INVALID_ARTWORK_EFFECT)
	assert_eq(unknown_effect.code, ErrorCodes.SAVE_INVALID_ARTWORK_EFFECT)
	assert_true(valid.is_ok)


func test_a_forced_artwork_lands_in_the_storage_with_its_effect() -> void:
	_start_rich()
	game_state.debug_force_next_quality(TIER.ARTWORK, "phoenix_feather")

	game_state.craft_jewelcrafting_recipe("craft_copper_ring")

	var ring_id := _crafted_ring().instance_id
	assert_eq(game_state.save_data.item_qualities[ring_id], TIER.ARTWORK)
	assert_eq(game_state.save_data.item_artwork_effects[ring_id], "phoenix_feather")


# Dev: Verteilung würfeln


func test_rolling_1000_times_counts_every_roll_and_changes_nothing() -> void:
	_start_rich()
	var state_before := game_state.save_data

	var counts := game_state.debug_roll_distribution("craft_copper_ring", 1000)

	var total := 0
	for tier in counts:
		total += counts[tier]
	assert_eq(total, 1000)
	assert_same(game_state.save_data, state_before, "kein Material, keine Instanz, kein Speichern")
	assert_eq(repository.saved_documents.size(), 0)


func test_the_distribution_is_plausible_for_a_level_1_ring() -> void:
	_start_rich()

	var counts := game_state.debug_roll_distribution("craft_copper_ring", 1000)

	# Gut ist mit 25 % die häufigste Stufe über Normal; Normal ist der Rest (etwa 60 %).
	assert_gt(counts.get(TIER.NORMAL, 0), counts.get(TIER.GOOD, 0))
	assert_gt(counts.get(TIER.GOOD, 0), counts.get(TIER.FINE, 0))
	assert_gt(counts.get(TIER.FINE, 0), 0)


func test_rolling_a_frame_or_an_unknown_recipe_gives_an_empty_distribution() -> void:
	_start_rich()

	assert_eq(game_state.debug_roll_distribution("craft_copper_setting_frame", 100), {})
	assert_eq(game_state.debug_roll_distribution("craft_nothing", 100), {})


# Dev: Mitleids-Zähler


func test_the_pity_counter_can_be_reset() -> void:
	_start_rich()
	game_state.debug_force_next_quality(TIER.GOOD, "")
	game_state.craft_jewelcrafting_recipe("craft_copper_ring")

	var outcome := game_state.debug_reset_quality_pity(Skills.SkillType.JEWELCRAFTING)

	assert_true(outcome.is_ok)
	assert_eq(game_state.get_quality_pity(Skills.SkillType.JEWELCRAFTING), 0)


func test_without_a_game_the_dev_tools_refuse() -> void:
	assert_eq(
		game_state.debug_reset_quality_pity(Skills.SkillType.JEWELCRAFTING).code,
		ErrorCodes.GAME_STATE_NOT_LOADED
	)
	assert_eq(
		game_state.debug_force_next_quality(TIER.GOOD, "").code, ErrorCodes.GAME_STATE_NOT_LOADED
	)
