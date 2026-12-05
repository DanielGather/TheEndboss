extends GutTest

# Neu (PRD Talentbäume der Zauber 7.2, Etappe 10): der Baum des Glutstrahls in der Config mit den
# Startwerten des PRD (Wege Hitze, Schwenk, Standfest). Die Wirkung prüfen
# test_ember_beam_talents.gd (Ränge 1 bis 3) und test_ember_beam_forms.gd (Ränge 4 bis 8).

const POOL_PATH: String = "res://src/config/mastery/mastery_pool_config.tres"
const UI_CONFIG_PATH: String = "res://src/config/dungeon/dungeon_ui_config.tres"

var _tree: AbilityMasteryTreeDef


func before_all() -> void:
	var pool := load(POOL_PATH) as MasteryPoolConfig
	_tree = pool.get_tree(AbilityHit.SOURCE_EMBER_BEAM)


func _option(rank_index: int, option_index: int) -> MasteryNodeDef:
	return _tree.ranks[rank_index].options[option_index]


func test_the_pool_has_a_valid_tree_for_the_ember_beam() -> void:
	var pool := load(POOL_PATH) as MasteryPoolConfig

	assert_not_null(_tree)
	assert_eq(_tree.validate(), [] as Array[String])
	assert_eq(pool.validate(), [] as Array[String])
	assert_eq(_tree.display_name, "Glutstrahl")
	assert_eq(_tree.glyph_layout.validate(), [] as Array[String])
	assert_eq(pool.trees.find(_tree), 4, "nach der Frostlanze")


func test_the_first_ranks_unlock_at_the_thresholds_of_the_fireball() -> void:
	var kills: Array[int] = []
	var ids: Array[Array] = []
	for rank: MasteryRankDef in _tree.ranks.slice(0, 3):
		kills.append(rank.required_kills)
		var rank_ids: Array[StringName] = []
		for option in rank.options:
			rank_ids.append(option.id)
		ids.append(rank_ids)

	assert_eq(kills, [200, 1000, 2000] as Array[int])
	assert_eq(
		ids,
		[
			[&"beam_glutfaden", &"beam_fernglut"],
			[&"beam_ueberhitzen", &"beam_uebersprung", &"beam_verankert"],
			[&"beam_glutausbruch", &"beam_streifglut", &"beam_festbrennen"],
		]
	)


## Rang 3 verlangt seinen Weg aus Rang 2; Formen wie in der Tabelle des PRD (rund / eckig).
func test_each_way_of_rank_three_needs_its_talent_of_rank_two() -> void:
	assert_eq(_option(2, 0).required_node_ids, [&"beam_ueberhitzen"] as Array[StringName])
	assert_eq(_option(2, 1).required_node_ids, [&"beam_uebersprung"] as Array[StringName])
	assert_eq(_option(2, 2).required_node_ids, [&"beam_verankert"] as Array[StringName])
	var square := MasteryNodeDef.Shape.SQUARE
	var round := MasteryNodeDef.Shape.ROUND
	var expected: Array[Array] = [[round, round], [square, round, square], [square, square, square]]
	for rank_index in expected.size():
		for option_index in _tree.ranks[rank_index].options.size():
			var option := _option(rank_index, option_index)
			assert_eq(option.shape, expected[rank_index][option_index], option.id)


func test_the_first_talents_carry_the_start_values_of_the_prd() -> void:
	assert_eq((_option(0, 0).effects[0] as DamageBonusEffect).percent, 10.0)
	assert_eq((_option(0, 1).effects[0] as BeamRangeEffect).range_percent, 15.0)
	var overheat := _option(1, 0).effects[0] as OverheatEffect
	assert_eq([overheat.extra_percent, overheat.step_ms], [50.0, 1000.0])
	assert_eq((_option(1, 1).effects[0] as HeatCarryEffect).keep_percent, 50.0)
	var anchored := _option(1, 2).effects[0] as AnchoredBeamEffect
	assert_eq([anchored.standing_ms, anchored.tick_speed_percent], [500.0, 20.0])
	var outburst := _option(2, 0).effects[0] as HeatOutburstEffect
	assert_eq([outburst.radius_px, outburst.tick_count], [90.0, 5])
	var grazing := _option(2, 1).effects[0] as GrazingEmberEffect
	assert_eq([grazing.width_px, grazing.damage_percent], [24.0, 30.0])
	assert_eq(grazing.max_targets, 6)
	var burn_in := _option(2, 2).effects[0] as BurnInEffect
	assert_eq([burn_in.standing_ms, burn_in.slow_percent], [500.0, 40.0])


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
	assert_eq(
		_option(1, 2).effects[0].describe_strength(texts), "Nach 0,5 s Stand: Takt 20 % schneller"
	)


## Die Glyphe trägt die Farben des Glutstrahls (Weißglut gewählt, Orangerot wählbar; Regel 14).
func test_the_glyph_has_the_colors_of_the_ember_beam() -> void:
	assert_eq(_tree.glyph_layout.chosen_color, Color(1.0, 0.93, 0.75))
	assert_eq(_tree.glyph_layout.available_color, Color(1.0, 0.45, 0.2))


