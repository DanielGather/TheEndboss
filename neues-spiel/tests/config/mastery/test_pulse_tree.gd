extends GutTest

# Neu (PRD Talentbäume der Zauber 6, Etappe 5 und 6): der Baum des Pulsschlags in der Config, acht
# Ränge mit den Startwerten des PRD (Wege Druck, Kern, Trotz; Kernhitze, Implosion und Schwerpunkt
# nach Etappe 0 geändert). Die Wirkung prüfen test_pulse_talents.gd, test_pulse_forms.gd und
# test_pulse_late_talents.gd.

const POOL_PATH: String = "res://src/config/mastery/mastery_pool_config.tres"
const UI_CONFIG_PATH: String = "res://src/config/dungeon/dungeon_ui_config.tres"

var _tree: AbilityMasteryTreeDef


func before_all() -> void:
	var pool := load(POOL_PATH) as MasteryPoolConfig
	_tree = pool.get_tree(AbilityHit.SOURCE_PULSE)


func _option(rank_index: int, option_index: int) -> MasteryNodeDef:
	return _tree.ranks[rank_index].options[option_index]


func test_the_pool_has_a_valid_tree_for_the_pulse() -> void:
	var pool := load(POOL_PATH) as MasteryPoolConfig

	assert_not_null(_tree)
	assert_eq(_tree.validate(), [] as Array[String])
	assert_eq(pool.validate(), [] as Array[String])
	assert_eq(_tree.display_name, "Pulsschlag")
	assert_eq(_tree.glyph_layout.validate(), [] as Array[String])


func test_the_ranks_unlock_at_the_thresholds_of_the_fireball() -> void:
	var kills: Array[int] = []
	var ids: Array[Array] = []
	for rank in _tree.ranks:
		kills.append(rank.required_kills)
		var rank_ids: Array[StringName] = []
		for option in rank.options:
			rank_ids.append(option.id)
		ids.append(rank_ids)

	assert_eq(kills, [200, 1000, 2000, 3500, 5500, 8000, 11500, 15000] as Array[int])
	assert_eq(
		ids,
		[
			[&"pulse_glutdruck", &"pulse_weiter_atem"],
			[&"pulse_schubwelle", &"pulse_kernhitze", &"pulse_taktgefuehl"],
			[&"pulse_brandung", &"pulse_randglut", &"pulse_dornenschlag"],
			[&"pulse_feuerwalze", &"pulse_implosion", &"pulse_zwillingspuls"],
			[&"pulse_rollende_glut", &"pulse_schwerpunkt", &"pulse_dreiklang"],
			[&"pulse_nachdruck", &"pulse_glutstau", &"pulse_zaehes_feuer"],
			[&"pulse_meisterkarte"],
			[&"pulse_standhaft", &"pulse_letzter_schlag"],
		]
	)


func test_each_way_of_rank_three_needs_its_talent_of_rank_two() -> void:
	assert_eq(_option(2, 0).required_node_ids, [&"pulse_schubwelle"] as Array[StringName])
	assert_eq(_option(2, 1).required_node_ids, [&"pulse_kernhitze"] as Array[StringName])
	assert_eq(_option(2, 2).required_node_ids, [&"pulse_taktgefuehl"] as Array[StringName])
	var square := MasteryNodeDef.Shape.SQUARE
	var round := MasteryNodeDef.Shape.ROUND
	var shapes: Array[MasteryNodeDef.Shape] = []
	for rank in _tree.ranks:
		for option in rank.options:
			shapes.append(option.shape)
	var expected_shapes: Array[MasteryNodeDef.Shape] = [round, round, square, round, square]
	expected_shapes.append_array([square, round, square, square, square, square, round, round])
	expected_shapes.append_array([round, square, square, round, square, square, square])
	assert_eq(shapes, expected_shapes)


## Die Formen verlangen eine Wahl in Rang 3, jede Vertiefung ihre Form, Rang 6 eine Wahl in Rang 5,
## die Meisterkarte eine in Rang 6 und Rang 8 die Meisterkarte (die Pfeile wie beim Kettenblitz).
func test_the_late_ranks_follow_the_arrows() -> void:
	var rank_three: Array[StringName] = [
		&"pulse_brandung", &"pulse_randglut", &"pulse_dornenschlag"
	]
	var rank_five: Array[StringName] = [
		&"pulse_rollende_glut", &"pulse_schwerpunkt", &"pulse_dreiklang"
	]
	var rank_six: Array[StringName] = [&"pulse_nachdruck", &"pulse_glutstau", &"pulse_zaehes_feuer"]
	for option in _tree.ranks[3].options:
		assert_eq(option.required_node_ids, rank_three, option.id)
	assert_eq(_option(4, 0).required_node_ids, [&"pulse_feuerwalze"] as Array[StringName])
	assert_eq(_option(4, 1).required_node_ids, [&"pulse_implosion"] as Array[StringName])
	assert_eq(_option(4, 2).required_node_ids, [&"pulse_zwillingspuls"] as Array[StringName])
	for option in _tree.ranks[5].options:
		assert_eq(option.required_node_ids, rank_five, option.id)
	assert_eq(_option(6, 0).required_node_ids, rank_six)
	for option in _tree.ranks[7].options:
		assert_eq(option.required_node_ids, [&"pulse_meisterkarte"] as Array[StringName])
	assert_true(_option(6, 0).effects.is_empty(), "die Meisterkarte wirkt über die Karte im Lauf")


