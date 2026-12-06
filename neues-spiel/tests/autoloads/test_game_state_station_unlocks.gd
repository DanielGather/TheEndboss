extends GameStateTestCase

# Neu (Daniel, 06.12.2026: „Stations-Level entfallen“): Über den `GameState` ist Eisen schmelzen
# gesperrt, bis Krypta Stufe 1 geschafft ist (gebucht über `record_dungeon_result`, wie nach einem
# Lauf), und nichts gibt mehr Berufs-XP: Rahmen herstellen, schmelzen, einschmelzen, ein Relikt
# prägen und Runen verschmelzen lassen `save_data.skills` unverändert und melden kein Level-up.

const IRON_ORE := "raw_ore_iron"
const FRAME: String = "frame-1"


func _clear_crypt(tier: int = 1) -> void:
	var outcome := game_state.record_dungeon_result(
		game_content.dungeon.get_dungeon("crypt"), tier, true
	)
	assert_true(outcome.is_ok, outcome.message)


## Ein Stand mit krummen Werten in jedem Beruf: Eine Aktion, die XP gutschreibt, fiele auf.
func _with_skills(save_data: SaveData) -> SaveData:
	return save_data.with_skills(
		SkillSet.create(
			SkillProgress.create(3, 150), SkillProgress.create(2, 70), SkillProgress.create(4, 333)
		)
	)


func _skills_document() -> Dictionary:
	return game_state.save_data.to_dict()["skills"]


func _assert_no_station_xp(skills_before: Dictionary) -> void:
	assert_eq(_skills_document(), skills_before, "kein Beruf bekommt XP")
	assert_signal_not_emitted(game_state, "skill_changed")
	for game_event in game_state.events:
		assert_eq(game_event.kind, GameEvent.Kind.CRAFTED, game_event.message)
		assert_false(game_event.message.contains("XP"), game_event.message)


func _ids(raw_ids: Array) -> Array[String]:
	var typed_ids: Array[String] = []
	typed_ids.assign(raw_ids)
	return typed_ids


# Freischaltung


func test_iron_smelting_is_refused_until_the_first_crypt_tier_is_cleared() -> void:
	start_with(character_with_inventory({IRON_ORE: 20}))
	var state_before := game_state.save_data

	var refused := game_state.craft_smelting_recipe("smelt_ingot_iron")

	assert_rejected_without_effect(refused, ErrorCodes.RECIPE_LOCKED, state_before)
	assert_eq(refused.message, "Schaffe Krypta Stufe 1")

	_clear_crypt()
	var smelted := game_state.craft_smelting_recipe("smelt_ingot_iron")

	assert_true(smelted.is_ok, "%s: %s" % [smelted.code, smelted.message])
	assert_eq(game_state.save_data.holdings.count_of("ingot_iron"), 1)
	assert_eq(game_state.save_data.holdings.count_of(IRON_ORE), 10)


func test_a_failed_crypt_run_does_not_unlock_iron() -> void:
	start_with(character_with_inventory({IRON_ORE: 20}))
	game_state.record_dungeon_result(game_content.dungeon.get_dungeon("crypt"), 1, false)

	var refused := game_state.craft_smelting_recipe("smelt_ingot_iron")

	assert_eq(refused.code, ErrorCodes.RECIPE_LOCKED)


func test_the_furnace_smelts_iron_only_after_the_first_crypt_tier() -> void:
	var base := SaveData.create_new(game_content)
	start_with(base.with_holdings(SmelterFixture.holdings([[IRON_ORE, 20]])))

	var refused := game_state.smelt_in_smelter(SmelterFixture.STATION_ID, 5)
	assert_eq(refused.code, ErrorCodes.RECIPE_LOCKED)
	assert_eq(game_state.preview_smelter(SmelterFixture.STATION_ID).code, ErrorCodes.RECIPE_LOCKED)

	_clear_crypt()
	var smelted := game_state.smelt_in_smelter(SmelterFixture.STATION_ID, 5)

	assert_true(smelted.is_ok, "%s: %s" % [smelted.code, smelted.message])
	assert_eq((smelted as SmeltResult).ingots_made, 2)
	assert_eq(
		SmelterFixture.count_in(
			game_state.save_data.holdings, SmelterFixture.OUTPUT_ID, "ingot_iron"
		),
		2
	)


