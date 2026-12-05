extends GutTest

# Neu (PRD Talentbäume der Zauber 4 und 5, Etappe 4): die drei Meisterkarten des Kettenblitzes.
# Jede verlangt ihre Form und die Meisterkarte des Baums, ist selten, hat zwei Stufen und gilt nur
# für den Kettenblitz als Start-Zauber; ohne ihre Form erscheint sie nicht.

const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"

const FORM_BY_CARD: Dictionary[String, StringName] = {
	"chain_endless_spark": &"chain_wanderfunke",
	"chain_world_thunder": &"chain_donnerkeil",
	"chain_storm_wall": &"chain_gewitterwand",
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
			[FORM_BY_CARD[card_id], &"chain_meisterkarte"] as Array[StringName],
			card_id
		)
		assert_eq(card.scope, AbilityUpgradeOption.Scope.CHAIN_LIGHTNING, card_id)
		assert_eq(card.rarity, UpgradeRarity.Rarity.RARE, card_id)
		assert_eq(card.max_picks_per_run, 2, card_id)
		assert_eq(card.later_stack_effects.size(), 1, card_id)
		assert_eq(card.validate(), [] as Array[String], card_id)


## Nur die Karte der gewählten Form kommt durch den Filter des Laufs.
func test_only_the_card_of_the_chosen_form_is_offered() -> void:
	for card_id in FORM_BY_CARD:
		var chosen: Array[StringName] = [FORM_BY_CARD[card_id], &"chain_meisterkarte"]
		var offered := LevelUpChoices.find_master_cards(_abilities.upgrades, chosen)
		var offered_ids: Array[String] = []
		for option in offered:
			offered_ids.append(option.id)
		assert_eq(offered_ids, [card_id] as Array[String], card_id)
	var without_master: Array[StringName] = [&"chain_wanderfunke"]
	assert_true(LevelUpChoices.find_master_cards(_abilities.upgrades, without_master).is_empty())


## Ziehbar nur mit dem Kettenblitz als Start-Zauber: Ist er nur gebunden (Feuerball im Stab), gelten
## die Karten des Laufs nicht für ihn, und die Karte kommt nicht.
func test_the_card_comes_only_with_the_chain_lightning_as_start_spell() -> void:
	var card := _abilities.get_upgrade("chain_endless_spark")
	var options: Array[AbilityUpgradeOption] = [card]
	var pool := UpgradePoolConfig.new()
	var chain_state := RunUpgradeState.new()
	chain_state.configure(options, _abilities.get_ability_tags(), DungeonAbility.Id.CHAIN_LIGHTNING)
	var fireball_state := RunUpgradeState.new()
	fireball_state.configure(options, _abilities.get_ability_tags(), DungeonAbility.Id.FIREBALL)

	assert_true(UpgradeRoller.is_drawable(card, chain_state, pool))
	assert_false(UpgradeRoller.is_drawable(card, fireball_state, pool))
	assert_true(card.applies_to(DungeonAbility.Id.CHAIN_LIGHTNING))
	assert_false(card.applies_to(DungeonAbility.Id.PULSE))


## Auf dem echten Weg: Mit allen Rängen und einer Wahl in Rang 4 und 6 ist die Meisterkarte (Rang 7,
## einzige Option) gewählt, Rang 8 erreichbar, und die Karte der Form kommt durch den Filter des
## Laufs. Ohne Wahl in Rang 6 ist die Meisterkarte (wie beim Feuerball) nicht erreichbar.
func test_the_master_card_rank_counts_as_chosen_on_the_real_path() -> void:
	var tree := (
		(load("res://src/config/mastery/mastery_pool_config.tres") as MasteryPoolConfig)
		. get_tree(AbilityHit.SOURCE_CHAIN_LIGHTNING)
	)
	var last_rank := tree.ranks[-1].required_kills
	var full := AbilityMasteryProgress.create(
		AbilityHit.SOURCE_CHAIN_LIGHTNING, last_rank, [0, 0, 0, 2, 2, 1, -1, 0] as Array[int]
	)
	var without_six := AbilityMasteryProgress.create(
		AbilityHit.SOURCE_CHAIN_LIGHTNING, last_rank, [0, 0, 0, 2, 2, -1, -1, 0] as Array[int]
	)

	var chosen := MasteryCalc.chosen_node_ids(full, tree)
	var offered := LevelUpChoices.filter_for_run(
		_abilities.upgrades, [] as Array[DungeonAbility.Id], chosen, false
	)

	assert_has(chosen, &"chain_gewitterwand")
	assert_has(chosen, &"chain_meisterkarte")
	assert_has(chosen, &"chain_sturmlauf")
	assert_true(offered.has(_abilities.get_upgrade("chain_storm_wall")))
	assert_false(offered.has(_abilities.get_upgrade("chain_endless_spark")))
	assert_does_not_have(MasteryCalc.chosen_node_ids(without_six, tree), &"chain_meisterkarte")
