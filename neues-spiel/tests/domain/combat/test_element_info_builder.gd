extends DungeonInfoTestCase

# Neu (PRD Elemente und Zustände 9, Etappe 8): Die Seite „Elemente und Zustände“ im Regeln-Fenster
# und in der Enzyklopädie, mit den Zahlen aus der `StatusEffectConfig`, der Gegner-Skalierung und
# den Elite-Werten; Schwäche und Resistenz auf den Karten der Gegner (Werte der Stufe), der
# Elite-Faktor auf der Seite „Elite-Gegner“, der Zuschlag je Stufe auf „Stärke und Stufen“. Die
# erwarteten Zahlen sind aus den Configs nachgerechnet: Brand 3000 ms, 5 %/s, Takt 500 ms; Kälte
# 100 / 250 = 40 % des Lebens, 40 % langsamer, nach 1000 ms, 100 / 25 = 4 s; Einfrieren 1500 ms,
# Elite × 0,5, Sperre 4000 ms; Schock 4000 ms, +25 %; Frostleiste 100 / 1200 ≈ 8 %, spröde 5000 ms,
# +20 %, Sperre 5000 ms; Resistenz ab Stufe 5, +5 je Stufe, Elite × 2, höchstens 75 %.

const ELEMENTS_PAGE: Array[InfoSection.Category] = [InfoSection.Category.ELEMENTS]


func _page_text(data: DungeonInfoData) -> String:
	return "\n".join(_texts_in(data, InfoSection.Category.ELEMENTS))


func test_the_page_is_in_the_rules_window_and_has_its_own_label() -> void:
	var data := _build(1)

	assert_has(data.get_categories(), InfoSection.Category.ELEMENTS)
	assert_has(data.for_rules_window().get_categories(), InfoSection.Category.ELEMENTS)
	assert_eq(
		_game_content.dungeon.info_ui.get_category_label(InfoSection.Category.ELEMENTS),
		"Elemente und Zustände"
	)


func test_the_page_has_elements_resistances_three_conditions_and_bosses() -> void:
	var headings: Array[String] = []
	for section in _build(1).get_sections(ELEMENTS_PAGE):
		headings.append(section.heading)

	assert_eq(
		headings,
		(
			[
				"Elemente",
				"Schwächen und Resistenzen",
				"Brand (Feuer)",
				"Unterkühlung und Einfrieren (Frost)",
				"Schock (Blitz)",
				"Zustände gegen Bosse",
			]
			as Array[String]
		)
	)


func test_each_element_has_a_line_in_its_accent_color() -> void:
	var section := _build(1).find_section("Elemente")
	var elements := _game_content.element_config

	assert_eq(section.lines.size(), 4, "Einleitung und drei Elemente")
	for index in 3:
		var element_def := elements.elements[index]
		assert_string_starts_with(section.lines[index + 1].text, element_def.display_name + ": ")
		assert_eq(section.lines[index + 1].swatch_color, element_def.accent_color)


func test_the_condition_headings_carry_the_color_of_their_element() -> void:
	var data := _build(1)
	var elements := _game_content.element_config

	for pair: Array in [
		["Brand (Feuer)", Element.Kind.FIRE],
		["Unterkühlung und Einfrieren (Frost)", Element.Kind.FROST],
		["Schock (Blitz)", Element.Kind.LIGHTNING],
	]:
		var section := data.find_section(pair[0])
		assert_true(section.has_heading_color, pair[0])
		assert_eq(section.heading_color, elements.get_element(pair[1]).accent_color, pair[0])


func test_the_conditions_carry_the_numbers_of_the_status_config() -> void:
	var text := _page_text(_build(1))

	for fragment: String in [
		"setzt den Gegner 3 s in Brand",
		"jede Sekunde 5 % des Treffers",
		"alle 0,5 s ein Takt",
		"40 % seines Lebens als Frostschaden",
		"bis zu 40 % langsamer",
		"Nach 1 s ohne Frost-Treffer",
		"volle in 4 s",
		"friert er 1,5 s ein (Elite 0,75 s)",
		"4 s lang keine Kälte",
		"schocken den Gegner 4 s lang",
		"machen 25 % mehr Schaden",
		"rund 8 % seines Lebens",
		"5 s lang spröde",
		"nimmt 20 % mehr Schaden",
		"5 s gesperrt",
	]:
		assert_string_contains(text, fragment)


