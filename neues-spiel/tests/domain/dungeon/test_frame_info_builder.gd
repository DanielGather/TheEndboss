extends GutTest

# Neu, ohne TS-Vorlage (Regel 12, Daniel 23.11.2026): die Seite „Rahmen“ im Regeln-Fenster aus der
# echten Config. Von Hand aus frame_types.tres: ein Wert +25 %, zwei Werte je +15 %, volle Fläche
# und voll umrahmtes Raster je +10 %; 13 Typen, Gewichte 8 x 10 und 5 x 5 (Summe 105), also Leben
# 10 / 105 = 9,5 % und Krit 5 / 105 = 4,8 %.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"


func _lines(section: InfoSection) -> Array[String]:
	var texts: Array[String] = []
	for line in section.lines:
		texts.append(line.text)
	return texts


func test_the_page_has_rules_and_every_type() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent

	var sections := FrameInfoBuilder.build(content)

	assert_eq(sections.size(), 2, "Regeln, Typen")
	for section in sections:
		assert_eq(section.category, InfoSection.Category.FRAMES)
	assert_eq(sections[0].heading, "Rahmen")
	var rules := " ".join(_lines(sections[0]))
	assert_string_contains(rules, "ein Wert +25 %, zwei Werte je +15 %")
	assert_string_contains(rules, "weitere +10 %")
	assert_string_contains(rules, "+10 % auf alle Werte")
	var type_lines := _lines(sections[1])
	assert_eq(type_lines.size(), 14, "Hinweis und 13 Typen")
	assert_eq(type_lines[1], "Leben (9,5 %): Leben +25 %")
	assert_eq(
		sections[1].lines[1].swatch_color,
		content.frame_types.get_type("leben").accent_color,
		"Farbpunkt wie die Umrandung"
	)
	assert_has(type_lines, "Krit (4,8 %): Kritische Trefferchance und Kritischer Schaden +15 %")


func test_the_page_is_called_rahmen() -> void:
	assert_eq(DungeonInfoUiConfig.new().category_labels[InfoSection.Category.FRAMES], "Rahmen")
