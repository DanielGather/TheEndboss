extends GutTest

# Neu (PRD Talentbäume der Zauber 7.2, Etappe 10 Teil 2): die drei Meisterkarten des Glutstrahls.
# Jede verlangt ihre Form und die Meisterkarte des Baums, ist selten, hat zwei Stufen und gilt nur
# für den Glutstrahl als Start-Zauber; ohne ihre Form erscheint sie nicht.

const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"

const FORM_BY_CARD: Dictionary[String, StringName] = {
	"beam_spectrum": &"beam_prisma",
	"beam_plasma_flame": &"beam_schweissbrenner",
	"beam_fire_mill": &"beam_leuchtfeuer",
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
			[FORM_BY_CARD[card_id], &"beam_meisterkarte"] as Array[StringName],
			card_id
		)
		assert_eq(card.scope, AbilityUpgradeOption.Scope.EMBER_BEAM, card_id)
		assert_eq(card.rarity, UpgradeRarity.Rarity.RARE, card_id)
		assert_eq(card.max_picks_per_run, 2, card_id)
		assert_eq(card.later_stack_effects.size(), 1, card_id)
		assert_eq(card.validate(), [] as Array[String], card_id)


## Nur die Karte der gewählten Form kommt durch den Filter des Laufs.
func test_only_the_card_of_the_chosen_form_is_offered() -> void:
	for card_id in FORM_BY_CARD:
		var chosen: Array[StringName] = [FORM_BY_CARD[card_id], &"beam_meisterkarte"]
		var offered := LevelUpChoices.find_master_cards(_abilities.upgrades, chosen)
		var offered_ids: Array[String] = []
		for option in offered:
			offered_ids.append(option.id)
		assert_eq(offered_ids, [card_id] as Array[String], card_id)
	var without_master: Array[StringName] = [&"beam_prisma"]
	assert_true(LevelUpChoices.find_master_cards(_abilities.upgrades, without_master).is_empty())


## Ziehbar nur mit dem Glutstrahl als Start-Zauber.
func test_the_card_comes_only_with_the_ember_beam_as_start_spell() -> void:
	var card := _abilities.get_upgrade("beam_spectrum")
	var options: Array[AbilityUpgradeOption] = [card]
	var pool := UpgradePoolConfig.new()
	var beam_state := RunUpgradeState.new()
	beam_state.configure(options, _abilities.get_ability_tags(), DungeonAbility.Id.EMBER_BEAM)
	var fireball_state := RunUpgradeState.new()
	fireball_state.configure(options, _abilities.get_ability_tags(), DungeonAbility.Id.FIREBALL)

	assert_true(UpgradeRoller.is_drawable(card, beam_state, pool))
	assert_false(UpgradeRoller.is_drawable(card, fireball_state, pool))
	assert_true(card.applies_to(DungeonAbility.Id.EMBER_BEAM))
	assert_false(card.applies_to(DungeonAbility.Id.FROST_LANCE))


## Auf dem echten Weg: Mit allen Rängen und einer Wahl in Rang 4 und 6 ist die Meisterkarte gewählt,
## Rang 8 erreichbar, und die Karte der Form kommt durch den Filter des Laufs.
func test_the_master_card_rank_counts_as_chosen_on_the_real_path() -> void:
	var tree := (
		(load("res://src/config/mastery/mastery_pool_config.tres") as MasteryPoolConfig)
		. get_tree(AbilityHit.SOURCE_EMBER_BEAM)
	)
	var last_rank := tree.ranks[-1].required_kills
	var full := AbilityMasteryProgress.create(
		AbilityHit.SOURCE_EMBER_BEAM, last_rank, [0, 0, 0, 2, 2, 1, -1, 0] as Array[int]
	)
	var without_six := AbilityMasteryProgress.create(
		AbilityHit.SOURCE_EMBER_BEAM, last_rank, [0, 0, 0, 2, 2, -1, -1, 0] as Array[int]
	)

	var chosen := MasteryCalc.chosen_node_ids(full, tree)
	var offered := LevelUpChoices.filter_for_run(
		_abilities.upgrades, [] as Array[DungeonAbility.Id], chosen, false
	)

	assert_has(chosen, &"beam_leuchtfeuer")
	assert_has(chosen, &"beam_meisterkarte")
	assert_has(chosen, &"beam_funkenschritt")
	assert_true(offered.has(_abilities.get_upgrade("beam_fire_mill")))
	assert_false(offered.has(_abilities.get_upgrade("beam_spectrum")))
	assert_does_not_have(MasteryCalc.chosen_node_ids(without_six, tree), &"beam_meisterkarte")


## Die Stufen tragen die Werte des PRD: Spektrum 50 % auf Stufe 2, Plasmaflamme +200 % und auf
## Stufe 2 ohne Verlangsamung, Feuermühle 40 px und auf Stufe 2 eine Runde in 1,5 s.
func test_the_cards_carry_the_values_of_the_prd() -> void:
	var spectrum := _abilities.get_upgrade("beam_spectrum")
	var plasma := _abilities.get_upgrade("beam_plasma_flame")
	var mill := _abilities.get_upgrade("beam_fire_mill")
	var plasma_one := plasma.effect as PlasmaFlameEffect
	var plasma_two := plasma.later_stack_effects[0] as PlasmaFlameEffect
	var mill_one := mill.effect as FireMillEffect
	var mill_two := mill.later_stack_effects[0] as FireMillEffect

	assert_eq((spectrum.effect as SpectrumEffect).damage_percent, 0.0)
	assert_eq((spectrum.later_stack_effects[0] as SpectrumEffect).damage_percent, 50.0)
	assert_eq([plasma_one.max_heat_percent, plasma_one.without_slow], [200.0, false])
	assert_eq([plasma_two.max_heat_percent, plasma_two.without_slow], [200.0, true])
	assert_eq([mill_one.push_px, mill_one.round_ms], [40.0, 0.0])
	assert_eq([mill_two.push_px, mill_two.round_ms], [40.0, 1500.0])