func test_a_changed_config_value_changes_the_page() -> void:
	var status := _game_content.dungeon.status_effects.duplicate() as StatusEffectConfig
	status.burn_base_damage_per_s_percent = 7.0
	status.shock_crit_damage_bonus_percent = 40.0
	_game_content.dungeon.status_effects = status

	var text := _page_text(_build(1))

	assert_string_contains(text, "jede Sekunde 7 % des Treffers")
	assert_string_contains(text, "machen 40 % mehr Schaden")


func test_the_resistance_rules_name_tier_elite_cap_and_the_order_of_factors() -> void:
	var lines := _texts_of(_build(1), "Schwächen und Resistenzen")

	assert_eq(lines.size(), 4)
	assert_string_contains(lines[1], "Ab Dungeon-Stufe 5 steigt jede Resistenz um 5 Prozentpunkte")
	assert_string_contains(lines[1], "die 2-fache Resistenz")
	assert_string_contains(lines[1], "höchstens 75 %")
	assert_string_contains(lines[3], "Element × Schock-Zuschlag")


func test_the_markers_on_the_page_are_those_of_the_damage_numbers() -> void:
	var numbers := load("res://src/config/damage_number_config.tres") as DamageNumberConfig
	var marker_line := _texts_of(_build(1), "Schwächen und Resistenzen")[2]

	assert_string_contains(marker_line, numbers.weakness_marker)
	assert_string_contains(marker_line, numbers.resistance_marker)


func test_without_element_config_there_is_no_page_and_no_resistance_line() -> void:
	_game_content.element_config = null

	var data := _build(1)

	assert_does_not_have(data.get_categories(), InfoSection.Category.ELEMENTS)
	assert_false(_any_contains(_texts_of(data, "Skelett"), "Resistenz"))


# Gegner, Elite, Stufen


func test_an_enemy_card_names_weakness_and_resistance_with_the_element_color() -> void:
	var skeleton := _build(1).find_section("Skelett")
	var elements := _game_content.element_config
	var frost_line: InfoLine = null
	var lightning_line: InfoLine = null
	for line in skeleton.lines:
		if line.text == "Resistenz gegen Frost: 25 % weniger Schaden":
			frost_line = line
		if line.text == "Schwäche gegen Blitz: 25 % mehr Schaden":
			lightning_line = line

	assert_not_null(frost_line, str(_texts_of(_build(1), "Skelett")))
	assert_not_null(lightning_line)
	assert_eq(frost_line.tone, InfoLine.Tone.WORSE)
	assert_eq(lightning_line.tone, InfoLine.Tone.BETTER)
	assert_eq(frost_line.swatch_color, elements.get_element(Element.Kind.FROST).accent_color)
	assert_false(_any_contains(_texts_of(_build(1), "Skelett"), "Feuer"), "Feuer ist 0")


func test_the_resistance_on_the_card_grows_with_the_tier_and_weaknesses_do_not() -> void:
	# Stufe 12: 25 + (12 - 5 + 1) × 5 = 65; Stufe 14: 25 + 50 = 75 (Obergrenze); Stufe 4: 25.
	assert_has(_texts_of(_build(12), "Skelett"), "Resistenz gegen Frost: 65 % weniger Schaden")
	assert_has(_texts_of(_build(16), "Skelett"), "Resistenz gegen Frost: 75 % weniger Schaden")
	assert_has(_texts_of(_build(4), "Skelett"), "Resistenz gegen Frost: 25 % weniger Schaden")
	assert_has(_texts_of(_build(12), "Skelett"), "Schwäche gegen Blitz: 25 % mehr Schaden")


func test_an_enemy_without_values_says_so() -> void:
	var resistances := ElementResistances.create(0.0, 0.0, 0.0)

	var lines := ElementInfoBuilder.describe_enemy(resistances, _game_content.element_config)
	var none := ElementInfoBuilder.describe_enemy(null, _game_content.element_config)

	assert_eq(lines.size(), 1)
	assert_eq(lines[0].text, "Keine Schwäche, keine Resistenz")
	assert_eq(none[0].text, "Keine Schwäche, keine Resistenz")


