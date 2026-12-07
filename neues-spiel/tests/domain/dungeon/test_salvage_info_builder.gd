extends GutTest

# Neu, ohne TS-Vorlage (Regel 12, PRD Einschmelzen 5): die Seite „Einschmelzen“ im Regeln-Fenster
# aus der echten Config (20 % Barren; Essenz je Durchschnitts-Tier, Item-Umbau Teil 2).

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"


func _lines(section: InfoSection) -> Array[String]:
	var texts: Array[String] = []
	for line in section.lines:
		texts.append(line.text)
	return texts


func test_the_page_explains_the_shares_and_the_essences() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent

	var sections := SalvageInfoBuilder.build(content)

	assert_eq(sections.size(), 2)
	for section in sections:
		assert_eq(section.category, InfoSection.Category.SALVAGE)
	assert_eq(sections[0].heading, "Einschmelzen")
	# Etappe 11: Nur Rahmen haben noch ein Rezept; Ausrüstung, Schmuck und Stäbe fallen.
	assert_string_contains(_lines(sections[0])[0], "Rahmen geben 20 % der Barren ihres Rezepts")
	assert_string_contains(_lines(sections[0])[1], "Ausrüstung, Schmuck und Stäbe")
	assert_string_contains(_lines(sections[0])[1], "im Durchschnitt")
	var essence_lines := _lines(sections[1])
	assert_eq(
		essence_lines,
		(
			[
				"T1: Glorreiche Essenz",
				"T2: Überragende Essenz",
				"T3: Prächtige Essenz",
				"T4: Große Essenz",
				"T5: Mittlere Essenz",
				"T6: Kleine Essenz",
				"Stäbe und Rahmen: Kleine Essenz",
			]
			as Array[String]
		)
	)


func test_without_salvage_config_there_is_no_page() -> void:
	var content := ContentFixture.build_content()
	content.salvage_config = null

	assert_eq(SalvageInfoBuilder.build(content).size(), 0)


func test_the_rules_window_has_a_page_for_it() -> void:
	var labels := DungeonInfoUiConfig.new().category_labels

	assert_eq(labels[InfoSection.Category.SALVAGE], "Einschmelzen")
