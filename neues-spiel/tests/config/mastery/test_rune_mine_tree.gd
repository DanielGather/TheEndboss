extends GutTest

# Neu (PRD Talentbäume der Zauber 7.4, Etappe 12): der Baum der Runenmine in der Config mit den
# Startwerten des PRD (Wege Sprengkraft, Minenfeld, Köder). Die Wirkung prüfen
# test_rune_mine_talents.gd und test_rune_mine_forms.gd.

const POOL_PATH: String = "res://src/config/mastery/mastery_pool_config.tres"
const UI_CONFIG_PATH: String = "res://src/config/dungeon/dungeon_ui_config.tres"

var _tree: AbilityMasteryTreeDef


func before_all() -> void:
	var pool := load(POOL_PATH) as MasteryPoolConfig
	_tree = pool.get_tree(AbilityHit.SOURCE_RUNE_MINE)


func _option(rank_index: int, option_index: int) -> MasteryNodeDef:
	return _tree.ranks[rank_index].options[option_index]


func _ids_of(ranks: Array[MasteryRankDef]) -> Array[Array]:
	var ids: Array[Array] = []
	for rank in ranks:
		var rank_ids: Array[StringName] = []
		for option in rank.options:
			rank_ids.append(option.id)
		ids.append(rank_ids)
	return ids


func test_the_pool_has_a_valid_tree_for_the_rune_mine() -> void:
	var pool := load(POOL_PATH) as MasteryPoolConfig

	assert_not_null(_tree)
	assert_eq(_tree.validate(), [] as Array[String])
	assert_eq(pool.validate(), [] as Array[String])
	assert_eq(_tree.display_name, "Runenmine")
	assert_eq(_tree.glyph_layout.validate(), [] as Array[String])
	assert_eq(pool.trees.find(_tree), 6, "nach den Glutgeistern")


## Akzeptanzkriterium 6: Nach Block B hat jeder der sieben Zauber einen Baum.
func test_every_one_of_the_seven_spells_has_a_tree() -> void:
	var pool := load(POOL_PATH) as MasteryPoolConfig
	var spells: Array[StringName] = [
		AbilityHit.SOURCE_FIREBALL,
		AbilityHit.SOURCE_CHAIN_LIGHTNING,
		AbilityHit.SOURCE_PULSE,
		AbilityHit.SOURCE_FROST_LANCE,
		AbilityHit.SOURCE_EMBER_BEAM,
		AbilityHit.SOURCE_EMBER_SPIRITS,
		AbilityHit.SOURCE_RUNE_MINE,
	]

	assert_eq(pool.trees.size(), spells.size())
	for spell in spells:
		assert_not_null(pool.get_tree(spell), spell)


func test_the_ranks_unlock_at_the_thresholds_of_the_prd() -> void:
	var kills: Array[int] = []
	for rank in _tree.ranks:
		kills.append(rank.required_kills)

	assert_eq(kills, [200, 1000, 2000, 3500, 5500, 8000, 11500, 15000] as Array[int])
	assert_eq(
		_ids_of(_tree.ranks),
		[
			[&"mine_schwarzpulver", &"mine_stolperdraht"],
			[&"mine_hohlladung", &"mine_minenwurf", &"mine_lockrune"],
			[&"mine_nachbeben", &"mine_nachschub", &"mine_fesselrune"],
			[&"mine_springmine", &"mine_glyphenkreis", &"mine_zeitbombe"],
			[&"mine_doppelsprung", &"mine_runenzirkel", &"mine_pechfalle"],
			[&"mine_fernzuender", &"mine_minenlaeufer", &"mine_dichtes_feld"],
			[&"mine_meisterkarte"],
			[&"mine_letzte_reserve", &"mine_eingegraben"],
		]
	)


## Rang 3 und 5 verlangen ihren Weg davor, die Ränge 4, 6, 7 und 8 den ganzen Rang davor.
func test_each_rank_needs_the_rank_before() -> void:
	var third: Array[StringName] = [&"mine_nachbeben", &"mine_nachschub", &"mine_fesselrune"]
	var deep: Array[StringName] = [&"mine_doppelsprung", &"mine_runenzirkel", &"mine_pechfalle"]
	var sixth: Array[StringName] = [&"mine_fernzuender", &"mine_minenlaeufer", &"mine_dichtes_feld"]
	assert_eq(_option(2, 0).required_node_ids, [&"mine_hohlladung"] as Array[StringName])
	assert_eq(_option(2, 1).required_node_ids, [&"mine_minenwurf"] as Array[StringName])
	assert_eq(_option(2, 2).required_node_ids, [&"mine_lockrune"] as Array[StringName])
	for option in _tree.ranks[3].options:
		assert_eq(option.required_node_ids, third, option.id)
	assert_eq(_option(4, 0).required_node_ids, [&"mine_springmine"] as Array[StringName])
	assert_eq(_option(4, 1).required_node_ids, [&"mine_glyphenkreis"] as Array[StringName])
	assert_eq(_option(4, 2).required_node_ids, [&"mine_zeitbombe"] as Array[StringName])
	for option in _tree.ranks[5].options:
		assert_eq(option.required_node_ids, deep, option.id)
	assert_eq(_option(6, 0).required_node_ids, sixth)
	for option in _tree.ranks[7].options:
		assert_eq(option.required_node_ids, [&"mine_meisterkarte"] as Array[StringName])
	assert_true(_option(6, 0).effects.is_empty(), "die Meisterkarte selbst wirkt nicht")


