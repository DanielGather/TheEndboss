extends GameStateTestCase

# Neu (Wunsch von Daniel vom 15.11.2026): Charakter-Level aus den Gesamt-Kills, Punkte je Level-up
# und der Passivbaum im Spielzustand. Echter Inhalt: 1 EP je Kill, Level 2 ab 20 EP, Level 3 ab 50;
# zum Cluster "glut" führen vom Start Wegknoten der Zerstörung (+0,01 Angriffsschaden); der
# Schlüsselknoten "Blinkfeuer" am Außenrand gibt 2 kritische Schüsse nach dem Blink, dafür 10 %
# weniger Leben (seit PRD Stäbe/Runen/Passivbaum 7 hinter dem Cluster "henker").

const PATH_0: String = "way:start:glut:0"
const PATH_1: String = "way:start:glut:1"


## Alle Knoten auf dem kürzesten Weg vom Start zu diesem Knoten, er selbst zuletzt.
func _path_to(node_id: String) -> PackedStringArray:
	return PassiveTree.build(game_content.passive_tree).path_to(PackedStringArray(), node_id)


func _with_kills(kills: int, nodes: PackedStringArray = PackedStringArray()) -> SaveData:
	return SaveData.create_new(game_content).with_meta_progression(
		MetaProgressionState.create(kills).with_passive_nodes(nodes)
	)


func test_the_character_level_comes_from_the_kills() -> void:
	start_with(_with_kills(55))

	var level := game_state.get_character_level()

	assert_eq(level.level, 3)
	assert_eq(level.xp_into_level, 5)
	assert_eq(game_state.get_available_passive_points(), 2)


func test_without_a_game_the_character_is_level_1_without_points() -> void:
	assert_eq(game_state.get_character_level().level, 1)
	assert_eq(game_state.get_available_passive_points(), 0)
	assert_eq(game_state.get_allocated_passive_nodes(), PackedStringArray())


func test_a_free_point_allocates_a_node_next_to_the_tree_and_saves() -> void:
	start_with(_with_kills(20))
	watch_signals(game_state)

	var outcome := game_state.allocate_passive_node(PATH_0)

	assert_true(outcome.is_ok)
	assert_eq(game_state.get_allocated_passive_nodes(), PackedStringArray([PATH_0]))
	assert_eq(game_state.get_available_passive_points(), 0)
	assert_signal_emitted(game_state, "meta_progression_changed")
	assert_signal_emitted(game_state, "stats_changed")
	assert_saved_once()


func test_without_a_free_point_nothing_is_allocated() -> void:
	start_with(_with_kills(0))

	var outcome := game_state.allocate_passive_node(PATH_0)

	assert_eq(outcome.code, ErrorCodes.PASSIVE_NO_POINTS)
	assert_not_saved()


func test_a_refund_gives_the_point_back() -> void:
	start_with(_with_kills(20, PackedStringArray([PATH_0])))

	var outcome := game_state.refund_passive_node(PATH_0)

	assert_true(outcome.is_ok)
	assert_eq(game_state.get_available_passive_points(), 1)
	assert_saved_once()


func test_the_small_nodes_raise_the_final_stats() -> void:
	start_with(_with_kills(0))
	var damage_before := game_state.get_final_stats().attack_damage.total

	start_with(_with_kills(50, PackedStringArray([PATH_0, PATH_1])))

	assert_almost_eq(game_state.get_final_stats().attack_damage.total, damage_before + 0.02, 0.0001)


func test_unknown_or_cut_off_saved_nodes_are_ignored() -> void:
	start_with(_with_kills(500, PackedStringArray(["gone", PATH_1, PATH_0])))

	assert_eq(game_state.get_allocated_passive_nodes(), PackedStringArray([PATH_1, PATH_0]))
	start_with(_with_kills(500, PackedStringArray([PATH_1])))
	assert_eq(game_state.get_allocated_passive_nodes(), PackedStringArray(), "ohne path:0 lose")


func test_a_keystone_gives_the_fireball_its_feature() -> void:
	start_with(_with_kills(100000, _path_to("keystone:blinkfeuer")))

	var effects := game_state.get_mastery_effects(AbilityHit.SOURCE_FIREBALL)

	assert_true(
		effects.any(
			func(effect: AbilityUpgradeEffect) -> bool: return effect is CritShotsAfterBlinkEffect
		)
	)


