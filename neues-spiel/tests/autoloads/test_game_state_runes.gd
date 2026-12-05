extends GameStateTestCase

# Neu (PRD Stäbe/Runen/Passivbaum 5.6, Etappe 3): `GameState` liefert den Aufbau des Stabs im
# aktiven Raster, die Runen wirken vor Schlüsselknoten und Talenten, und jede Änderung an den Runen
# meldet `stats_changed`.

const STAFF: String = "staff-1"


func _character(
	with_skill_rune: bool = true,
	in_active_grid: bool = true,
	skill_rune_id: StringName = &"fireball"
) -> SaveData:
	var staff_entry := GridItemEntry.create(STAFF, "iron_staff_volley", 0, 0, 0)
	var active: Array[GridItemEntry] = []
	var storage: Array[GridItemEntry] = []
	if in_active_grid:
		active.append(staff_entry)
	else:
		storage.append(staff_entry)
	var holdings := SaveFixture.holdings_with(
		{"rune_pierce_2": 1}, game_content, ItemHoldings.create(active, storage)
	)
	var save_data := SaveData.create_new(game_content).with_holdings(holdings)
	if not with_skill_rune:
		return save_data
	var rune_sets: Dictionary[String, StaffRuneSet] = {STAFF: StaffRuneSet.create(skill_rune_id)}
	return save_data.with_meta_progression(
		save_data.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
	)


func test_the_loadout_is_the_staff_in_the_active_grid() -> void:
	start_with(_character())

	var loadout := game_state.get_staff_loadout() as StaffLoadout

	assert_not_null(loadout)
	assert_eq(loadout.staff.id, "iron_staff_volley")
	assert_true(game_state.check_run_start().is_ok)


func test_without_a_staff_in_the_active_grid_no_run_may_start() -> void:
	start_with(_character(true, false))

	assert_eq(game_state.get_staff_loadout().code, ErrorCodes.RUN_NO_STAFF)
	assert_eq(game_state.check_run_start().code, ErrorCodes.RUN_NO_STAFF)


func test_without_a_skill_rune_no_run_may_start() -> void:
	start_with(_character(false))

	assert_eq(game_state.check_run_start().code, ErrorCodes.RUN_NO_SKILL_RUNE)


func test_inserting_a_rune_announces_the_stats_and_changes_the_skill() -> void:
	start_with(_character())

	var outcome := game_state.insert_rune(STAFF, "rune_pierce_2", 0)

	assert_true(outcome.is_ok, outcome.message)
	assert_signal_emit_count(game_state, "stats_changed", 1)
	assert_saved_once()
	var tally := AbilityEffectTally.from_effects(
		game_state.get_mastery_effects(AbilityHit.SOURCE_FIREBALL)
	)
	assert_eq(tally.pierce_hit_limit, 2)
	assert_eq(
		AbilityEffectTally.from_effects(game_state.get_boss_ability_effects()).pierce_hit_limit, 2
	)


func test_removing_the_rune_takes_its_effect_away() -> void:
	start_with(_character())
	game_state.insert_rune(STAFF, "rune_pierce_2", 0)

	var outcome := game_state.remove_rune(STAFF, 0)

	assert_true(outcome.is_ok, outcome.message)
	assert_signal_emit_count(game_state, "stats_changed", 2)
	# Der Eisenstab der Salve bringt weiter seinen Rhythmus mit; der Durchschlag der Rune ist weg.
	assert_eq(
		AbilityEffectTally.from_effects(game_state.get_boss_ability_effects()).pierce_hit_limit, 0
	)


func test_swapping_a_rune_is_one_saved_change() -> void:
	start_with(_character())

	var outcome := game_state.swap_rune(STAFF, "rune_pierce_2", 1)

	assert_true(outcome.is_ok, outcome.message)
	assert_signal_emit_count(game_state, "stats_changed", 1)
	assert_saved_once()
	assert_eq(game_state.get_staff_runes().get_set(STAFF).get_support(1).rune_id, &"pierce")


func test_runes_do_nothing_while_the_staff_lies_in_the_storage() -> void:
	start_with(_character(true, false))

	game_state.insert_rune(STAFF, "rune_pierce_2", 0)

	assert_true(game_state.get_boss_ability_effects().is_empty())
	assert_true(game_state.get_mastery_effects(AbilityHit.SOURCE_FIREBALL).is_empty())


# PRD Kettenblitz/Pulsschlag 5.1, Etappe 3: Der Kettenblitz hat keinen Talentbaum, bekommt aber die
# Runen seines Stabs und die Stabeigenschaft (hier die Salve des Eisenstabs). Eine Projektil-Rune
# passt nicht zu ihm und wirkt nicht.
func test_the_chain_lightning_gets_its_staff_without_a_talent_tree() -> void:
	start_with(_character(true, true, &"chain_lightning"))
	game_state.insert_rune(STAFF, "rune_pierce_2", 0)

	assert_eq(game_state.get_start_ability_id(), DungeonAbility.Id.CHAIN_LIGHTNING)
	var tally := AbilityEffectTally.from_effects(
		game_state.get_mastery_effects(AbilityHit.SOURCE_CHAIN_LIGHTNING)
	)
	assert_gt(tally.volley_shots, 1)
	assert_eq(tally.pierce_hit_limit, 0)
	assert_true(game_state.get_mastery_effects(AbilityHit.SOURCE_FIREBALL).is_empty())
