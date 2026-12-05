extends GutTest

# Neu (PRD Talentbäume der Zauber 6, Etappe 6): die drei Meisterkarten des Pulsschlags. Jede
# verlangt ihre Form und die Meisterkarte des Baums, ist selten, hat zwei Stufen und gilt nur für
# den Pulsschlag als Start-Zauber; ohne ihre Form erscheint sie nicht.

const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"

const FORM_BY_CARD: Dictionary[String, StringName] = {
	"pulse_avalanche": &"pulse_feuerwalze",
	"pulse_black_hole": &"pulse_implosion",
	"pulse_polyphony": &"pulse_zwillingspuls",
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
			[FORM_BY_CARD[card_id], &"pulse_meisterkarte"] as Array[StringName],
			card_id
		)
		assert_eq(card.scope, AbilityUpgradeOption.Scope.PULSE, card_id)
		assert_eq(card.rarity, UpgradeRarity.Rarity.RARE, card_id)
		assert_eq(card.max_picks_per_run, 2, card_id)
		assert_eq(card.later_stack_effects.size(), 1, card_id)
		assert_eq(card.validate(), [] as Array[String], card_id)


## Nur die Karte der gewählten Form kommt durch den Filter des Laufs.
func test_only_the_card_of_the_chosen_form_is_offered() -> void:
	for card_id in FORM_BY_CARD:
		var chosen: Array[StringName] = [FORM_BY_CARD[card_id], &"pulse_meisterkarte"]
		var offered := LevelUpChoices.find_master_cards(_abilities.upgrades, chosen)
		var offered_ids: Array[String] = []
		for option in offered:
			offered_ids.append(option.id)
		assert_eq(offered_ids, [card_id] as Array[String], card_id)
	var without_master: Array[StringName] = [&"pulse_feuerwalze"]
	assert_true(LevelUpChoices.find_master_cards(_abilities.upgrades, without_master).is_empty())


## Ziehbar nur mit dem Pulsschlag als Start-Zauber: Ist er nur gebunden (Feuerball im Stab), gelten
## die Karten des Laufs nicht für ihn, und die Karte kommt nicht.
func test_the_card_comes_only_with_the_pulse_as_start_spell() -> void:
	var card := _abilities.get_upgrade("pulse_avalanche")
	var options: Array[AbilityUpgradeOption] = [card]
	var pool := UpgradePoolConfig.new()
	var pulse_state := RunUpgradeState.new()
	pulse_state.configure(options, _abilities.get_ability_tags(), DungeonAbility.Id.PULSE)
	var fireball_state := RunUpgradeState.new()
	fireball_state.configure(options, _abilities.get_ability_tags(), DungeonAbility.Id.FIREBALL)

	assert_true(UpgradeRoller.is_drawable(card, pulse_state, pool))
	assert_false(UpgradeRoller.is_drawable(card, fireball_state, pool))
	assert_true(card.applies_to(DungeonAbility.Id.PULSE))
	assert_false(card.applies_to(DungeonAbility.Id.CHAIN_LIGHTNING))


## Auf dem echten Weg: Mit allen Rängen und einer Wahl in Rang 4 und 6 ist die Meisterkarte (Rang 7,
## einzige Option) gewählt, Rang 8 erreichbar, und die Karte der Form kommt durch den Filter des
## Laufs. Ohne Wahl in Rang 6 ist die Meisterkarte (wie beim Feuerball) nicht erreichbar.
func test_the_master_card_rank_counts_as_chosen_on_the_real_path() -> void:
	var tree := (
		(load("res://src/config/mastery/mastery_pool_config.tres") as MasteryPoolConfig)
		. get_tree(AbilityHit.SOURCE_PULSE)
	)
	var last_rank := tree.ranks[-1].required_kills
	var full := AbilityMasteryProgress.create(
		AbilityHit.SOURCE_PULSE, last_rank, [0, 0, 0, 2, 2, 1, -1, 0] as Array[int]
	)
	var without_six := AbilityMasteryProgress.create(
		AbilityHit.SOURCE_PULSE, last_rank, [0, 0, 0, 2, 2, -1, -1, 0] as Array[int]
	)

	var chosen := MasteryCalc.chosen_node_ids(full, tree)
	var offered := LevelUpChoices.filter_for_run(
		_abilities.upgrades, [] as Array[DungeonAbility.Id], chosen, false
	)

	assert_has(chosen, &"pulse_zwillingspuls")
	assert_has(chosen, &"pulse_meisterkarte")
	assert_has(chosen, &"pulse_standhaft")
	assert_true(offered.has(_abilities.get_upgrade("pulse_polyphony")))
	assert_false(offered.has(_abilities.get_upgrade("pulse_avalanche")))
	assert_does_not_have(MasteryCalc.chosen_node_ids(without_six, tree), &"pulse_meisterkarte")
