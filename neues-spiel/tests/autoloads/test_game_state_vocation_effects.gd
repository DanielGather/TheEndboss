extends GameStateTestCase

# Neu (PRD Berufungen und Passivbaum 4.2–4.4 und 5.7, Etappe 3): Die Knoten der Berufung wirken.
# Ihre Werte gehen in die Endwerte im Kampf (`get_final_stats`), nicht in die gemessene Stärke
# (`get_measured_final_stats`, Stärke der Wert-Vorschau); ihre Effekte gehen an die Fähigkeiten,
# ihre Regeln in `get_character_rules`. Vergeben meldet `stats_changed` (Regel 9).

const TOLERANCE: float = 0.0001
const STORM_B: Array[String] = ["aufgeladen", "wolkenlaeufer", "wetterleuchten", "schneller_schlag"]


func test_vocation_values_count_in_the_fight_but_not_in_the_measured_power() -> void:
	start_with(VocationFixture.save_with_vocation(game_content, &"sturmrufer", STORM_B))

	var fight := game_state.get_final_stats()
	var measured := game_state.get_measured_final_stats()

	assert_almost_eq(fight.move_speed.total - measured.move_speed.total, 5.0, TOLERANCE)
	assert_almost_eq(fight.crit_chance.total - measured.crit_chance.total, 0.03, TOLERANCE)
	assert_almost_eq(
		fight.cooldown_reduction.total - measured.cooldown_reduction.total, 0.05, TOLERANCE
	)


func test_the_measured_power_is_the_same_with_and_without_vocation() -> void:
	start_with(SaveData.create_new(game_content))
	var without := game_state._measure_power(game_state.get_allocated_passive_nodes()).power
	var stats_without := game_state.get_final_stats()
	start_with(VocationFixture.save_with_vocation(game_content, &"sturmrufer", STORM_B))

	var with_vocation := game_state._measure_power(game_state.get_allocated_passive_nodes()).power

	assert_almost_eq(with_vocation, without, TOLERANCE)
	assert_almost_eq(
		game_state.get_measured_final_stats().move_speed.total,
		stats_without.move_speed.total,
		TOLERANCE
	)


func test_fire_nodes_do_not_count_in_the_measured_power_either() -> void:
	start_with(SaveData.create_new(game_content))
	var without := game_state._measure_power(game_state.get_allocated_passive_nodes()).power
	var fire_nodes: Array[String] = ["zuendfunke", "heisse_hand"]
	start_with(VocationFixture.save_with_vocation(game_content, &"pyromant", fire_nodes))

	var with_vocation := game_state._measure_power(game_state.get_allocated_passive_nodes()).power

	assert_almost_eq(with_vocation, without, TOLERANCE)


func test_thick_blood_raises_the_life_by_eight_percent() -> void:
	start_with(VocationFixture.save_with_vocation(game_content, &"blutmagier", ["dickes_blut"]))

	var fight := game_state.get_final_stats().max_hp.total
	var measured := game_state.get_measured_final_stats().max_hp.total

	assert_almost_eq(fight, measured * 1.08, 0.01)


func test_the_element_damage_goes_to_the_abilities() -> void:
	start_with(VocationFixture.save_with_vocation(game_content, &"sturmrufer", STORM_B))

	var found := false
	for effect in game_state.get_passive_effects():
		var damage := effect as DamageBonusEffect
		if damage != null and damage.affected_tags == AbilityTag.Tag.LIGHTNING:
			found = damage.percent == 8.0
	assert_true(found, "+8 % Blitzschaden")


func test_core_rules_come_with_the_character_rules() -> void:
	var nodes: Array[String] = STORM_B.duplicate()
	nodes.append("donnerschlag")
	start_with(VocationFixture.save_with_vocation(game_content, &"sturmrufer", nodes))

	assert_not_null(game_state.get_character_rules().get_thunder_strike())


func test_allocating_a_node_reports_changed_stats() -> void:
	start_with(VocationFixture.save_with_vocation(game_content, &"sturmrufer", ["aufgeladen"]))

	var outcome := game_state.allocate_vocation_node(&"wolkenlaeufer")

	assert_true(outcome.is_ok, outcome.message)
	assert_signal_emitted(game_state, "stats_changed")


func test_refunding_a_node_reports_changed_stats() -> void:
	start_with(VocationFixture.save_with_vocation(game_content, &"sturmrufer", ["aufgeladen"]))

	var outcome := game_state.refund_vocation_node(&"aufgeladen")

	assert_true(outcome.is_ok, outcome.message)
	assert_signal_emitted(game_state, "stats_changed")


func test_changing_the_vocation_reports_changed_stats() -> void:
	var save_data := VocationFixture.save_with_vocation(game_content, &"sturmrufer", ["aufgeladen"])
	start_with(SaveFixture.with_materials(save_data, {"black_ember": 3}, game_content))

	var outcome := game_state.change_vocation(&"pyromant")

	assert_true(outcome.is_ok, outcome.message)
	assert_signal_emitted(game_state, "stats_changed")
