extends DungeonInfoTestCase

# Neu (PRD Balancing-Leiter, Regel 12): Das Regeln-Fenster hat die Seite „Stärke und Stufen“: die
# Spielerstärke, die Dungeon-Stufen mit Beute-Zuschlag, und für die Enzyklopädie jede Boss-Stufe
# mit Affixen, Belohnung und
# Zielstärke und alle Boss-Affixe. Echter Inhalt: Krypta ohne Ende (Wunsch von Daniel vom
# 21.11.2026), Drop-Chancen bis Stufe 10 auf 40 %; Warlock Stufe 1 Ziel 150, Stufe 3 Gepanzert und
# Wütend, +1 Karte in "Gut"; 6 Affixe.


func _sections() -> Array[InfoSection]:
	return _build().get_sections([InfoSection.Category.LADDER] as Array[InfoSection.Category])


## Die Boss-Abschnitte der Enzyklopädie mit dieser höchsten freien Stufe für alle Bosse.
func _boss_sections(highest_tier: int) -> Array[InfoSection]:
	var highest_tiers: Dictionary[String, int] = {}
	for encounter in _game_content.boss_encounters:
		highest_tiers[encounter.boss_id] = highest_tier
	return LadderInfoBuilder.build_bosses(
		_game_content, _game_content.dungeon.info_ui, highest_tiers, "???"
	)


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


func test_the_bosses_have_their_tiers_and_affixes() -> void:
	var sections := _boss_sections(4)

	assert_eq(sections[0].heading, "Boss-Stufen")
	assert_eq(sections[0].lines.size(), 1 + 3 * 4)
	assert_eq(sections[1].heading, "Boss-Affixe")
	assert_eq(sections[1].lines.size(), 6)


func test_later_boss_tiers_and_their_affixes_are_a_secret() -> void:
	var sections := _boss_sections(1)

	assert_eq(_lines(sections[0])[1], "Warlock 1: keine Affixe · Beute wie gewohnt · Ziel 150")
	assert_eq(_lines(sections[0])[2], "Warlock 2: ???")
	for line in _lines(sections[1]):
		assert_eq(line, "???")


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


func test_a_boss_tier_line_names_affixes_reward_and_target() -> void:
	var lines := _lines(_boss_sections(4)[0])

	assert_eq(lines[1], "Warlock 1: keine Affixe · Beute wie gewohnt · Ziel 150")
	assert_string_starts_with(
		lines[3], "Warlock 3: Gepanzert, Wütend · Beute-Karten +1, Beute in Gut · Ziel "
	)


func test_an_affix_line_explains_it() -> void:
	assert_has(_lines(_boss_sections(4)[1]), "🛡 Gepanzert: Boss und Ziele haben 40 % mehr Leben.")


func test_the_page_has_a_label() -> void:
	assert_eq(
		_game_content.dungeon.info_ui.get_category_label(InfoSection.Category.LADDER),
		"Stärke und Stufen"
	)
