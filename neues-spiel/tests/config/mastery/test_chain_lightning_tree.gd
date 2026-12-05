extends GutTest

# Neu (PRD Talentbäume der Zauber 5, Etappe 3): der Baum des Kettenblitzes in der Config, Ränge 1
# bis 3 mit den Startwerten des PRD (Wege Kette, Einschlag, Ladung). Die Wirkung prüft
# test_chain_lightning_talents.gd.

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

	assert_eq(kills, [200, 1000, 2000] as Array[int])
	assert_eq(
		ids,
		[
			[&"chain_hochspannung", &"chain_weitsprung"],
			[&"chain_leitfaehig", &"chain_erdung", &"chain_statik"],
			[&"chain_rueckschlag", &"chain_nachzucken", &"chain_entladung"],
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
			assert_false(option.effects[0].describe_strength(texts).is_empty(), option.id)
	assert_eq(
		_option(1, 2).effects[0].describe_strength(texts),
		"+4 % je 100 px gelaufen, höchstens +20 %"
	)
