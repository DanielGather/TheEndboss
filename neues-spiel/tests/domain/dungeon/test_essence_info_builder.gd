extends GutTest

# Neu, ohne TS-Vorlage (Regel 12, PRD Essenzen 7): die Seite „Essenzen“ im Regeln-Fenster aus der
# echten Config: Regeln und eine Karte je Stufe (wozu sie dient, ihr Tier-Fenster beim Neu würfeln
# – Item-Umbau Teil 2, Etappe 7: Klein T6, Glorreich T2 bis T1 aus `essence_config.tres` –, wozu
# zwei werden).

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"


func _lines(section: InfoSection) -> Array[String]:
	var texts: Array[String] = []
	for line in section.lines:
		texts.append(line.text)
	return texts


func test_the_page_has_rules_and_six_tiers() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent

	var sections := EssenceInfoBuilder.build(content)

	assert_eq(sections.size(), 7, "Regeln und sechs Stufen")
	for section in sections:
		assert_eq(section.category, InfoSection.Category.ESSENCES)
	assert_eq(sections[0].heading, "Essenzen")
	assert_eq(sections[1].heading, "Kleine Essenz")
	assert_eq(
		_lines(sections[1]),
		[
			(
				"Zum Umschmieden von Ausrüstung in der Schmiede: Die Essenz bestimmt das Tier der"
				+ " neuen Affixe."
			),
			"Tier-Fenster beim Neu würfeln: T6",
			"Zwei werden zu: Mittlere Essenz",
		]
	)
	assert_eq(sections[6].heading, "Glorreiche Essenz")
	assert_eq(
		_lines(sections[6]),
		[
			(
				"Zum Umschmieden von Ausrüstung in der Schmiede: Die Essenz bestimmt das Tier der"
				+ " neuen Affixe."
			),
			"Tier-Fenster beim Neu würfeln: T2 bis T1",
		],
		"die höchste Stufe wird zu nichts mehr und bleibt trotzdem nicht leer"
	)


func test_nothing_on_the_page_speaks_of_the_removed_forge_effects() -> void:
	var sections := EssenceInfoBuilder.build(load(GAME_CONTENT_PATH) as GameContent)

	for section in sections:
		for line in _lines(section):
			for removed_word: String in ["Veredel", "Extra-Sockel", "Qualität: +", "Zusatzfeld"]:
				assert_false(line.contains(removed_word), line)


func test_without_essence_config_there_is_no_page() -> void:
	var content := ContentFixture.build_content()
	content.essence_config = null

	assert_eq(EssenceInfoBuilder.build(content).size(), 0)


func test_the_rules_window_has_a_page_for_it() -> void:
	assert_eq(DungeonInfoUiConfig.new().category_labels[InfoSection.Category.ESSENCES], "Essenzen")