## Formen der Knoten wie in der Tabelle des PRD (rund / eckig).
func test_the_talents_have_the_shapes_of_the_prd() -> void:
	var round := MasteryNodeDef.Shape.ROUND
	var square := MasteryNodeDef.Shape.SQUARE
	var expected: Array[Array] = [
		[round, round],
		[square, square, square],
		[square, square, square],
		[square, square, square],
		[round, round, round],
		[square, round, round],
		[square],
		[square, square],
	]
	for rank_index in expected.size():
		for option_index in _tree.ranks[rank_index].options.size():
			var option := _option(rank_index, option_index)
			assert_eq(option.shape, expected[rank_index][option_index], option.id)


func test_the_first_talents_carry_the_start_values_of_the_prd() -> void:
	assert_eq((_option(0, 0).effects[0] as DamageBonusEffect).percent, 10.0)
	assert_eq((_option(0, 1).effects[0] as MineTriggerRadiusEffect).percent, 50.0)
	assert_eq((_option(1, 0).effects[0] as ShapedChargeEffect).damage_percent, 200.0)
	assert_eq((_option(1, 1).effects[0] as MineThrowEffect).range_px, 120.0)
	var lure := _option(1, 2).effects[0] as LureRuneEffect
	assert_eq([lure.radius_px, lure.memory_ms], [140.0, 300.0])
	var quake := _option(2, 0).effects[0] as AftershockEffect
	assert_eq([quake.delay_ms, quake.radius_factor, quake.damage_percent], [500.0, 1.5, 40.0])
	assert_eq((_option(2, 1).effects[0] as ResupplyEffect).lockout_ms, 1000.0)
	var binding := _option(2, 2).effects[0] as BindingRuneEffect
	assert_eq([binding.hold_ms, binding.elite_hold_ms], [1000.0, 500.0])


func test_the_later_talents_carry_the_start_values_of_the_prd() -> void:
	var leaping := _option(3, 0).effects[0] as LeapingMineEffect
	assert_eq([leaping.radius_px, leaping.speed_px], [160.0, 300.0])
	var ring := _option(3, 1).effects[0] as GlyphRingEffect
	assert_eq([ring.every_nth, ring.count, ring.max_mines], [5, 4, 8])
	assert_eq([ring.distance_px, ring.damage_percent, ring.radius_px], [70.0, 40.0, 60.0])
	var bomb := _option(3, 2).effects[0] as TimeBombEffect
	assert_eq([bomb.fuse_ms, bomb.damage_percent], [3000.0, 250.0])
	var double_leap := _option(4, 0).effects[0] as DoubleLeapEffect
	assert_eq([double_leap.radius_px, double_leap.damage_percent], [160.0, 60.0])
	assert_eq((_option(4, 1).effects[0] as RuneCircleEffect).every_nth, 3)
	assert_eq((_option(4, 2).effects[0] as TarTrapEffect).slow_percent, 30.0)
	var remote := _option(5, 0).effects[0] as RemoteDetonatorEffect
	assert_eq([remote.idle_ms, remote.radius_factor], [3000.0, 2.0])
	var runner := _option(5, 1).effects[0] as MineRunnerEffect
	assert_eq([runner.speed_percent, runner.duration_ms], [25.0, 1500.0])
	assert_eq((_option(5, 2).effects[0] as DenseFieldEffect).extra_mines, 2)
	var reserve := _option(7, 0).effects[0] as LastReserveEffect
	assert_eq([reserve.life_percent, reserve.damage_percent], [35.0, 25.0])
	var dug_in := _option(7, 1).effects[0] as DugInEffect
	assert_eq([dug_in.standing_ms, dug_in.speed_percent], [500.0, 30.0])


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
			assert_false(option.description.is_empty(), option.id)
			for effect in option.effects:
				assert_false(effect.describe_strength(texts).is_empty(), option.id)
	assert_eq(
		_option(2, 0).effects[0].describe_strength(texts), "Nach 0,5 s bebt ×1,5 Umkreis mit 40 %"
	)
	assert_eq(
		_option(3, 1).effects[0].describe_strength(texts), "Jedes 5. Legen: 4 kleine Minen mit 40 %"
	)


## Die Glyphe trägt die Farben der Runenmine (Bernsteinrot gewählt, Patina wählbar; Regel 14), hat
## einen Platz je Option und keine leeren Plätze.
func test_the_glyph_has_the_colors_of_the_rune_mine_and_a_place_for_every_option() -> void:
	var layout := _tree.glyph_layout
	assert_eq(layout.chosen_color, Color(0.85, 0.3, 0.15))
	assert_eq(layout.available_color, Color(0.45, 0.8, 0.65))
	assert_eq(layout.positions.size(), _tree.ranks.size())
	for rank_index in _tree.ranks.size():
		assert_eq(layout.positions[rank_index].size(), _tree.ranks[rank_index].options.size())
	assert_true(layout.placeholder_positions.is_empty())


## Kein Runenminen-Talent braucht ein Element (Wechsel-Runen nehmen ihm nichts).
func test_no_talent_needs_an_element() -> void:
	for rank in _tree.ranks:
		for option in rank.options:
			assert_eq(option.get_required_element(), Element.Kind.NONE, option.id)