## Kein Glutstrahl-Talent braucht ein Element (Wechsel-Runen nehmen ihm nichts).
func test_no_talent_needs_an_element() -> void:
	for rank in _tree.ranks:
		for option in rank.options:
			assert_eq(option.get_required_element(), Element.Kind.NONE, option.id)


func test_the_later_ranks_unlock_at_the_thresholds_of_the_prd() -> void:
	var kills: Array[int] = []
	var ids: Array[Array] = []
	for rank: MasteryRankDef in _tree.ranks.slice(3):
		kills.append(rank.required_kills)
		var rank_ids: Array[StringName] = []
		for option in rank.options:
			rank_ids.append(option.id)
		ids.append(rank_ids)

	assert_eq(kills, [3500, 5500, 8000, 11500, 15000] as Array[int])
	assert_eq(
		ids,
		[
			[&"beam_prisma", &"beam_schweissbrenner", &"beam_leuchtfeuer"],
			[&"beam_brechung", &"beam_vorgewaermt", &"beam_gegenlicht"],
			[&"beam_hitzeschild", &"beam_kuehler_kopf", &"beam_funkenhitze"],
			[&"beam_meisterkarte"],
			[&"beam_funkenschritt", &"beam_waermequelle"],
		]
	)


func test_the_later_ranks_need_the_rank_before() -> void:
	var third: Array[StringName] = [&"beam_glutausbruch", &"beam_streifglut", &"beam_festbrennen"]
	var deep: Array[StringName] = [&"beam_brechung", &"beam_vorgewaermt", &"beam_gegenlicht"]
	var sixth: Array[StringName] = [&"beam_hitzeschild", &"beam_kuehler_kopf", &"beam_funkenhitze"]
	for option in _tree.ranks[3].options:
		assert_eq(option.required_node_ids, third, option.id)
	assert_eq(_option(4, 0).required_node_ids, [&"beam_prisma"] as Array[StringName])
	assert_eq(_option(4, 1).required_node_ids, [&"beam_schweissbrenner"] as Array[StringName])
	assert_eq(_option(4, 2).required_node_ids, [&"beam_leuchtfeuer"] as Array[StringName])
	for option in _tree.ranks[5].options:
		assert_eq(option.required_node_ids, deep, option.id)
	assert_eq(_option(6, 0).required_node_ids, sixth)
	for option in _tree.ranks[7].options:
		assert_eq(option.required_node_ids, [&"beam_meisterkarte"] as Array[StringName])
	assert_true(_option(6, 0).effects.is_empty(), "die Meisterkarte selbst wirkt nicht")


## Formen der Knoten wie in der Tabelle des PRD (rund / eckig).
func test_the_later_talents_have_the_shapes_of_the_prd() -> void:
	var round := MasteryNodeDef.Shape.ROUND
	var square := MasteryNodeDef.Shape.SQUARE
	var expected: Array[Array] = [
		[square, square, square],
		[round, round, round],
		[round, round, square],
		[square],
		[square, square],
	]
	for rank_offset in expected.size():
		var rank := _tree.ranks[rank_offset + 3]
		for option_index in rank.options.size():
			var option := rank.options[option_index]
			assert_eq(option.shape, expected[rank_offset][option_index], option.id)


func test_the_later_talents_carry_the_start_values_of_the_prd() -> void:
	var prism := _option(3, 0).effects[0] as PrismEffect
	assert_eq([prism.beam_count, prism.max_beams], [2, 4])
	assert_eq(prism.damage_percent, 35.0)
	var torch := _option(3, 1).effects[0] as WeldingTorchEffect
	assert_eq([torch.range_percent, torch.cone_deg, torch.heat_factor], [50.0, 30.0, 2.0])
	assert_eq(torch.max_targets, 8)
	var beacon := _option(3, 2).effects[0] as BeaconEffect
	assert_eq([beacon.round_ms, beacon.tick_count], [2000.0, 5])
	var refraction := _option(4, 0).effects[0] as RefractionEffect
	assert_eq([refraction.beam_count, refraction.max_beams], [3, 5])
	assert_eq((_option(4, 1).effects[0] as PreheatEffect).keep_percent, 100.0)
	assert_eq((_option(4, 2).effects[0] as CounterLightEffect).beam_count, 2)
	assert_eq((_option(5, 0).effects[0] as HeatShieldEffect).percent, 15.0)
	assert_eq((_option(5, 1).effects[0] as CoolHeadEffect).slow_percent, 10.0)
	assert_eq((_option(5, 2).effects[0] as SparkHeatEffect).max_per_s, 2)
	assert_true(_option(7, 0).effects[0] is SparkStepEffect)
	var source := _option(7, 1).effects[0] as HeatSourceEffect
	assert_eq([source.heal_percent, source.full_heat_heal_percent], [0.5, 1.0])


## Der Baum ist vollständig: Die Glyphe hat einen Platz je Option und keine leeren Plätze mehr.
func test_the_glyph_has_a_place_for_every_option_and_no_empty_ones() -> void:
	var layout := _tree.glyph_layout
	assert_eq(layout.positions.size(), _tree.ranks.size())
	for rank_index in _tree.ranks.size():
		assert_eq(layout.positions[rank_index].size(), _tree.ranks[rank_index].options.size())
	assert_true(layout.placeholder_positions.is_empty())
