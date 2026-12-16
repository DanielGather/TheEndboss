extends DungeonInfoTestCase

# Neu (PRD Balancing-Leiter, Regel 12): Das Regeln-Fenster hat die Seite „Stärke und Stufen“: die
# Spielerstärke, die Dungeon-Stufen mit Beute-Zuschlag, und für die Enzyklopädie alle Bosse mit
# Zielstärke und Bedingungen (PRD Boss-Bedingungen, Etappe 3). Echter Inhalt: Krypta ohne Ende
# (Wunsch von Daniel vom 21.11.2026), Drop-Chancen bis Stufe 10 auf 40 %.


func _sections() -> Array[InfoSection]:
	return _build().get_sections([InfoSection.Category.LADDER] as Array[InfoSection.Category])


func _lines(section: InfoSection) -> Array[String]:
	var lines: Array[String] = []
	for line in section.lines:
		lines.append(line.text)
	return lines


func test_the_page_has_power_and_dungeons() -> void:
	var sections := _sections()

	assert_eq(sections.size(), 2)
	assert_eq(
		sections.map(func(section: InfoSection) -> String: return section.heading),
		["Deine Stärke", "Dungeon-Stufen"]
	)


func test_every_boss_stands_with_its_target_and_its_conditions() -> void:
	var section := LadderInfoBuilder.build_bosses(_game_content, _game_content.dungeon.info_ui)
	var warlock := _game_content.get_boss_encounter("warlock")

	assert_eq(section.category, InfoSection.Category.BOSS_CONDITIONS)
	assert_eq(section.heading, "Alle Bosse im Vergleich")
	assert_eq(section.lines.size(), 4)
	assert_eq(
		_lines(section)[0],
		(
			"Warlock: Zielstärke %d · Gepanzert, Wütend, Hastig, Seelenkälte, Ungeduldig, Zäh"
			% roundi(warlock.tiers.base_recommended_power)
		)
	)


func test_the_crypt_says_its_tiers_never_end_and_names_its_loot_bonus() -> void:
	# Die Seite liest die Dungeons der Inhalte (die echte Krypta mit Zuschlag, ohne Obergrenze).
	var crypt := _game_content.dungeon.get_first_dungeon()

	assert_eq(
		_texts_of(_build(), "Dungeon-Stufen")[0],
		(
			"%s: Stufen ohne Ende, jede schwerer als die vorige; Drop-Chancen steigen bis Stufe %d auf %d %%"
			% [
				crypt.display_name,
				crypt.drop_chance_max_tier,
				roundi(crypt.drop_chance_max_percent)
			]
		)
	)


func test_a_dungeon_with_an_upper_limit_names_its_tier_count() -> void:
	var limited := _game_content.dungeon.get_first_dungeon().duplicate() as DungeonDef
	limited.max_tier = 4
	_game_content.dungeon.dungeons = [limited] as Array[DungeonDef]

	var sections := LadderInfoBuilder.build(_game_content, _game_content.dungeon.info_ui)

	assert_string_starts_with(sections[1].lines[0].text, "%s: 4 Stufen" % limited.display_name)


func test_the_page_has_a_label() -> void:
	assert_eq(
		_game_content.dungeon.info_ui.get_category_label(InfoSection.Category.LADDER),
		"Stärke und Stufen"
	)
