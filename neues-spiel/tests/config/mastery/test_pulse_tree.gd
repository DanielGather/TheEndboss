extends GutTest

# Neu (PRD Talentbäume der Zauber 6, Etappe 5): der Baum des Pulsschlags in der Config, Ränge 1
# bis 3 mit den Startwerten des PRD (Wege Druck, Kern, Trotz; Kernhitze nach Etappe 0 ersetzt). Die
# Wirkung prüft test_pulse_talents.gd.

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

	assert_eq(kills, [200, 1000, 2000] as Array[int])
	assert_eq(
		ids,
		[
			[&"pulse_glutdruck", &"pulse_weiter_atem"],
			[&"pulse_schubwelle", &"pulse_kernhitze", &"pulse_taktgefuehl"],
			[&"pulse_brandung", &"pulse_randglut", &"pulse_dornenschlag"],
		]
	)


func test_each_way_of_rank_three_needs_its_talent_of_rank_two() -> void:
	assert_eq(_option(2, 0).required_node_ids, [&"pulse_schubwelle"] as Array[StringName])
	assert_eq(_option(2, 1).required_node_ids, [&"pulse_kernhitze"] as Array[StringName])
	assert_eq(_option(2, 2).required_node_ids, [&"pulse_taktgefuehl"] as Array[StringName])
	var square := MasteryNodeDef.Shape.SQUARE
	var round := MasteryNodeDef.Shape.ROUND
	var shapes: Array[MasteryNodeDef.Shape] = []
	for rank_index in 3:
		for option in _tree.ranks[rank_index].options:
			shapes.append(option.shape)
	assert_eq(
		shapes,
		[round, round, square, round, square, square, round, square] as Array[MasteryNodeDef.Shape]
	)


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
