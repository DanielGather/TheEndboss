extends GameStateTestCase

# Neu (PRD Barriere/Schwarzglut/Verderben 6.6 und 5.1, Etappe 5): verderbte Runen über den
# `GameState`: einsetzen und herausnehmen (das Stück behält seine Instanz-ID), zerlegen (die Daten
# verschwinden mit dem Stück) und zerstören. Der Lehrlingsstab im aktiven Raster hat 1 Platz.

const STAFF_ID: String = "test-staff"


## Ein Charakter mit Lehrlingsstab und einem verderbten Stück dieser Rune im Lager.
func _character_with_piece(rune_id: StringName, level: int) -> SaveData:
	var save_data := SaveFixture.with_staff(character_with_inventory({}), game_content)
	var store := save_data.meta_progression.corrupted_runes
	var addition := save_data.holdings.add_equipment_to_storage(
		CorruptedRuneItemDef.item_id_for(rune_id, level),
		store.next_instance_id(),
		ErrorCodes.GRID_NO_SPACE,
		"",
		game_content
	)
	assert_true(addition.is_ok, addition.message)
	return save_data.with_holdings((addition as HoldingsAddition).holdings).with_meta_progression(
		save_data.meta_progression.with_corrupted_runes(store.with_new_rune(rune_id, level))
	)


func test_inserting_and_removing_a_piece_keeps_its_instance_and_saves() -> void:
	start_with(_character_with_piece(&"pierce", 4))

	var inserted := game_state.insert_corrupted_rune(STAFF_ID, "corrupted-rune-0", 0)

	assert_true(inserted.is_ok, inserted.message)
	assert_saved_once()
	assert_false(game_state.save_data.holdings.has_instance("corrupted-rune-0"))
	var loadout := game_state.get_staff_loadout() as StaffLoadout
	assert_eq(loadout.runes[0].corrupted.instance_id, "corrupted-rune-0")
	assert_eq(loadout.runes[0].level, 4)

	var removed := game_state.remove_rune(STAFF_ID, 0)

	assert_true(removed.is_ok, removed.message)
	assert_eq(
		game_state.save_data.holdings.find_entry("corrupted-rune-0").item_id,
		"corrupted_rune_pierce_4"
	)
	assert_not_null(game_state.get_corrupted_runes().get_rune("corrupted-rune-0"))


func test_swapping_puts_the_piece_in_and_the_old_rune_back() -> void:
	var save_data := SaveFixture.with_materials(
		_character_with_piece(&"pierce", 3), {"rune_burst_1": 1}, game_content
	)
	start_with(save_data)
	assert_true(game_state.insert_rune(STAFF_ID, "rune_burst_1", 0).is_ok)

	var swapped := game_state.swap_corrupted_rune(STAFF_ID, "corrupted-rune-0", 0)

	assert_true(swapped.is_ok, swapped.message)
	assert_eq(game_state.save_data.holdings.count_of("rune_burst_1"), 1)
	assert_eq(
		game_state.get_staff_runes().get_set(STAFF_ID).get_support(0).instance_id,
		"corrupted-rune-0"
	)


func test_dismantling_a_piece_gives_black_ember_and_forgets_its_data() -> void:
	start_with(_character_with_piece(&"burst", 3))

	var outcome := game_state.dismantle_corrupted_rune("corrupted-rune-0")

	assert_true(outcome.is_ok, outcome.message)
	assert_false(game_state.save_data.holdings.has_instance("corrupted-rune-0"))
	assert_null(game_state.get_corrupted_runes().get_rune("corrupted-rune-0"))
	assert_eq(
		game_state.save_data.holdings.count_of("black_ember"),
		game_content.runes.black_ember.dismantle_quantity
	)
	assert_saved_once()


func test_a_piece_below_the_dismantle_level_stays() -> void:
	start_with(_character_with_piece(&"burst", 2))
	var before := game_state.save_data

	var outcome := game_state.dismantle_corrupted_rune("corrupted-rune-0")

	assert_rejected_without_effect(outcome, ErrorCodes.RUNE_DISMANTLE_LEVEL_TOO_LOW, before)
	assert_eq(game_state.check_corrupted_rune_dismantle("corrupted-rune-0").code, outcome.code)


func test_dismantling_needs_a_piece_in_the_possession() -> void:
	start_with(_character_with_piece(&"burst", 3))
	assert_true(game_state.insert_corrupted_rune(STAFF_ID, "corrupted-rune-0", 0).is_ok)

	assert_eq(
		game_state.check_corrupted_rune_dismantle("corrupted-rune-0").code,
		ErrorCodes.RUNE_DISMANTLE_NOT_POSSIBLE,
		"aus einem Stab wird nicht zerlegt"
	)
	assert_eq(
		game_state.check_corrupted_rune_dismantle(STAFF_ID).code,
		ErrorCodes.RUNE_DISMANTLE_NOT_POSSIBLE
	)


func test_destroying_a_piece_forgets_its_data() -> void:
	start_with(_character_with_piece(&"pierce", 1))

	var outcome := game_state.destroy_item("corrupted-rune-0")

	assert_true(outcome.is_ok, outcome.message)
	assert_false(game_state.save_data.holdings.has_instance("corrupted-rune-0"))
	assert_null(game_state.get_corrupted_runes().get_rune("corrupted-rune-0"))
