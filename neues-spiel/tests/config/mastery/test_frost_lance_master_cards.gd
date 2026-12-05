extends GutTest

# Neu (PRD Talentbäume der Zauber 7.1, Etappe 9 Teil 2): die drei Meisterkarten der Frostlanze. Jede
# verlangt ihre Form und die Meisterkarte des Baums, ist selten, hat zwei Stufen und gilt nur für
# die Frostlanze als Start-Zauber; ohne ihre Form erscheint sie nicht.

const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"

const FORM_BY_CARD: Dictionary[String, StringName] = {
	"lance_polar_wind": &"lance_faecher",
	"lance_ice_prison": &"lance_gletscher",
	"lance_frost_cascade": &"lance_frostkern",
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
			[FORM_BY_CARD[card_id], &"lance_meisterkarte"] as Array[StringName],
			card_id
		)
		assert_eq(card.scope, AbilityUpgradeOption.Scope.FROST_LANCE, card_id)
		assert_eq(card.rarity, UpgradeRarity.Rarity.RARE, card_id)
		assert_eq(card.max_picks_per_run, 2, card_id)
		assert_eq(card.later_stack_effects.size(), 1, card_id)
		assert_eq(card.validate(), [] as Array[String], card_id)


## Nur die Karte der gewählten Form kommt durch den Filter des Laufs.
func test_only_the_card_of_the_chosen_form_is_offered() -> void:
	for card_id in FORM_BY_CARD:
		var chosen: Array[StringName] = [FORM_BY_CARD[card_id], &"lance_meisterkarte"]
		var offered := LevelUpChoices.find_master_cards(_abilities.upgrades, chosen)
		var offered_ids: Array[String] = []
		for option in offered:
			offered_ids.append(option.id)
		assert_eq(offered_ids, [card_id] as Array[String], card_id)
	var without_master: Array[StringName] = [&"lance_faecher"]
	assert_true(LevelUpChoices.find_master_cards(_abilities.upgrades, without_master).is_empty())


## Ziehbar nur mit der Frostlanze als Start-Zauber: Ist sie nur gebunden (Feuerball im Stab), gelten
## die Karten des Laufs nicht für sie, und die Karte kommt nicht.
func test_the_card_comes_only_with_the_frost_lance_as_start_spell() -> void:
	var card := _abilities.get_upgrade("lance_polar_wind")
	var options: Array[AbilityUpgradeOption] = [card]
	var pool := UpgradePoolConfig.new()
	var lance_state := RunUpgradeState.new()
	lance_state.configure(options, _abilities.get_ability_tags(), DungeonAbility.Id.FROST_LANCE)
	var fireball_state := RunUpgradeState.new()
	fireball_state.configure(options, _abilities.get_ability_tags(), DungeonAbility.Id.FIREBALL)

	assert_true(UpgradeRoller.is_drawable(card, lance_state, pool))
	assert_false(UpgradeRoller.is_drawable(card, fireball_state, pool))
	assert_true(card.applies_to(DungeonAbility.Id.FROST_LANCE))
	assert_false(card.applies_to(DungeonAbility.Id.PULSE))


## Auf dem echten Weg: Mit allen Rängen und einer Wahl in Rang 4 und 6 ist die Meisterkarte (Rang 7,
## einzige Option) gewählt, Rang 8 erreichbar, und die Karte der Form kommt durch den Filter des
## Laufs. Ohne Wahl in Rang 6 ist die Meisterkarte (wie beim Feuerball) nicht erreichbar.
func test_the_master_card_rank_counts_as_chosen_on_the_real_path() -> void:
	var tree := (
		(load("res://src/config/mastery/mastery_pool_config.tres") as MasteryPoolConfig)
		. get_tree(AbilityHit.SOURCE_FROST_LANCE)
	)
	var last_rank := tree.ranks[-1].required_kills
	var full := AbilityMasteryProgress.create(
		AbilityHit.SOURCE_FROST_LANCE, last_rank, [0, 0, 0, 2, 2, 1, -1, 0] as Array[int]
	)
	var without_six := AbilityMasteryProgress.create(
		AbilityHit.SOURCE_FROST_LANCE, last_rank, [0, 0, 0, 2, 2, -1, -1, 0] as Array[int]
	)

	var chosen := MasteryCalc.chosen_node_ids(full, tree)
	var offered := LevelUpChoices.filter_for_run(
		_abilities.upgrades, [] as Array[DungeonAbility.Id], chosen, false
	)

	assert_has(chosen, &"lance_frostkern")
	assert_has(chosen, &"lance_meisterkarte")
	assert_has(chosen, &"lance_eisgeburt")
	assert_true(offered.has(_abilities.get_upgrade("lance_frost_cascade")))
	assert_false(offered.has(_abilities.get_upgrade("lance_polar_wind")))
	assert_does_not_have(MasteryCalc.chosen_node_ids(without_six, tree), &"lance_meisterkarte")


## Die Stufen tragen die Werte des PRD: Polarwind 60 % auf Stufe 2, Eiskerker Umkreis 90 und Takt
## 30 % auf Stufe 2, Frostkaskade 70/4 und 110/6.
func test_the_cards_carry_the_values_of_the_prd() -> void:
	var polar := _abilities.get_upgrade("lance_polar_wind")
	var prison := _abilities.get_upgrade("lance_ice_prison")
	var cascade := _abilities.get_upgrade("lance_frost_cascade")
	var polar_two := polar.later_stack_effects[0] as PolarWindEffect
	var prison_one := prison.effect as IcePrisonEffect
	var prison_two := prison.later_stack_effects[0] as IcePrisonEffect
	var cascade_one := cascade.effect as FrostCascadeEffect
	var cascade_two := cascade.later_stack_effects[0] as FrostCascadeEffect

	assert_eq((polar.effect as PolarWindEffect).damage_percent, 0.0)
	assert_eq(polar_two.damage_percent, 60.0)
	assert_eq([prison_one.ring_radius_px, prison_one.tick_percent], [90.0, 0.0])
	assert_eq([prison_two.ring_radius_px, prison_two.tick_percent], [90.0, 30.0])
	assert_eq([cascade_one.radius_px, cascade_one.max_count], [70.0, 4])
	assert_eq([cascade_two.radius_px, cascade_two.max_count], [110.0, 6])
