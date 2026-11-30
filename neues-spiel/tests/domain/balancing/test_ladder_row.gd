extends GutTest

# Neu (PRD Balancing-Leiter 10): Die Balancing-Leiter rechnet je Referenzfigur eine Zelle je
# Dungeon-Stufe (mit Dungeon-Gewichtung, wie die Stufenwahl) und je Boss-Stufe (volle Endwerte).
# Echter Inhalt: 5 Figuren, Krypta und Friedhof je 4 Stufen, 3 Bosse mit je 4 Stufen; Warlock
# Stufe 1 Ziel 150.

var _content: GameContent


func before_each() -> void:
	_content = SaveFixture.load_content()


func test_every_figure_gets_one_cell_per_dungeon_and_boss_tier() -> void:
	var rows := LadderRow.build_all(_content)

	assert_eq(rows.size(), 6, "mit Deathknight-Gear (PRD Boss2 Etappe 7)")
	assert_eq(rows[0].figure.display_name, "Kein Gear")
	assert_eq(rows[0].cells.size(), 4 + 4 + 3 * 4)
	assert_eq(rows[0].cells[0].content_name, "Krypta 1")
	assert_eq(rows[0].cells[4].content_name, "Friedhof 1")
	assert_eq(rows[0].cells[8].content_name, "Warlock 1")


func test_a_boss_cell_compares_the_full_power_with_the_target_of_the_tier() -> void:
	var fresh := LadderRow.build_all(_content)[0]
	var warlock_one := fresh.cells[8]

	assert_eq(fresh.power, 100.0)
	assert_eq(warlock_one.target_power, 150.0)
	assert_almost_eq(warlock_one.ratio, 100.0 / 150.0, 0.0001)
	assert_eq(warlock_one.rating, RecommendedPower.Rating.VERY_HARD)


func test_a_dungeon_cell_is_the_assessment_of_the_tier_selection() -> void:
	var fresh := LadderRow.build_all(_content)[0]
	var crypt := _content.dungeon.get_first_dungeon()
	var reference := CharacterStats.compute_final_stats([], {}, _content)
	var assessment := TierAssessment.assess(
		_content.dungeon, crypt, 2, reference, reference, _content.character_config
	)

	assert_almost_eq(fresh.cells[1].target_power, assessment.recommended_power, 0.0001)
	assert_eq(fresh.cells[1].rating, assessment.rating)


func test_a_dungeon_without_a_last_tier_shows_the_configured_number_of_tiers() -> void:
	_content.dungeon = _content.dungeon.duplicate() as DungeonContent
	var unlimited := _content.dungeon.get_first_dungeon().duplicate() as DungeonDef
	unlimited.max_tier = 0
	_content.dungeon.dungeons = [unlimited] as Array[DungeonDef]
	_content.balancing = _content.balancing.duplicate() as BalancingLadderConfig
	_content.balancing.unlimited_dungeon_tiers_shown = 2

	assert_eq(LadderRow.build_all(_content)[0].cells.size(), 2 + 3 * 4)


func test_without_balancing_data_there_are_no_rows() -> void:
	_content.balancing = null

	assert_eq(LadderRow.build_all(_content).size(), 0)


func test_the_boss_power_leaves_out_the_talents_that_do_not_work_there_yet() -> void:
	# Entscheidung mit Daniel (14.11.2026): Talente wirken im Boss-Kampf noch nicht. Die
	# Schlüsselknoten des Passivbaums wirken dort (das mittlere Gear hat Schnellzauber).
	var endgame := LadderRow.build_all(_content)[3]
	var figure := endgame.figure
	var without_talents := PlayerPower.compute(
		ReferenceCharacterCalc.compute_stats(figure, _content),
		CharacterStats.compute_final_stats([], {}, _content),
		_content.dungeon.abilities.fireball,
		_content.character_config,
		_content.dungeon.power,
		[] as Array[MasteryNodeDef],
		ReferenceCharacterCalc.get_passive_nodes(figure, _content),
		ReferenceCharacterCalc.get_staff_loadout(figure, _content)
	)

	assert_eq(endgame.power, without_talents.power)
	assert_lt(endgame.power, ReferenceCharacterCalc.compute_power(figure, _content).power)
