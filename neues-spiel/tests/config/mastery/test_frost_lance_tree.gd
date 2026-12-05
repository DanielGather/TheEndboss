extends GutTest

# Neu (PRD Talentbäume der Zauber 7.1, Etappe 9): der Baum der Frostlanze in der Config mit den
# Startwerten des PRD (Wege Kälte, Scherben, Wucht). Die Wirkung prüfen test_frost_lance_talents.gd
# und test_frost_lance_forms.gd (Ränge 4 bis 8).

const POOL_PATH: String = "res://src/config/mastery/mastery_pool_config.tres"
const UI_CONFIG_PATH: String = "res://src/config/dungeon/dungeon_ui_config.tres"

var _tree: AbilityMasteryTreeDef


func before_all() -> void:
	var pool := load(POOL_PATH) as MasteryPoolConfig
	_tree = pool.get_tree(AbilityHit.SOURCE_FROST_LANCE)


func _option(rank_index: int, option_index: int) -> MasteryNodeDef:
	return _tree.ranks[rank_index].options[option_index]


func test_the_pool_has_a_valid_tree_for_the_frost_lance() -> void:
	var pool := load(POOL_PATH) as MasteryPoolConfig

	assert_not_null(_tree)
	assert_eq(_tree.validate(), [] as Array[String])
	assert_eq(pool.validate(), [] as Array[String])
	assert_eq(_tree.display_name, "Frostlanze")
	assert_eq(_tree.glyph_layout.validate(), [] as Array[String])
	assert_eq(pool.trees.find(_tree), 3, "nach dem Pulsschlag")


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
			[&"lance_eisdorn", &"lance_klirrkaelte"],
			[&"lance_reifbahn", &"lance_glaseis", &"lance_eisnagel"],
			[&"lance_schockfrost", &"lance_splitterkette", &"lance_nachsetzen"],
		]
	)


func test_each_way_of_rank_three_needs_its_talent_of_rank_two() -> void:
	assert_eq(_option(2, 0).required_node_ids, [&"lance_reifbahn"] as Array[StringName])
	assert_eq(_option(2, 1).required_node_ids, [&"lance_glaseis"] as Array[StringName])
	assert_eq(_option(2, 2).required_node_ids, [&"lance_eisnagel"] as Array[StringName])
	var square := MasteryNodeDef.Shape.SQUARE
	var round := MasteryNodeDef.Shape.ROUND
	for option in _tree.ranks[0].options:
		assert_eq(option.shape, round, option.id)
	for rank: MasteryRankDef in _tree.ranks.slice(1, 3):
		for option: MasteryNodeDef in rank.options:
			assert_eq(option.shape, square, option.id)


func test_the_first_talents_carry_the_start_values_of_the_prd() -> void:
	assert_eq((_option(0, 0).effects[0] as DamageBonusEffect).percent, 10.0)
	assert_eq((_option(0, 1).effects[0] as LanceChillEffect).chill_percent, 25.0)
	var path := _option(1, 0).effects[0] as FrostPathEffect
	assert_eq([path.distance_px, path.chill_percent], [40.0, 25.0])
	assert_eq((_option(1, 1).effects[0] as GlassIceEffect).damage_percent, 60.0)
	var nail := _option(1, 2).effects[0] as IceNailEffect
	assert_eq([nail.hold_ms, nail.elite_hold_ms, nail.lockout_ms], [800.0, 400.0, 3000.0])
	var flash := _option(2, 0).effects[0] as FlashFreezeEffect
	assert_eq([flash.radius_px, flash.min_chill_percent], [90.0, 50.0])
	assert_eq((_option(2, 1).effects[0] as ShatterChainEffect).max_extra_shatters, 4)
	var follow := _option(2, 2).effects[0] as FollowUpEffect
	assert_eq([follow.window_ms, follow.cooldown_percent], [1000.0, 50.0])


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
		_option(1, 2).effects[0].describe_strength(texts),
		"1. Ziel 0,8 s fest (Elite 0,4 s), alle 3 s"
	)


## Die Glyphe trägt die Farben der Frostlanze (Eisweiß gewählt, Eisblau wählbar; Regel 14).
func test_the_glyph_has_the_colors_of_the_frost_lance() -> void:
	assert_eq(_tree.glyph_layout.chosen_color, Color(0.75, 0.92, 1.0))
	assert_eq(_tree.glyph_layout.available_color, Color(0.45, 0.75, 1.0))


## Teil 2: alle acht Ränge mit den Schwellen des Feuerballs und den IDs des PRD.
func test_all_eight_ranks_unlock_at_the_thresholds_of_the_fireball() -> void:
	var kills: Array[int] = []
	var ids: Array[Array] = []
	for rank: MasteryRankDef in _tree.ranks.slice(3):
		kills.append(rank.required_kills)
		var rank_ids: Array[StringName] = []
		for option in rank.options:
			rank_ids.append(option.id)
		ids.append(rank_ids)

	assert_eq(_tree.ranks.size(), 8)
	assert_eq(kills, [3500, 5500, 8000, 11500, 15000] as Array[int])
	assert_eq(
		ids,
		[
			[&"lance_faecher", &"lance_gletscher", &"lance_frostkern"],
			[&"lance_sternfaecher", &"lance_bruchkante", &"lance_kernsplitter"],
			[&"lance_ewiges_eis", &"lance_dampfstoss", &"lance_frostsaat"],
			[&"lance_meisterkarte"],
			[&"lance_eisgeburt", &"lance_notfrost"],
		]
	)


