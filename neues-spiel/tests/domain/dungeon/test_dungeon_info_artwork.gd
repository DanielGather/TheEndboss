extends DungeonInfoTestCase

# Neu (PRD Crafting-Qualität 7.4 und Regel 12, Etappe 6): Das Regeln-Fenster hat eine eigene Seite
# "Kunstwerk-Effekte": ein Abschnitt mit dem Hinweis (zufälliger Effekt, stapelt nicht, wirkt nur im
# aktiven Inventar) und je Effekt ein Abschnitt mit Name und Erklärung mit den echten Zahlen aus
# der Effekt-Config. Die Seite gehört nicht in den Tooltip.


func _artwork_sections(data: DungeonInfoData) -> Array[InfoSection]:
	return data.get_sections([InfoSection.Category.ARTWORK] as Array[InfoSection.Category])


func test_the_artwork_page_has_a_note_and_one_section_per_effect() -> void:
	var sections := _artwork_sections(_build())

	var headings: Array[String] = []
	for section in sections:
		headings.append(section.heading)
	assert_eq(headings[0], "Kunstwerk-Effekte")
	# PRD Schmiede-Kunstwerke 2: Name mit Chance (6 Effekte zu gleichem Gewicht: je 16,67 %).
	for expected: String in [
		"Zwillingsfeuer", "Glutkern", "Funkenschild", "Krit-Glut", "Phönixfeder", "Schmelzpunkt"
	]:
		assert_has(headings, "%s (16,67 %%)" % expected)


func test_each_effect_is_explained_with_its_real_numbers() -> void:
	var data := _build()

	var twin_fire := _texts_of(data, "Zwillingsfeuer (16,67 %)")

	var expected := _game_content.artwork_effect_pool.get_effect("twin_fire").describe()
	# PRD Kettenblitz/Pulsschlag 4.4 (Etappe 10): Zwillingsfeuer hängt am Geschoss und sagt, womit es
	# nicht wirkt.
	var limit := "Wirkt nicht mit Kettenblitz, Pulsschlag, Glutstrahl, Glutgeister, Runenmine"
	assert_eq(twin_fire, [expected, limit] as Array[String])
	assert_string_contains(expected, "Jeder 3. Feuerball")


func test_the_note_comes_from_the_quality_config() -> void:
	var note := _texts_of(_build(), "Kunstwerk-Effekte")

	assert_eq(note, [_game_content.quality_config.info_effects_hint] as Array[String])


func test_the_page_is_labelled_in_the_navigation() -> void:
	var texts := _game_content.dungeon.info_ui

	assert_eq(texts.get_category_label(InfoSection.Category.ARTWORK), "Kunstwerk-Effekte")


func test_the_tooltip_does_not_show_the_artwork_page() -> void:
	for section in _build().get_sections(DungeonInfoData.TOOLTIP_CATEGORIES):
		assert_ne(section.category, InfoSection.Category.ARTWORK)
