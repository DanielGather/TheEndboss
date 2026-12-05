extends GutTest

# Neu (PRD Talentbäume der Zauber 7.3, Etappe 11): die drei Meisterkarten der Glutgeister. Jede
# verlangt ihre Form und die Meisterkarte des Baums, ist selten, hat zwei Stufen und gilt nur für
# die Glutgeister als Start-Zauber; ohne ihre Form erscheint sie nicht.

const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"

const FORM_BY_CARD: Dictionary[String, StringName] = {
	"spirits_spark_sea": &"spirits_schwarm",
	"spirits_titan": &"spirits_koloss",
	"spirits_wisp_brood": &"spirits_irrlichter",
}

var _abilities: DungeonAbilitiesConfig


func before_all() -> void:
	_abilities = load(ABILITIES_PATH) as DungeonAbilitiesConfig


func test_every_card_needs_its_form_and_the_master_card_talent() -> void:
	for card_id in FORM_BY_CARD:
		var card := _abilities.get_upgrade(card_id)
		assert_not_null(card, card_id)
		assert_eq(
			card.required_mastery_nodes,
			[FORM_BY_CARD[card_id], &"spirits_meisterkarte"] as Array[StringName],
			card_id
		)
		assert_eq(card.scope, AbilityUpgradeOption.Scope.EMBER_SPIRITS, card_id)
		assert_eq(card.rarity, UpgradeRarity.Rarity.RARE, card_id)
		assert_eq(card.max_picks_per_run, 2, card_id)
		assert_eq(card.later_stack_effects.size(), 1, card_id)
		assert_eq(card.validate(), [] as Array[String], card_id)


## Nur die Karte der gewählten Form kommt durch den Filter des Laufs.
func test_only_the_card_of_the_chosen_form_is_offered() -> void:
	for card_id in FORM_BY_CARD:
		var chosen: Array[StringName] = [FORM_BY_CARD[card_id], &"spirits_meisterkarte"]
		var offered := LevelUpChoices.find_master_cards(_abilities.upgrades, chosen)
		var offered_ids: Array[String] = []
		for option in offered:
			offered_ids.append(option.id)
		assert_eq(offered_ids, [card_id] as Array[String], card_id)
	var without_master: Array[StringName] = [&"spirits_schwarm"]
	assert_true(LevelUpChoices.find_master_cards(_abilities.upgrades, without_master).is_empty())


## Ziehbar nur mit den Glutgeistern als Start-Zauber.
func test_the_card_comes_only_with_the_ember_spirits_as_start_spell() -> void:
	var card := _abilities.get_upgrade("spirits_titan")
	var options: Array[AbilityUpgradeOption] = [card]
	var pool := UpgradePoolConfig.new()
	var spirits_state := RunUpgradeState.new()
	spirits_state.configure(options, _abilities.get_ability_tags(), DungeonAbility.Id.EMBER_SPIRITS)
	var beam_state := RunUpgradeState.new()
	beam_state.configure(options, _abilities.get_ability_tags(), DungeonAbility.Id.EMBER_BEAM)

	assert_true(UpgradeRoller.is_drawable(card, spirits_state, pool))
	assert_false(UpgradeRoller.is_drawable(card, beam_state, pool))
	assert_true(card.applies_to(DungeonAbility.Id.EMBER_SPIRITS))
	assert_false(card.applies_to(DungeonAbility.Id.EMBER_BEAM))


## Auf dem echten Weg: Mit allen Rängen und einer Wahl in Rang 4 und 6 ist die Meisterkarte gewählt,
## Rang 8 erreichbar, und die Karte der Form kommt durch den Filter des Laufs.
func test_the_master_card_rank_counts_as_chosen_on_the_real_path() -> void:
	var tree := (
		(load("res://src/config/mastery/mastery_pool_config.tres") as MasteryPoolConfig)
		. get_tree(AbilityHit.SOURCE_EMBER_SPIRITS)
	)
	var last_rank := tree.ranks[-1].required_kills
	var full := AbilityMasteryProgress.create(
		AbilityHit.SOURCE_EMBER_SPIRITS, last_rank, [0, 0, 0, 1, 1, 1, -1, 0] as Array[int]
	)
	var chosen := MasteryCalc.chosen_node_ids(full, tree)
	var offered := LevelUpChoices.filter_for_run(
		_abilities.upgrades, [] as Array[DungeonAbility.Id], chosen, false
	)

	assert_has(chosen, &"spirits_koloss")
	assert_has(chosen, &"spirits_meisterkarte")
	assert_has(chosen, &"spirits_geistersprung")
	assert_true(offered.has(_abilities.get_upgrade("spirits_titan")))
	assert_false(offered.has(_abilities.get_upgrade("spirits_spark_sea")))


## Die Stufen tragen die Werte des PRD: Funkenmeer 2 Funken je 50 % und auf Stufe 2 der Schwarm
## dreimal so groß (bis 16), Titan auf Stufe 2 +25 %, Lichterbrut 3 s / 30 % / 4 und 5 s / 45 % / 6.
func test_the_cards_carry_the_values_of_the_prd() -> void:
	var sea := _abilities.get_upgrade("spirits_spark_sea")
	var titan := _abilities.get_upgrade("spirits_titan")
	var brood := _abilities.get_upgrade("spirits_wisp_brood")
	var sea_one := sea.effect as SparkSeaEffect
	var sea_two := sea.later_stack_effects[0] as SparkSeaEffect
	var brood_one := brood.effect as WispBroodEffect
	var brood_two := brood.later_stack_effects[0] as WispBroodEffect

	assert_eq([sea_one.spark_count, sea_one.damage_percent], [2, 50.0])
	assert_eq([sea_one.swarm_per_spirit, sea_one.swarm_max_total], [0, 0])
	assert_eq([sea_two.spark_count, sea_two.swarm_per_spirit, sea_two.swarm_max_total], [2, 3, 16])
	assert_eq((titan.effect as TitanEffect).damage_percent, 0.0)
	assert_eq((titan.later_stack_effects[0] as TitanEffect).damage_percent, 25.0)
	assert_eq([brood_one.lifetime_ms, brood_one.damage_percent], [3000.0, 30.0])
	assert_eq(brood_one.max_count, 4)
	assert_eq([brood_two.lifetime_ms, brood_two.damage_percent], [5000.0, 45.0])
	assert_eq(brood_two.max_count, 6)
