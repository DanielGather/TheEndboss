extends GutTest

# Neu (PRD Balancing-Leiter 10): Die Referenzfiguren der Balancing-Leiter prüfen sich selbst
# (Name, Teile, Punkte, doppelte Namen); `GameContent` prüft, dass ihre Teile Ausrüstung ohne
# Rahmen sind, die Upgrade-Stufe haben und jeder Talent-Knoten im Baum steht.


func _figure(display_name: String) -> ReferenceCharacterDef:
	var figure := ReferenceCharacterDef.new()
	figure.display_name = display_name
	return figure


func _gear(
	item_id: String,
	base_affix_id: StringName = &"",
	base_tier: int = 6,
	affix_ids: Array[StringName] = [],
	affix_tiers: Array[int] = []
) -> ReferenceGearDef:
	var gear := ReferenceGearDef.new()
	gear.item_id = item_id
	gear.base_affix_id = base_affix_id
	gear.base_tier = base_tier
	gear.affix_ids = affix_ids
	gear.affix_tiers = affix_tiers
	return gear


## Der echte Inhalt mit eigener Balancing-Config (die geladene .tres bleibt unverändert).
func _content_with(figure: ReferenceCharacterDef) -> GameContent:
	var content := SaveFixture.load_content()
	content.balancing = BalancingLadderConfig.new()
	content.balancing.reference_characters = [figure] as Array[ReferenceCharacterDef]
	content.balancing.budget_reference_name = figure.display_name
	return content


func test_the_real_ladder_is_valid_and_has_the_start_figures() -> void:
	var configs := ResourceScan.load_all_of_class(
		"res://src/config/balancing", BalancingLadderConfig
	)

	assert_eq(configs.size(), 1)
	var ladder := configs[0] as BalancingLadderConfig
	assert_eq(ladder.validate(), [] as Array[String])
	for display_name: String in [
		"Kein Gear",
		"Normales Gear",
		"Viel gegrindet",
		"Mittleres Gear",
		"Deathknight-Gear",
		"Endgear",
	]:
		assert_not_null(ladder.get_reference_character(display_name), display_name)


# Neu (Härtung der Balancing-Leiter, CLAUDE.md Punkt 13): Die Budget-Figur bildet eine realistische
# Spielzeit ab. Für den Passivbaum heißt das: so viele Knoten, wie ein Spieler höchstens Punkte hat.
# Wer `max_level` oder `points_per_level` ändert, muss die Figur mitziehen.
func test_the_endgame_figure_spends_every_point_a_player_can_have() -> void:
	var ladder := load("res://src/config/balancing/balancing_ladder.tres") as BalancingLadderConfig
	var tree := load("res://src/config/meta/passive_tree.tres") as PassiveTreeConfig
	var max_points := (tree.max_level - 1) * tree.points_per_level

	var endgame := ladder.get_reference_character(ladder.budget_reference_name)

	assert_eq(endgame.passive_nodes.size(), max_points)


func test_the_real_game_content_knows_the_ladder() -> void:
	var content := load("res://src/config/game_content.tres") as GameContent

	assert_not_null(content.balancing)
	assert_eq(content.validate(), [] as Array[String])


func test_a_figure_needs_a_name_and_valid_gear() -> void:
	var figure := _figure("")
	figure.gear = [_gear("", &"", 7, [&"crit_chance"]), null] as Array[ReferenceGearDef]

	var problems := figure.validate()

	assert_true(problems.has("display_name fehlt."))
	assert_true(problems.has("gear[0]: item_id fehlt."))
	assert_true(problems.has("gear[0]: base_tier muss 1 bis 6 sein (ist 7)."))
	assert_true(problems.has("gear[0]: affix_tiers braucht 1 Werte (hat 0)."))
	assert_true(problems.has("gear[0]: Affixe ohne Grundwert: base_affix_id fehlt."))
	assert_true(problems.has("gear[1] fehlt."))


func test_two_figures_with_the_same_name_are_rejected() -> void:
	var ladder := BalancingLadderConfig.new()
	ladder.reference_characters = (
		[_figure("Frisch"), _figure("Frisch")] as Array[ReferenceCharacterDef]
	)
	ladder.budget_reference_name = "Frisch"

	assert_eq(ladder.validate(), ['Referenzfigur "Frisch" kommt mehrfach vor.'] as Array[String])


func test_the_game_content_checks_items_affixes_talents_and_nodes_of_a_figure() -> void:
	var figure := _figure("Test")
	figure.gear = (
		[
			_gear("raw_ore_copper"),
			_gear("copper_angle_frame"),
			_gear("warlock_ring", &"fire_damage")
		]
		as Array[ReferenceGearDef]
	)
	figure.talent_node_ids = [&"fireball_glutkraft", &"gibt_es_nicht"] as Array[StringName]
	figure.passive_nodes = PackedStringArray(["way:start:glut:0", "glut:small:0"])

	var problems := _content_with(figure).validate()

	assert_true(
		problems.has('Referenzfigur "Test": "raw_ore_copper" ist keine Ausrüstung ohne Rahmen.')
	)
	assert_true(
		problems.has('Referenzfigur "Test": "copper_angle_frame" ist keine Ausrüstung ohne Rahmen.')
	)
	# Ein Grundwert ist immer ein Charakterwert (`GearAffixCheck`); Feuerschaden ist keiner.
	assert_true(
		(
			problems
			. has(
				'Referenzfigur "Test": "warlock_ring": Der Grundwert "fire_damage" ist kein Charakterwert.'
			)
		)
	)
	assert_true(problems.has('Referenzfigur "Test": Talent-Knoten "gibt_es_nicht" gibt es nicht.'))
	assert_true(
		(
			problems
			. has(
				'Referenzfigur "Test": Knoten "glut:small:0" gibt es nicht oder er hängt nicht am Start.'
			)
		)
	)
	assert_eq(problems.size(), 5)


func test_without_balancing_data_the_game_content_is_still_valid() -> void:
	var content := SaveFixture.load_content()
	content.balancing = null

	assert_eq(content.validate(), [] as Array[String])


func test_the_budget_needs_its_figure_and_shares_between_zero_and_one() -> void:
	var ladder := BalancingLadderConfig.new()
	ladder.reference_characters = [_figure("Frisch")] as Array[ReferenceCharacterDef]
	ladder.budget_reference_name = "Endgame"
	ladder.gear_max_share = 1.5
	ladder.passive_tree_max_share = -0.1

	var problems := ladder.validate()

	assert_true(problems.has('budget_reference_name "Endgame" ist keine Referenzfigur.'))
	assert_true(problems.has("gear_max_share muss zwischen 0.0 und 1.0 liegen (ist 1.5)."))
	assert_true(problems.has("passive_tree_max_share muss zwischen 0.0 und 1.0 liegen (ist -0.1)."))
	assert_eq(problems.size(), 3)
	# Vorgabe der Klasse seit dem 29.11.2026: 55 / 18 / 12 / 15 %.
	assert_eq(ladder.get_max_share(PowerBreakdown.Source.TALENTS), 0.18)
