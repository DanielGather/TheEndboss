extends GutTest

# Neu (PRD Talentbäume der Zauber 5, Etappen 3 und 4): der Baum des Kettenblitzes in der Config,
# acht Ränge mit den Startwerten des PRD (Wege Kette, Einschlag, Ladung; Formwahl in Rang 4). Die
# Wirkung prüfen test_chain_lightning_talents.gd und test_chain_lightning_forms.gd.

const POOL_PATH: String = "res://src/config/mastery/mastery_pool_config.tres"
const UI_CONFIG_PATH: String = "res://src/config/dungeon/dungeon_ui_config.tres"

var _tree: AbilityMasteryTreeDef


func before_all() -> void:
	var pool := load(POOL_PATH) as MasteryPoolConfig
	_tree = pool.get_tree(AbilityHit.SOURCE_CHAIN_LIGHTNING)


func _option(rank_index: int, option_index: int) -> MasteryNodeDef:
	return _tree.ranks[rank_index].options[option_index]


func test_the_pool_has_a_valid_tree_for_the_chain_lightning() -> void:
	assert_not_null(_tree)
	assert_eq(_tree.validate(), [] as Array[String])
	assert_eq(_tree.display_name, "Kettenblitz")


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
			[&"chain_hochspannung", &"chain_weitsprung"],
			[&"chain_leitfaehig", &"chain_erdung", &"chain_statik"],
			[&"chain_rueckschlag", &"chain_nachzucken", &"chain_entladung"],
			[&"chain_wanderfunke", &"chain_donnerkeil", &"chain_gewitterwand"],
			[&"chain_dauerlaeufer", &"chain_hammerschlag", &"chain_breite_front"],
			[&"chain_kettenreaktion", &"chain_ueberlast", &"chain_restladung"],
			[&"chain_meisterkarte"],
			[&"chain_sturmlauf", &"chain_auge_des_sturms"],
		]
	)


func test_each_way_of_rank_three_needs_its_talent_of_rank_two() -> void:
	assert_eq(_option(2, 0).required_node_ids, [&"chain_leitfaehig"] as Array[StringName])
	assert_eq(_option(2, 1).required_node_ids, [&"chain_erdung"] as Array[StringName])
	assert_eq(_option(2, 2).required_node_ids, [&"chain_statik"] as Array[StringName])
	assert_eq(_option(1, 2).shape, MasteryNodeDef.Shape.SQUARE, "Statik baut den Zauber um")
	assert_eq(_option(1, 0).shape, MasteryNodeDef.Shape.ROUND)


func test_the_talents_carry_the_start_values_of_the_prd() -> void:
	assert_eq((_option(0, 0).effects[0] as DamageBonusEffect).percent, 10.0)
	assert_eq((_option(0, 1).effects[0] as ChainJumpRadiusEffect).percent, 25.0)
	assert_eq((_option(1, 0).effects[0] as ConductiveEffect).shocked_jump_percent, 100.0)
	var grounding := _option(1, 1).effects[0] as GroundingEffect
	assert_eq([grounding.first_hit_bonus_percent, grounding.jump_loss_percent], [25.0, 10.0])
	var charge := _option(1, 2).effects[0] as StaticChargeEffect
	assert_eq([charge.step_px, charge.percent_per_step, charge.max_percent], [100.0, 4.0, 20.0])
	assert_eq((_option(2, 0).effects[0] as ReturnStrikeEffect).return_damage_percent, 50.0)
	var twitch := _option(2, 1).effects[0] as TwitchEffect
	assert_eq([twitch.delay_ms, twitch.damage_percent], [1000.0, 20.0])
	assert_true(_option(2, 2).effects[0] is DischargeEffect)


## Rang 4 ist die Formwahl (drei eckige Talente), Rang 5 vertieft je eine Form, Rang 7 ist die
## Meisterkarte (einzige Option, gilt mit der Freischaltung als gewählt).
func test_rank_four_chooses_the_form_and_rank_five_deepens_it() -> void:
	for option in _tree.ranks[3].options:
		assert_eq(option.shape, MasteryNodeDef.Shape.SQUARE, option.id)
	for index in 3:
		assert_eq(
			_option(4, index).required_node_ids,
			[_option(3, index).id] as Array[StringName],
			_option(4, index).id
		)
	assert_true(_tree.ranks[6].is_auto_chosen())
	assert_eq(_tree.ranks[7].options.size(), 2)


func test_the_later_talents_carry_the_start_values_of_the_prd() -> void:
	var spark := _option(3, 0).effects[0] as WanderingSparkEffect
	assert_eq([spark.step_ms, spark.loss_percent, spark.end_percent], [150.0, 10.0, 20.0])
	assert_eq((_option(3, 1).effects[0] as ThunderboltEffect).strike_percent, 50.0)
	assert_eq((_option(3, 2).effects[0] as ThunderWallEffect).damage_percent, 70.0)
	assert_eq((_option(4, 1).effects[0] as HammerBlowEffect).crit_step_points, 10.0)
	var front := _option(4, 2).effects[0] as BroadFrontEffect
	assert_eq([front.width_factor, front.status_duration_factor], [2.0, 2.0])
	assert_eq((_option(5, 0).effects[0] as ChainReactionEffect).max_extra_jumps, 3)
	var overload := _option(5, 1).effects[0] as ChainOverloadEffect
	assert_eq([overload.damage_percent, float(overload.max_targets)], [20.0, 2.0])
	assert_eq((_option(5, 2).effects[0] as ResidualChargeEffect).cooldown_percent, 15.0)
	assert_true(_option(7, 0).effects[0] is StormRunEffect)
	assert_eq((_option(7, 1).effects[0] as EyeOfStormEffect).extra_jumps, 1)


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
		"+4 % je 100 px gelaufen, höchstens +20 %"
	)