## Rang 4 verlangt einen Weg aus Rang 3, Rang 5 seine Form, Rang 6 eine Vertiefung, Rang 7 eine
## Wahl in Rang 6, Rang 8 die Meisterkarte.
func test_the_later_ranks_need_the_rank_before() -> void:
	var third: Array[StringName] = [
		&"lance_schockfrost", &"lance_splitterkette", &"lance_nachsetzen"
	]
	var deep: Array[StringName] = [
		&"lance_sternfaecher", &"lance_bruchkante", &"lance_kernsplitter"
	]
	var sixth: Array[StringName] = [&"lance_ewiges_eis", &"lance_dampfstoss", &"lance_frostsaat"]
	for option in _tree.ranks[3].options:
		assert_eq(option.required_node_ids, third, option.id)
	assert_eq(_option(4, 0).required_node_ids, [&"lance_faecher"] as Array[StringName])
	assert_eq(_option(4, 1).required_node_ids, [&"lance_gletscher"] as Array[StringName])
	assert_eq(_option(4, 2).required_node_ids, [&"lance_frostkern"] as Array[StringName])
	for option in _tree.ranks[5].options:
		assert_eq(option.required_node_ids, deep, option.id)
	assert_eq(_option(6, 0).required_node_ids, sixth)
	for option in _tree.ranks[7].options:
		assert_eq(option.required_node_ids, [&"lance_meisterkarte"] as Array[StringName])
	assert_true(_option(6, 0).effects.is_empty(), "die Meisterkarte selbst wirkt nicht")


## Formen der Knoten wie in der Tabelle des PRD (rund / eckig).
func test_the_later_talents_have_the_shapes_of_the_prd() -> void:
	var round := MasteryNodeDef.Shape.ROUND
	var square := MasteryNodeDef.Shape.SQUARE
	var expected: Array[Array] = [
		[square, square, square],
		[round, round, round],
		[round, square, square],
		[square],
		[square, square],
	]
	for rank_offset in expected.size():
		var rank := _tree.ranks[rank_offset + 3]
		for option_index in rank.options.size():
			var option := rank.options[option_index]
			assert_eq(option.shape, expected[rank_offset][option_index], option.id)


func test_the_later_talents_carry_the_start_values_of_the_prd() -> void:
	var fan := _option(3, 0).effects[0] as LanceFanEffect
	assert_eq(
		[fan.lance_count, fan.damage_percent, fan.delay_ms, fan.max_lances], [3, 45.0, 100.0, 15]
	)
	var wall := _option(3, 1).effects[0] as GlacierEffect
	assert_eq(
		[wall.duration_ms, wall.length_px, wall.width_px, wall.tick_ms, wall.tick_percent],
		[3000.0, 120.0, 24.0, 500.0, 15.0]
	)
	assert_eq(wall.max_walls, 3)
	assert_eq((_option(3, 2).effects[0] as FrostCoreEffect).radius_px, 110.0)
	var star := _option(4, 0).effects[0] as StarFanEffect
	assert_eq([star.lance_count, star.max_lances], [5, 25])
	assert_true((_option(4, 1).effects[0] as BreakingEdgeEffect).breaks_on_melt)
	assert_eq((_option(4, 2).effects[0] as CoreSplinterEffect).max_shatters, 6)
	assert_eq((_option(5, 0).effects[0] as EternalIceEffect).immunity_ms, 2000.0)
	assert_eq((_option(5, 1).effects[0] as SteamBlastEffect).bonus_percent, 50.0)
	var seed := _option(5, 2).effects[0] as FrostSeedEffect
	assert_eq([seed.duration_ms, seed.max_crystals], [5000.0, 3])
	var birth := _option(7, 0).effects[0] as IceBirthEffect
	assert_eq([birth.damage_percent, birth.max_per_s], [50.0, 2])
	assert_eq((_option(7, 1).effects[0] as LastFrostEffect).hp_percent, 35.0)


## Der Baum ist vollständig: Die Glyphe hat einen Platz je Option und keine leeren Plätze mehr.
func test_the_glyph_has_a_place_for_every_option_and_no_empty_ones() -> void:
	var layout := _tree.glyph_layout
	assert_eq(layout.positions.size(), _tree.ranks.size())
	for rank_index in _tree.ranks.size():
		assert_eq(layout.positions[rank_index].size(), _tree.ranks[rank_index].options.size())
	assert_true(layout.placeholder_positions.is_empty())


## Die Frost-Talente sagen, dass sie Frost brauchen (Talente-Screen: „Wirkt nicht mit …“).
func test_the_frost_talents_of_the_later_ranks_need_frost() -> void:
	var frost := Element.Kind.FROST
	var none := Element.Kind.NONE
	assert_eq(_option(3, 0).get_required_element(), none, "Fächer")
	assert_eq(_option(3, 1).get_required_element(), none, "Gletscher")
	assert_eq(_option(3, 2).get_required_element(), frost, "Frostkern")
	assert_eq(_option(4, 1).get_required_element(), frost, "Bruchkante")
	assert_eq(_option(5, 1).get_required_element(), frost, "Dampfstoß")
	assert_eq(_option(7, 1).get_required_element(), frost, "Notfrost")
