extends DungeonInfoTestCase

# Neu (PRD Barriere/Schwarzglut/Verderben 7, Etappe 10): Die Seite „Schwarzglut und Verderben“ im
# Regeln-Fenster und in der Enzyklopädie (`CorruptionInfoBuilder`, Texte in der
# `CorruptionInfoConfig`), der Abschnitt „Barriere“ auf den Seiten der Begriffe und der
# Charakterwerte, die neuen Begriffe mit „i“ und die Stufen 4 bis 6 auf der Runen-Seite. Erwartete
# Zahlen aus den Configs nachgerechnet: Boss-Sieg ab Stufe 3 eine, ab Stufe 4 zwei
# (black_ember_config.tres), Archivar eine, Elite 1 %, Goblin 10 %, Zerlegen ab Stufe 3 zu 1;
# Ausgänge 40/15/10/25/10 von 100; Boni 60 % auf 9 und 40 % auf 6: je Bonus
# 40 % × 60 % / 9 = 40 % × 40 % / 6 ≈ 2,7 %; Stufen 3/4/6; Rechenbeispiel
# 4 + 1 Lehrmeister + 1 Leitrune = 6; Gold-Kugel 3 Gold + 1 je Stufe;
# Barriere nach 4000 ms mit 25 % je Sekunde, also in 4 s voll; Rahmen-Typ „Schutz“ +5 je Feld.

const PAGE: Array[InfoSection.Category] = [InfoSection.Category.CORRUPTION]


func _page_text(data: DungeonInfoData) -> String:
	return "\n".join(_texts_in(data, InfoSection.Category.CORRUPTION))


func _corruption() -> RuneCorruptionConfig:
	return _game_content.runes.corruption


func test_the_page_is_in_the_rules_window_and_has_its_own_label() -> void:
	var data := _build(1)

	assert_has(data.get_categories(), InfoSection.Category.CORRUPTION)
	assert_has(data.for_rules_window().get_categories(), InfoSection.Category.CORRUPTION)
	assert_eq(
		_game_content.dungeon.info_ui.get_category_label(InfoSection.Category.CORRUPTION),
		"Schwarzglut und Verderben"
	)


func test_the_page_has_its_sections_in_order_with_one_section_per_bonus() -> void:
	var headings: Array[String] = []
	for section in _build(1).get_sections(PAGE):
		headings.append(section.heading)

	var expected: Array[String] = ["Schwarzglut", "Rune zerlegen", "Verderben", "Zusatzboni"]
	for bonus in _corruption().bonuses:
		expected.append(bonus.display_name)
	expected.append_array(["Runenstufen über 3", "Gold-Kugeln"] as Array[String])
	assert_eq(headings, expected)
	assert_eq(_corruption().bonuses.size(), 15)


func test_the_sources_of_black_ember_carry_the_numbers_of_the_config() -> void:
	var lines := _texts_of(_build(1), "Schwarzglut")

	assert_string_starts_with(lines[0], "Glut, die nicht wärmt, sondern frisst.")
	assert_has(
		lines,
		"Boss-Sieg ab 2 Bedingungen: 1, ab 3 Bedingungen: 2. Der Archivar gibt immer 1 je Sieg."
	)
	assert_true(
		_any_contains(lines, "jeder erlegte Elite mit 1 % Chance, der Schatz-Goblin mit 10 %"),
		str(lines)
	)


func test_dismantling_names_level_and_yield() -> void:
	var lines := _texts_of(_build(1), "Rune zerlegen")

	assert_true(_any_contains(lines, "ab Stufe 3 aus dem Lager zu 1 Schwarzglut"), str(lines))
	assert_true(_any_contains(lines, "Auch verderbte Runen"), str(lines))


func test_the_five_outcomes_stand_with_their_chances() -> void:
	var lines := _texts_of(_build(1), "Verderben")

	assert_true(_any_contains(lines, "und 1 Schwarzglut ein"), str(lines))
	for expected: String in [
		"Zusatzbonus (40 %): ",
		"Überladen (15 %): Stufe +1, auch von Stufe 3 auf 4.",
		"Umformung (10 %): ",
		"Nichts (25 %): ",
		"Zerbricht (10 %): Die Rune ist weg, die Schwarzglut auch.",
	]:
		assert_true(_any_contains(lines, expected), expected)