func test_the_talents_carry_the_start_values_of_the_prd() -> void:
	assert_eq((_option(0, 0).effects[0] as DamageBonusEffect).percent, 10.0)
	assert_eq((_option(0, 1).effects[0] as AreaBonusEffect).percent, 12.0)
	assert_eq((_option(1, 0).effects[0] as PulsePushEffect).push_px, 40.0)
	assert_eq((_option(1, 1).effects[0] as CoreHeatEffect).status_percent, 50.0)
	var beat := _option(1, 2).effects[0] as PulseBeatEffect
	assert_eq([float(beat.every), beat.radius_percent], [3.0, 50.0])
	var surf := _option(2, 0).effects[0] as SurfImpactEffect
	assert_eq([surf.damage_percent, surf.cooldown_ms], [30.0, 1000.0])
	assert_eq((_option(2, 1).effects[0] as EdgeGlowEffect).edge_damage_percent, 75.0)
	var thorns := _option(2, 2).effects[0] as ThornPulseEffect
	assert_eq([thorns.damage_percent, thorns.cooldown_ms], [50.0, 1000.0])


func test_the_late_talents_carry_the_start_values_of_the_prd() -> void:
	assert_eq((_option(3, 0).effects[0] as FireRollerEffect).reach_percent, 60.0)
	var implosion := _option(3, 1).effects[0] as ImplosionEffect
	assert_eq(
		[implosion.pull_px, implosion.center_radius_percent, implosion.center_damage_percent],
		[50.0, 40.0, 50.0]
	)
	var twin := _option(3, 2).effects[0] as TwinPulseEffect
	assert_eq([float(twin.pulse_count), twin.delay_ms, twin.damage_percent], [2.0, 250.0, 60.0])
	var ember := _option(4, 0).effects[0] as RollingEmberEffect
	assert_eq(
		[ember.puddle.duration_ms, ember.puddle.damage_percent * 1000.0 / ember.puddle.tick_ms],
		[2000.0, 20.0]
	)
	assert_eq((_option(4, 1).effects[0] as CenterCritEffect).crit_points, 25.0)
	assert_eq((_option(4, 2).effects[0] as TriadEffect).every, 4)
	var pressure := _option(5, 0).effects[0] as PulseSlowEffect
	assert_eq([pressure.slow_percent, pressure.duration_ms], [20.0, 1500.0])
	var buildup := _option(5, 1).effects[0] as EmberBuildupEffect
	assert_eq([buildup.percent_per_miss, buildup.max_percent], [15.0, 45.0])
	var tough := _option(5, 2).effects[0] as ToughFireEffect
	assert_eq([tough.heal_percent_per_enemy, tough.max_heal_percent], [0.2, 2.0])
	var steadfast := _option(7, 0).effects[0] as SteadfastEffect
	assert_eq([steadfast.percent_per_enemy, steadfast.max_percent], [2.0, 20.0])
	var last_strike := _option(7, 1).effects[0] as LastStrikeEffect
	assert_eq([last_strike.hp_percent, last_strike.speed_percent], [35.0, 25.0])


## Neue Inhalte zählen vorerst nicht zur Spielerstärke (Budget, Daniel 03.12.2026).
func test_no_talent_counts_for_the_player_power() -> void:
	for rank in _tree.ranks:
		for option in rank.options:
			assert_eq(option.power_dps_factor, 1.0, option.id)
			assert_eq(option.power_ehp_factor, 1.0, option.id)


func test_every_talent_describes_its_strength() -> void:
	var texts := (load(UI_CONFIG_PATH) as DungeonUiConfig).strength_texts
	assert_eq(texts.validate(), [] as Array[String])

	for rank in _tree.ranks:
		for option in rank.options:
			for effect in option.effects:
				assert_false(effect.describe_strength(texts).is_empty(), option.id)
	assert_eq(_option(1, 2).effects[0].describe_strength(texts), "Jeder 3. Puls: +50 % Radius")
	assert_eq(
		_option(2, 2).effects[0].describe_strength(texts),
		"Getroffen: Puls mit 50 %, höchstens alle 1 s"
	)