func test_the_elite_page_names_the_resistance_factor_and_the_cap() -> void:
	var elites := _texts_in(_build(1), InfoSection.Category.ELITES)

	assert_has(elites, "Resistenzen: 2-fach (Schwächen bleiben), höchstens 75 %")


func test_the_ladder_page_names_the_growth_per_tier() -> void:
	assert_has(
		_texts_of(_build(1), "Dungeon-Stufen"),
		(
			"Ab Dungeon-Stufe 5 steigt jede Resistenz der Gegner um 5 Prozentpunkte je Stufe, "
			+ "höchstens auf 75 %."
		)
	)


# Begriffe, Runen, Enzyklopädie


func test_the_new_terms_have_an_i_with_what_they_affect() -> void:
	var section := _build(1).find_section("Begriffe")
	var terms: Array[String] = []
	for line in section.lines:
		terms.append(line.text.get_slice(":", 0))
		assert_string_contains(line.tooltip, "Betrifft: ", line.text)

	for term: String in [
		"Element",
		"Schwäche",
		"Resistenz",
		"Brand",
		"Unterkühlung",
		"Einfrieren",
		"Frostleiste",
		"Spröde",
		"Schock",
		"Wirkungsbereich",
		"Zustandsstärke",
	]:
		assert_has(terms, term)


func test_the_rune_page_says_only_the_front_conversion_rune_works() -> void:
	var rules := _texts_of(_build(1), "Stäbe und Runen")

	assert_true(_any_contains(rules, "nur die vordere"), str(rules))


func test_the_encyclopedia_has_the_page_in_the_abilities_chapter() -> void:
	var config := (
		load("res://src/config/encyclopedia/encyclopedia_config.tres") as EncyclopediaConfig
	)

	var chapter := config.find_chapter(InfoSection.Category.ELEMENTS)

	assert_not_null(chapter)
	assert_eq(chapter.title, "Fähigkeiten")


func test_the_texts_are_valid_and_a_missing_placeholder_is_reported() -> void:
	assert_eq(_game_content.element_config.info.validate(), [] as Array[String])
	var broken := ElementInfoConfig.new()
	broken.burn_format = "Brennt lange"

	assert_string_contains(" ".join(broken.validate()), "burn_format")
	var elements := ElementConfig.new()
	assert_has(elements.validate(), "info fehlt.")


func test_the_encyclopedia_mask_of_unfound_runes_leaves_the_new_texts_readable() -> void:
	# Noch nicht gefundene Runen (Frostwechsel, Blitzwechsel …) verdeckt die Enzyklopädie überall mit
	# „???“; die neuen Texte nennen deshalb nur „Wechsel-Runen“.
	var hidden: Array[String] = ["Frostwechsel", "Blitzwechsel"]
	assert_true(
		FoundItems.get_hidden_names(SaveData.create_new(_game_content), _game_content).has(
			hidden[0]
		)
	)
	var masked := InfoMask.apply(_build(1), hidden, "???")

	for category: InfoSection.Category in [
		InfoSection.Category.ELEMENTS, InfoSection.Category.TERMS
	]:
		for section in masked.get_sections([category] as Array[InfoSection.Category]):
			for line in section.lines:
				assert_false(line.text.contains("???"), line.text)
				assert_false(line.tooltip.contains("???"), line.tooltip)
	assert_false(_any_contains(_texts_of(masked, "Stäbe und Runen"), "???"))


func test_the_ghouls_of_the_graveyard_show_their_weakness_and_resistance() -> void:
	_dungeon = _game_content.dungeon.get_dungeon("graveyard").duplicate() as DungeonDef
	_dungeon.drop_chance_max_percent = 0.0
	var data := _build(1)

	var ghoul := _texts_of(data, "Ghul")
	assert_has(ghoul, "Schwäche gegen Feuer: 25 % mehr Schaden")
	assert_has(ghoul, "Resistenz gegen Blitz: 25 % weniger Schaden")
	var plague := _texts_of(data, "Seuchen-Ghul")
	assert_has(plague, "Schwäche gegen Feuer: 25 % mehr Schaden")
	assert_has(plague, "Resistenz gegen Frost: 25 % weniger Schaden")