func test_changed_weights_change_the_chances_on_the_page() -> void:
	var corruption := _corruption().duplicate() as RuneCorruptionConfig
	corruption.bonus_weight = 60
	_game_content.runes = _game_content.runes.duplicate() as RuneCatalog
	_game_content.runes.corruption = corruption

	var lines := _texts_of(_build(1), "Verderben")

	# 60 + 15 + 10 + 25 + 10 = 120: Zusatzbonus 50 %, Überladen 12,5 %.
	assert_true(_any_contains(lines, "Zusatzbonus (50 %)"), str(lines))
	assert_true(_any_contains(lines, "Überladen (12,5 %)"), str(lines))


func test_the_bonus_rule_names_the_groups_and_the_chance_of_one_bonus() -> void:
	var lines := _texts_of(_build(1), "Zusatzboni")

	assert_true(_any_contains(lines, "Gewöhnliche Boni (9) teilen sich 60 %"), str(lines))
	assert_true(_any_contains(lines, "zweischneidige mit Vorteil und Preis (6) 40 %"), str(lines))
	assert_true(_any_contains(lines, "gewöhnlicher Bonus mit rund 2,7 %"), str(lines))
	assert_true(_any_contains(lines, "zweischneidiger mit rund 2,7 %"), str(lines))


func test_each_bonus_has_its_group_its_numbers_and_its_color() -> void:
	var data := _build(1)

	for bonus in _corruption().bonuses:
		var section := data.find_section(bonus.display_name)
		assert_not_null(section, bonus.display_name)
		assert_eq(section.category, InfoSection.Category.CORRUPTION)
		assert_true(section.has_heading_color, bonus.display_name)
		assert_eq(section.heading_color, bonus.accent_color, bonus.display_name)
		var kind := "Zweischneidig: " if bonus.is_double_edged else "Gewöhnlich: "
		assert_eq(section.lines[0].text, kind + bonus.describe(), bonus.display_name)
		assert_false(section.lines[0].text.contains("{"), bonus.display_name)
	assert_has(
		_texts_of(data, "Gefräßig"),
		(
			"Zweischneidig: Sie belegt 2 Plätze (ihren und den rechts daneben) und wirkt wie "
			+ "2 Kopien (Wirkung und Preis doppelt)."
		)
	)
	assert_has(
		_texts_of(data, "Elementgeprägt"), "Gewürfelt wird eines davon: Feuer, Frost, Blitz."
	)


func test_the_levels_above_three_explain_the_rule_with_an_example() -> void:
	var lines := _texts_of(_build(1), "Runenstufen über 3")

	assert_true(_any_contains(lines, "Als Item gibt es höchstens Stufe 4"), str(lines))
	assert_true(_any_contains(lines, "Werte gibt es bis Stufe 6"), str(lines))
	assert_true(_any_contains(lines, "Stufe 4 + 1 Lehrmeister + 1 Leitrune = Stufe 6"), str(lines))


func test_the_gold_orbs_name_their_worth() -> void:
	var lines := _texts_of(_build(1), "Gold-Kugeln")

	assert_true(
		_any_contains(lines, "Jede ist 3 Gold wert, auf jeder höheren Dungeon-Stufe 1 mehr"),
		str(lines)
	)


func test_the_barrier_has_a_section_on_the_terms_page_with_its_numbers() -> void:
	var data := _build(1)
	var barrier: InfoSection = null
	for section in data.get_sections([InfoSection.Category.TERMS] as Array[InfoSection.Category]):
		if section.heading == "Barriere":
			barrier = section
	assert_not_null(barrier)
	var lines: Array[String] = []
	for line in barrier.lines:
		lines.append(line.text)

	assert_true(
		_any_contains(
			lines,
			"Nach 4 s ohne Treffer lädt sie 25 % der vollen Barriere je Sekunde (in 4 s voll)"
		),
		str(lines)
	)
	assert_true(_any_contains(lines, "+5 Barriere je belegtes Feld"), str(lines))
	# Seit dem PRD Berufungen und Passivbaum (Etappe 9) auch die Quellen aus Baum und Berufung.
	for source: String in ["Schutzwall", "Schutzschicht", "Geisterhaut", "Blutschild", "Überfluss"]:
		assert_true(_any_contains(lines, source), source)
	# Seit PRD Zauber2 Etappe 6 auch die des Frostwebers.
	for source: String in ["Frostmantel", "Eispanzer"]:
		assert_true(_any_contains(lines, source), source)
	assert_true(barrier.has_heading_color)
	assert_eq(barrier.heading_color, _corruption().info.barrier.accent_color)