func test_mithril_stays_locked_whatever_is_cleared() -> void:
	start_with(character_with_inventory({"raw_ore_mithril": 5}))
	_clear_crypt(5)

	var refused := game_state.craft_smelting_recipe("smelt_ingot_mithril")

	assert_eq(refused.code, ErrorCodes.RECIPE_LOCKED)
	assert_eq(refused.message, "Noch nicht verfügbar.")


func test_every_frame_can_be_crafted_on_a_new_character_with_the_ingots() -> void:
	for recipe in game_content.jewelcrafting_recipes:
		var materials: Dictionary[String, int] = {}
		for recipe_input in recipe.inputs:
			materials[recipe_input.item_id] = recipe_input.quantity
		start_with(character_with_inventory(materials))

		var outcome := game_state.craft_jewelcrafting_recipe(recipe.id)

		assert_true(outcome.is_ok, "%s: %s %s" % [recipe.id, outcome.code, outcome.message])


# Keine Berufs-XP


func test_crafting_a_frame_grants_no_station_xp() -> void:
	start_with(_with_skills(character_with_inventory({"ingot_copper": 20})))
	var skills_before := _skills_document()

	var outcome := game_state.craft_jewelcrafting_recipe("craft_copper_wedge_frame")

	assert_true(outcome.is_ok, outcome.message)
	_assert_no_station_xp(skills_before)


func test_smelting_grants_no_station_xp() -> void:
	start_with(_with_skills(character_with_inventory({"raw_ore_copper": 10})))
	var skills_before := _skills_document()

	var outcome := game_state.craft_smelting_recipe("smelt_ingot_copper")

	assert_true(outcome.is_ok, outcome.message)
	assert_eq(game_state.events.size(), 1)
	assert_eq(game_state.events[0].message, "+1x ingot_copper")
	_assert_no_station_xp(skills_before)


func test_smelting_in_the_furnace_grants_no_station_xp() -> void:
	var base := _with_skills(SaveData.create_new(game_content))
	start_with(base.with_holdings(SmelterFixture.holdings([["raw_ore_copper", 50]])))
	var skills_before := _skills_document()

	var outcome := game_state.smelt_in_smelter(SmelterFixture.STATION_ID, 5)

	assert_true(outcome.is_ok, outcome.message)
	assert_eq((outcome as SmeltResult).ingots_made, 5)
	_assert_no_station_xp(skills_before)


func test_salvaging_a_frame_grants_no_station_xp() -> void:
	var base := _with_skills(character_with_inventory({}))
	var storage: Array[GridItemEntry] = []
	storage.append_array(base.storage_grid)
	storage.append(GridItemEntry.create(FRAME, "copper_bar_frame", 6, 0, 0))
	start_with(base.with_storage_grid(storage))
	var skills_before := _skills_document()

	var outcome := game_state.salvage_items(_ids([FRAME]))

	assert_true(outcome.is_ok, outcome.message)
	assert_false(game_state.save_data.holdings.has_instance(FRAME))
	_assert_no_station_xp(skills_before)


func test_imprinting_a_relic_grants_no_station_xp() -> void:
	start_with(_with_skills(character_with_hat_in_the_storage({"ingot_copper": 40})))
	assert_true(game_state.add_debug_relic("glutsplitter", 0.7).is_ok)
	var skills_before := _skills_document()

	var outcome := game_state.imprint_relic(HAT, "relic-0")

	assert_true(outcome.is_ok, "%s: %s" % [outcome.code, outcome.message])
	assert_eq(game_state.get_relics().get_sockets(HAT)[0].relic_id, "glutsplitter")
	_assert_no_station_xp(skills_before)


func test_imprinting_needs_no_jeweler_level() -> void:
	start_with(character_with_hat_in_the_storage({"ingot_copper": 40}))
	game_state.add_debug_relic("glutsplitter", 0.7)

	assert_true(game_state.check_imprint_relic(HAT, "relic-0").is_ok)


func test_merging_runes_grants_no_station_xp() -> void:
	start_with(_with_skills(character_with_inventory({"rune_burst_1": 3, "ingot_copper": 1})))
	var skills_before := _skills_document()

	var outcome := game_state.merge_runes("rune_burst_1")

	assert_true(outcome.is_ok, outcome.message)
	assert_eq(game_state.save_data.holdings.count_of("rune_burst_2"), 1)
	_assert_no_station_xp(skills_before)
