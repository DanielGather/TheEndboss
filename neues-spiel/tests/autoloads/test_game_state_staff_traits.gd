extends GameStateTestCase

# Neu (PRD Stäbe/Runen/Passivbaum 4.4, Etappe 3a): Der Blutpakt des Knochenzepters kostet Leben, und
# das steht in den Endwerten des Spielers.

const STAFF: String = "staff-1"


func _character(in_active_grid: bool) -> SaveData:
	var staff_entry := GridItemEntry.create(STAFF, "deathknight_staff", 0, 0, 0)
	var active: Array[GridItemEntry] = []
	var storage: Array[GridItemEntry] = []
	if in_active_grid:
		active.append(staff_entry)
	else:
		storage.append(staff_entry)
	var holdings := SaveFixture.holdings_with(
		{"rune_pierce_1": 1, "rune_burst_1": 1}, game_content, ItemHoldings.create(active, storage)
	)
	var save_data := SaveData.create_new(game_content).with_holdings(holdings)
	var rune_sets: Dictionary[String, StaffRuneSet] = {STAFF: StaffRuneSet.create(&"fireball")}
	return save_data.with_meta_progression(
		save_data.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
	)


func test_every_rune_in_the_blood_pact_staff_costs_life() -> void:
	start_with(_character(true))
	var full_hp := game_state.get_final_stats().max_hp.total

	game_state.insert_rune(STAFF, "rune_pierce_1", 0)
	var with_one := game_state.get_final_stats().max_hp.total
	game_state.insert_rune(STAFF, "rune_burst_1", 1)
	var with_two := game_state.get_final_stats().max_hp.total

	assert_almost_eq(with_one, full_hp * 0.85, 0.0001)
	assert_almost_eq(with_two, full_hp * 0.7, 0.0001)
	assert_signal_emit_count(game_state, "stats_changed", 2)


func test_the_staff_in_the_storage_costs_nothing() -> void:
	start_with(_character(false))
	var full_hp := game_state.get_final_stats().max_hp.total

	game_state.insert_rune(STAFF, "rune_pierce_1", 0)

	assert_almost_eq(game_state.get_final_stats().max_hp.total, full_hp, 0.0001)
