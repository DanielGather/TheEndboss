extends GameStateTestCase

# Neu, ohne TS-Vorlage (PRD Einschmelzen 4, Etappe 2): `GameState.salvage_items` schmilzt Ausrüstung
# ein, räumt Upgrade-Stufe, Qualität und geprägte Relikte der Stücke mit auf und speichert einmal.
# Erwartet aus der echten Config: Der Kupferhut (gear_head) hat seit dem Item-Umbau kein Rezept
# mehr und gibt nur eine kleine Essenz (Normal und Gut). Der Rahmen „Riegel“
# (craft_copper_bar_frame: 20 Kupferbarren) gibt bei 20 % dazu 4 Kupferbarren. Berufs-XP gibt es
# nicht mehr (Daniel, 06.12.2026).

const FRAME: String = "frame-1"


func _with_relic_on_the_hat(base: SaveData) -> SaveData:
	var minted: Array[MintedRelic] = [MintedRelic.create("glutsplitter", PackedFloat32Array([0.4]))]
	return base.with_meta_progression(
		base.meta_progression.with_relics(RelicHoldings.create_empty().with_sockets(HAT, minted))
	)


func _ids(raw_ids: Array) -> Array[String]:
	var typed_ids: Array[String] = []
	typed_ids.assign(raw_ids)
	return typed_ids


func test_salvaging_the_hat_gives_only_the_essence_and_saves() -> void:
	start_with(character_with_hat_in_the_storage())
	var copper_before := game_state.save_data.holdings.count_of("ingot_copper")

	var outcome := game_state.salvage_items(_ids([HAT]))

	assert_true(outcome.is_ok, outcome.message)
	assert_false(game_state.save_data.holdings.has_instance(HAT))
	assert_eq(game_state.save_data.holdings.count_of("ingot_copper"), copper_before)
	assert_eq(game_state.save_data.holdings.count_of("essence_small"), 1)
	assert_eq(game_state.save_data.skills.smithing.xp, 0)
	assert_eq(game_state.save_data.skills.jewelcrafting.xp, 0)
	assert_saved_once()
	assert_signal_emitted(game_state, "inventory_changed")
	assert_signal_not_emitted(game_state, "skill_changed")


func test_salvaging_a_frame_gives_ingots_and_essence_but_no_xp_and_saves() -> void:
	var base := character_with_inventory({})
	var storage: Array[GridItemEntry] = []
	storage.append_array(base.storage_grid)
	storage.append(GridItemEntry.create(FRAME, "copper_bar_frame", 6, 0, 0))
	start_with(base.with_storage_grid(storage))
	var copper_before := game_state.save_data.holdings.count_of("ingot_copper")

	var outcome := game_state.salvage_items(_ids([FRAME]))

	assert_true(outcome.is_ok, outcome.message)
	assert_false(game_state.save_data.holdings.has_instance(FRAME))
	assert_eq(game_state.save_data.holdings.count_of("ingot_copper"), copper_before + 4)
	assert_eq(game_state.save_data.holdings.count_of("essence_small"), 1)
	assert_eq(game_state.save_data.skills.jewelcrafting.xp, 0)
	assert_eq(game_state.save_data.skills.smithing.xp, 0)
	assert_saved_once()
	assert_signal_emitted(game_state, "inventory_changed")
	assert_signal_not_emitted(game_state, "skill_changed")


func test_salvaging_forgets_upgrade_quality_and_minted_relics() -> void:
	var upgrades: Dictionary[String, int] = {HAT: 2}
	var qualities: Dictionary[String, int] = {HAT: ItemQuality.Tier.GOOD}
	start_with(
		_with_relic_on_the_hat(
			character_with_hat_in_the_storage().with_item_upgrades(upgrades).with_quality_data(
				qualities, {} as Dictionary[String, String], {} as Dictionary[Skills.SkillType, int]
			)
		)
	)

	var outcome := game_state.salvage_items(_ids([HAT]))

	assert_true(outcome.is_ok, outcome.message)
	assert_false(game_state.save_data.item_upgrades.has(HAT))
	assert_false(game_state.save_data.item_qualities.has(HAT))
	assert_eq(game_state.get_relics().get_sockets(HAT).size(), 0)
	assert_signal_emitted(game_state, "relics_changed")


func test_an_item_of_the_active_grid_changes_the_stats() -> void:
	start_with(character_with_hat_in_the_active_grid())

	var outcome := game_state.salvage_items(_ids([HAT]))

	assert_true(outcome.is_ok, outcome.message)
	assert_eq(game_state.save_data.active_grid.size(), 0)
	assert_signal_emitted(game_state, "stats_changed")


func test_an_unknown_item_is_refused_without_effect() -> void:
	start_with(character_with_hat_in_the_storage())
	var state_before := game_state.save_data

	var outcome := game_state.salvage_items(_ids(["nope"]))

	assert_rejected_without_effect(outcome, ErrorCodes.SALVAGE_UNKNOWN_INSTANCE, state_before)


func test_without_a_game_nothing_happens() -> void:
	var outcome := game_state.salvage_items(_ids([HAT]))

	assert_eq(outcome.code, ErrorCodes.GAME_STATE_NOT_LOADED)
	assert_not_saved()


func test_the_check_shows_the_return_without_changing_anything() -> void:
	start_with(character_with_hat_in_the_storage())
	var state_before := game_state.save_data

	var check := game_state.check_salvage(_ids([HAT]))

	assert_true(check.is_ok, check.message)
	assert_eq(
		(check as SalvagePlan).total_yield.essences, {"essence_small": 1} as Dictionary[String, int]
	)
	assert_same(game_state.save_data, state_before)
	assert_not_saved()
