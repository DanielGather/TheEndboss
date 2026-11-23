extends GutTest

# Neu, ohne TS-Vorlage (Regel 12, PRD Essenzen 7): die Seite „Essenzen“ im Regeln-Fenster aus der
# echten Config: Regeln, eine Karte je Stufe, Begriffe mit Tooltip.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"


func _lines(section: InfoSection) -> Array[String]:
	var texts: Array[String] = []
	for line in section.lines:
		texts.append(line.text)
	return texts


func test_the_page_has_rules_six_tiers_and_terms() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent

	var sections := EssenceInfoBuilder.build(content)

	assert_eq(sections.size(), 8, "Regeln, sechs Stufen, Begriffe")
	for section in sections:
		assert_eq(section.category, InfoSection.Category.ESSENCES)
	assert_eq(sections[0].heading, "Essenzen")
	assert_true(" ".join(_lines(sections[0])).contains("höchstens 4 Sockel"))
	assert_eq(sections[1].heading, "Kleine Essenz")
	assert_eq(_lines(sections[1]), ["Qualität: +5 % Erlesen", "Zwei werden zu: Mittlere Essenz"])
	var glorious := _lines(sections[6])
	assert_eq(sections[6].heading, "Glorreiche Essenz")
	assert_has(glorious, "Qualität: +15 % Meisterwerk")
	assert_has(glorious, "Qualität: +1 % Kunstwerk")
	assert_has(glorious, "Extra-Sockel +2: Chance 25 %")
	assert_false(" ".join(glorious).contains("Zwei werden zu"), "die höchste Stufe")


func test_the_terms_have_tooltips() -> void:
	var terms := EssenceInfoBuilder.build(load(GAME_CONTENT_PATH) as GameContent)[7]

	assert_eq(_lines(terms), ["Veredelt", "Extra-Sockel"])
	for line in terms.lines:
		assert_false(line.tooltip.is_empty(), line.text)


func test_without_essence_config_there_is_no_page() -> void:
	var content := ContentFixture.build_content()
	content.essence_config = null

	assert_eq(EssenceInfoBuilder.build(content).size(), 0)


func test_the_rules_window_has_a_page_for_it() -> void:
	assert_eq(DungeonInfoUiConfig.new().category_labels[InfoSection.Category.ESSENCES], "Essenzen")
