extends GameStateTestCase

# Neu (PRD Berufungen und Passivbaum 5.4/5.5/5.7, Etappe 7): Meisterschaften und Sektor-Schwellen
# über `GameState`. Wählen braucht einen großen Knoten des Themas, speichert und meldet
# `stats_changed`; Schwellen und Meisterschaften zählen im Kampf (`get_final_stats`,
# `get_character_rules`), nicht in der gemessenen Stärke.

const TOLERANCE: float = 0.0001


func _save_with_nodes(node_ids: Array[String]) -> SaveData:
	var save_data := SaveData.create_new(game_content)
	var tree := PassiveTree.build(game_content.passive_tree)
	var allocated := SpecializationFixture.path_to(tree, node_ids)
	return save_data.with_meta_progression(
		save_data.meta_progression.with_kill_count(1000000).with_passive_nodes(allocated)
	)


func test_choosing_a_specialization_saves_and_changes_the_stats() -> void:
	start_with(_save_with_nodes(["glut:notable"] as Array[String]))
	watch_signals(game_state)

	var outcome := game_state.choose_passive_specialization(&"angriff", &"unversehrt")

	assert_true(outcome.is_ok, outcome.message)
	assert_eq(game_state.get_passive_specialization_choices(), {"angriff": "unversehrt"})
	assert_has(game_state.get_open_specialization_theme_ids(), &"angriff")
	assert_saved_once()
	assert_signal_emitted(game_state, "stats_changed")
	var hit := game_state.get_character_rules().get_specialization().hit
	assert_eq(hit.full_life_damage_percent, 15.0)


func test_choosing_without_a_notable_is_rejected_without_effect() -> void:
	start_with(_save_with_nodes(["glut:notable"] as Array[String]))
	var before := game_state.save_data
	watch_signals(game_state)

	var outcome := game_state.choose_passive_specialization(&"leben", &"schutzschicht")

	assert_rejected_without_effect(outcome, ErrorCodes.PASSIVE_SPECIALIZATION_LOCKED, before)


func test_a_resting_choice_has_no_effect() -> void:
	var save_data := SaveData.create_new(game_content)
	start_with(
		save_data.with_meta_progression(
			save_data.meta_progression.with_passive_specializations({"angriff": "unversehrt"})
		)
	)

	assert_eq(
		game_state.get_character_rules().get_specialization().hit.full_life_damage_percent, 0.0
	)


func test_thresholds_count_in_the_fight_but_not_in_the_measured_power() -> void:
	var tree := PassiveTree.build(game_content.passive_tree)
	var far: Array[String] = []
	for cluster: String in ["glut", "wucht", "inferno", "opfer", "krit"]:
		far.append("%s:notable" % cluster)
	start_with(_save_with_nodes(far))
	var nodes := PassiveAllocation.find_nodes(tree, game_state.get_allocated_passive_nodes())
	var half_points := PassiveZoneThresholds.count_half_points(nodes)
	assert_gte(half_points[PassiveZone.Zone.DESTRUCTION], 20, "mindestens 10 Punkte in Zerstörung")

	var fight := game_state.get_final_stats()
	var measured := game_state.get_measured_final_stats()

	assert_gt(fight.attack_damage.total, measured.attack_damage.total)


func test_specializations_do_not_change_the_measured_power() -> void:
	start_with(_save_with_nodes(["leben:notable"] as Array[String]))
	var power_before := game_state._measure_power(game_state.get_allocated_passive_nodes()).power
	var hp_before := game_state.get_measured_final_stats().max_hp.total

	game_state.choose_passive_specialization(&"leben", &"schutzschicht")

	var power_after := game_state._measure_power(game_state.get_allocated_passive_nodes()).power
	assert_almost_eq(power_after, power_before, TOLERANCE)
	assert_almost_eq(game_state.get_measured_final_stats().max_hp.total, hp_before, TOLERANCE)


func test_the_aura_option_reaches_only_auras() -> void:
	start_with(_save_with_nodes(["flaechenglut:notable"] as Array[String]))
	game_state.choose_passive_specialization(&"flaechen", &"taktgeber")

	var cloak := game_state.get_passive_effects_for(DungeonAbility.Id.FLAME_CLOAK)
	var has_aura_effect := cloak.any(
		func(effect: AbilityUpgradeEffect) -> bool: return effect is AuraTickSpeedEffect
	)
	assert_true(has_aura_effect)
	var start_spell := game_state.get_mastery_effects(AbilityHit.SOURCE_FIREBALL)
	assert_false(
		start_spell.any(
			func(effect: AbilityUpgradeEffect) -> bool: return effect is AuraTickSpeedEffect
		)
	)