func test_the_boss_fight_gets_only_the_keystone_features() -> void:
	# Im Boss-Kampf gelten die Schlüsselknoten, nicht die Talente (`get_passive_fireball_effects`).
	start_with(_with_kills(100000, _path_to("keystone:blinkfeuer")))

	var effects := game_state.get_passive_fireball_effects()

	var node_effect_count := 0
	for node in game_state.get_allocated_passive_node_list():
		node_effect_count += node.effects.size()
	assert_eq(effects.size(), node_effect_count, "nur die Effekte der Knoten")
	assert_true(
		effects.any(
			func(effect: AbilityUpgradeEffect) -> bool: return effect is CritShotsAfterBlinkEffect
		)
	)


func test_the_glass_cannon_trades_life_for_crits() -> void:
	# Glaskanone (hinter dem Cluster "inferno"): +10 % Krit-Chance, +40 % Krit-Schaden, 40 % weniger
	# Leben.
	var with_keystone := _path_to("keystone:glaskanone")
	var to_cluster := with_keystone.slice(0, with_keystone.size() - 1)
	start_with(_with_kills(100000, to_cluster))
	var before := game_state.get_final_stats()
	start_with(_with_kills(100000, with_keystone))

	var after := game_state.get_final_stats()

	assert_almost_eq(after.max_hp.total, before.max_hp.total * 0.6, 0.0001)
	assert_almost_eq(after.max_hp.percent_bonus, -0.4, 0.0001)
	assert_almost_eq(after.crit_chance.total, before.crit_chance.total + 0.1, 0.0001)
	assert_almost_eq(after.crit_damage.total, before.crit_damage.total + 0.4, 0.0001)


func test_resetting_the_character_level_clears_kills_and_nodes_and_saves() -> void:
	start_with(_with_kills(55, PackedStringArray([PATH_0, PATH_1])))
	watch_signals(game_state)

	var outcome := game_state.reset_character_level()

	assert_true(outcome.is_ok)
	assert_eq(game_state.get_character_level().level, 1)
	assert_eq(game_state.get_meta_progression().total_kill_count, 0)
	assert_eq(game_state.get_allocated_passive_nodes(), PackedStringArray())
	assert_signal_emitted(game_state, "meta_progression_changed")
	assert_signal_emitted(game_state, "stats_changed")
	assert_saved_once()


func test_resetting_the_character_level_keeps_gold_and_consumables() -> void:
	var save_data := _with_kills(55, PackedStringArray([PATH_0]))
	var stock: Dictionary[String, int] = {"startfunke": 2}
	start_with(
		save_data.with_meta_progression(
			save_data.meta_progression.with_consumables(stock).with_economy(
				EconomyState.create(70, {}, 1)
			)
		)
	)

	assert_true(game_state.reset_character_level().is_ok)

	assert_eq(game_state.get_meta_progression().consumables, stock)
	assert_eq(game_state.get_meta_progression().economy.gold_amount, 70)
	assert_eq(game_state.get_meta_progression().economy.storage_upgrade_level, 1)


func test_without_a_game_the_level_cannot_be_reset() -> void:
	assert_eq(game_state.reset_character_level().code, ErrorCodes.GAME_STATE_NOT_LOADED)


func test_the_level_up_report_compares_the_kills_before_with_now() -> void:
	start_with(_with_kills(55))

	var report := game_state.build_level_up_report(10)

	assert_eq(report.level_before, 1)
	assert_eq(report.level_after, 3)
	assert_true(report.has_level_up())
	assert_eq(report.get_levels_gained(), 2)
	assert_eq(report.available_points, 2)


func test_the_allocated_nodes_are_listed_as_nodes_for_the_player_power() -> void:
	# Härtung (18.11.2026): Die Spielerstärke im Dungeon und in der Boss-Auswahl zählt die
	# Schlüsselknoten; dafür liefert der Spielzustand die vergebenen Knoten selbst.
	var nodes := _path_to("keystone:blinkfeuer")
	start_with(_with_kills(100000, nodes))

	var listed := game_state.get_allocated_passive_node_list()

	assert_eq(listed.size(), nodes.size())
	assert_eq(listed[-1].id, "keystone:blinkfeuer")
	assert_eq(listed[-1].kind, PassiveNode.Kind.KEYSTONE)