func test_the_barrier_stands_on_the_character_page_of_the_encyclopedia() -> void:
	var texts := load("res://src/config/encyclopedia/encyclopedia_info_config.tres")
	var sections := EncyclopediaInfoBuilder.build(
		_game_content, texts as EncyclopediaInfoConfig, {} as Dictionary[StringName, String]
	)

	var found := false
	for section in sections:
		if section.heading == "Barriere":
			found = section.category == InfoSection.Category.CHARACTER_STATS
	assert_true(found)


func test_the_new_terms_have_an_i_with_what_they_affect() -> void:
	var section := _build(1).find_section("Begriffe")
	var terms: Array[String] = []
	for line in section.lines:
		terms.append(line.text.get_slice(":", 0))
		assert_string_contains(line.tooltip, "Betrifft: ", line.text)

	for term: String in [
		"Barriere", "Schwarzglut", "Verderbt", "Überladen", "Wirkende Stufe", "Leitrune"
	]:
		assert_has(terms, term)


func test_the_rune_page_lists_the_levels_four_to_six() -> void:
	var lines := _texts_of(_build(1), "Schwere Glut")

	var marker := "(über Verderben und Zuschläge): "
	assert_has(lines, "Stufe 4 " + marker + "+75 % Schaden · Preis: +30 % Abklingzeit")
	assert_has(lines, "Stufe 6 " + marker + "+105 % Schaden · Preis: +40 % Abklingzeit")


func test_the_encyclopedia_has_the_page_in_the_runes_chapter() -> void:
	var config := (
		load("res://src/config/encyclopedia/encyclopedia_config.tres") as EncyclopediaConfig
	)

	var chapter := config.find_chapter(InfoSection.Category.CORRUPTION)

	assert_not_null(chapter)
	assert_eq(chapter.title, "Stäbe und Runen")


func test_the_texts_are_valid_and_a_missing_placeholder_is_reported() -> void:
	assert_eq(_corruption().info.validate(), [] as Array[String])
	var broken := CorruptionInfoConfig.new()
	broken.dismantle_format = "Zerlegen geht"
	broken.outcome_texts = [] as Array[String]

	var problems := " ".join(broken.validate())
	assert_string_contains(problems, "dismantle_format")
	assert_string_contains(problems, "outcome_texts")
	assert_string_contains(problems, "barrier fehlt")
	var corruption := _corruption().duplicate() as RuneCorruptionConfig
	corruption.info = null
	assert_has(corruption.validate(_game_content.runes), "info fehlt.")


func test_without_info_texts_there_is_no_page() -> void:
	var corruption := _corruption().duplicate() as RuneCorruptionConfig
	corruption.info = null
	_game_content.runes = _game_content.runes.duplicate() as RuneCatalog
	_game_content.runes.corruption = corruption

	assert_does_not_have(_build(1).get_categories(), InfoSection.Category.CORRUPTION)


func test_unfound_bonuses_are_closed_and_the_rest_of_the_page_stays_readable() -> void:
	var save_data := SaveData.create_new(_game_content)
	var hidden_bonuses := FoundItems.get_hidden_corruption_bonus_names(save_data, _game_content)
	assert_eq(hidden_bonuses.size(), 15)

	var masked := InfoMask.apply(
		_build(1), FoundItems.get_hidden_names(save_data, _game_content), "???", hidden_bonuses
	)

	assert_null(masked.find_section("Leitrune"), "geschlossen, Überschrift „???“")
	for heading: String in [
		"Schwarzglut",
		"Rune zerlegen",
		"Verderben",
		"Zusatzboni",
		"Runenstufen über 3",
		"Gold-Kugeln",
		"Barriere"
	]:
		var section := masked.find_section(heading)
		assert_not_null(section, heading)
		for line in section.lines:
			assert_false(line.text.contains("???"), line.text)
			assert_false(line.tooltip.contains("???"), line.tooltip)
	var new_terms: Array[String] = [
		"Barriere", "Schwarzglut", "Verderbt", "Überladen", "Wirkende Stufe", "Leitrune"
	]
	for line in masked.find_section("Begriffe").lines:
		if new_terms.has(line.text.get_slice(":", 0)):
			assert_false(line.text.contains("???"), line.text)
			assert_false(line.tooltip.contains("???"), line.tooltip)
