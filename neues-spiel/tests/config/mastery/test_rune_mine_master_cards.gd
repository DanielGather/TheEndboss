extends GutTest

# Neu (PRD Talentbäume der Zauber 7.4, Etappe 12): die drei Meisterkarten der Runenmine. Jede
# verlangt ihre Form und die Meisterkarte des Baums, ist selten, hat zwei Stufen und gilt nur für
# die Runenmine als Start-Zauber; ohne ihre Form erscheint sie nicht.

const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"

const FORM_BY_CARD: Dictionary[String, StringName] = {
	"mine_bombardment": &"mine_springmine",
	"mine_glyph_ban": &"mine_glyphenkreis",
	"mine_second_ignition": &"mine_zeitbombe",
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
			[FORM_BY_CARD[card_id], &"mine_meisterkarte"] as Array[StringName],
			card_id
		)
		assert_eq(card.scope, AbilityUpgradeOption.Scope.RUNE_MINE, card_id)
		assert_eq(card.rarity, UpgradeRarity.Rarity.RARE, card_id)
		assert_eq(card.max_picks_per_run, 2, card_id)
		assert_eq(card.later_stack_effects.size(), 1, card_id)
		assert_eq(card.validate(), [] as Array[String], card_id)


## Nur die Karte der gewählten Form kommt durch den Filter des Laufs.
func test_only_the_card_of_the_chosen_form_is_offered() -> void:
	for card_id in FORM_BY_CARD:
		var chosen: Array[StringName] = [FORM_BY_CARD[card_id], &"mine_meisterkarte"]
		var offered := LevelUpChoices.find_master_cards(_abilities.upgrades, chosen)
		var offered_ids: Array[String] = []
		for option in offered:
			offered_ids.append(option.id)
		assert_eq(offered_ids, [card_id] as Array[String], card_id)
	var without_master: Array[StringName] = [&"mine_zeitbombe"]
	assert_true(LevelUpChoices.find_master_cards(_abilities.upgrades, without_master).is_empty())


## Ziehbar nur mit der Runenmine als Start-Zauber.
func test_the_card_comes_only_with_the_rune_mine_as_start_spell() -> void:
	var card := _abilities.get_upgrade("mine_glyph_ban")
	var options: Array[AbilityUpgradeOption] = [card]
	var pool := UpgradePoolConfig.new()
	var mine_state := RunUpgradeState.new()
	mine_state.configure(options, _abilities.get_ability_tags(), DungeonAbility.Id.RUNE_MINE)
	var spirits_state := RunUpgradeState.new()
	spirits_state.configure(options, _abilities.get_ability_tags(), DungeonAbility.Id.EMBER_SPIRITS)

	assert_true(UpgradeRoller.is_drawable(card, mine_state, pool))
	assert_false(UpgradeRoller.is_drawable(card, spirits_state, pool))
	assert_true(card.applies_to(DungeonAbility.Id.RUNE_MINE))
	assert_false(card.applies_to(DungeonAbility.Id.EMBER_SPIRITS))


## Auf dem echten Weg: Mit allen Rängen und einer Wahl in Rang 4 und 6 ist die Meisterkarte gewählt,
## Rang 8 erreichbar, und die Karte der Form kommt durch den Filter des Laufs.
func test_the_master_card_rank_counts_as_chosen_on_the_real_path() -> void:
	var tree := (
		(load("res://src/config/mastery/mastery_pool_config.tres") as MasteryPoolConfig)
		. get_tree(AbilityHit.SOURCE_RUNE_MINE)
	)
	var last_rank := tree.ranks[-1].required_kills
	var full := AbilityMasteryProgress.create(
		AbilityHit.SOURCE_RUNE_MINE, last_rank, [0, 0, 0, 2, 2, 1, -1, 0] as Array[int]
	)
	var chosen := MasteryCalc.chosen_node_ids(full, tree)
	var offered := LevelUpChoices.filter_for_run(
		_abilities.upgrades, [] as Array[DungeonAbility.Id], chosen, false
	)

	assert_has(chosen, &"mine_zeitbombe")
	assert_has(chosen, &"mine_meisterkarte")
	assert_has(chosen, &"mine_letzte_reserve")
	assert_true(offered.has(_abilities.get_upgrade("mine_second_ignition")))
	assert_false(offered.has(_abilities.get_upgrade("mine_bombardment")))


## Die Stufen tragen die Werte des PRD: Bombardement je 60 % / 80 %, Glyphenbann bis 2 s und auf
## Stufe 2 kleine Minen mit 60 %, Zweitzündung 50 % / 100 %.
func test_the_cards_carry_the_values_of_the_prd() -> void:
	var bombardment := _abilities.get_upgrade("mine_bombardment")
	var ban := _abilities.get_upgrade("mine_glyph_ban")
	var second := _abilities.get_upgrade("mine_second_ignition")
	var ban_one := ban.effect as GlyphBanEffect
	var ban_two := ban.later_stack_effects[0] as GlyphBanEffect

	assert_eq((bombardment.effect as BombardmentEffect).damage_percent, 60.0)
	assert_eq((bombardment.later_stack_effects[0] as BombardmentEffect).damage_percent, 80.0)
	assert_eq([ban_one.max_hold_ms, ban_one.ring_damage_percent], [2000.0, 0.0])
	assert_eq([ban_two.max_hold_ms, ban_two.ring_damage_percent], [2000.0, 60.0])
	assert_eq((second.effect as SecondIgnitionEffect).damage_percent, 50.0)
	assert_eq((second.later_stack_effects[0] as SecondIgnitionEffect).damage_percent, 100.0)
