extends GutTest

# Neu (PRD Talentbäume der Zauber 7.1, Etappe 9): der Baum der Frostlanze in der Config mit den
# Startwerten des PRD (Wege Kälte, Scherben, Wucht). Die Wirkung prüfen test_frost_lance_talents.gd
# und die Tests der Ränge 4 bis 8.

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
