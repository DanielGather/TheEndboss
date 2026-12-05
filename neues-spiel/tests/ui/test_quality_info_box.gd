extends GutTest

# Neu, ohne TS-Vorlage (PRD Crafting-Qualität 7.1, Etappe 5): Die Infobox des Juweliers zeigt die
# Qualitätsstufen mit Bonus und den aktuellen Chancen des gewählten Rezepts, den Mitleids-Stand und
# alle sechs Kunstwerk-Effekte mit ihren echten Zahlen. Erwartet aus der Config nachgerechnet:
# Gut 25 %, Erlesen 10 %, Meisterwerk 3 %, Kunstwerk 0,1 % beim Abstand 0; Normal ist der Rest
# (100 - 38,1 = 61,9 %). Bei Abstand 10: 30 / 15 / 5 / 0,1 %, Normal 49,9 %.

const QualityInfoBoxScene = preload("res://src/ui/quality_info_box.tscn")

var _game_content: GameContent


func before_all() -> void:
	_game_content = load("res://src/config/game_content.tres") as GameContent


func _build_box() -> QualityInfoBox:
	return add_child_autofree(QualityInfoBoxScene.instantiate()) as QualityInfoBox


func test_each_tier_row_shows_name_bonus_and_chance_of_the_recipe() -> void:
	var box := _build_box()

	box.show_info(_game_content, 1, 1, 0)

	assert_eq(
		box.get_tier_rows(),
		(
			[
				["Normal", "+0 %", "61,9 %"],
				["Gut", "+5 %", "25 %"],
				["Erlesen", "+10 %", "10 %"],
				["Meisterwerk", "+20 %", "3 %"],
				["Kunstwerk", "+30 %", "0,1 %"],
			]
			as Array[Array]
		)
	)


func test_the_chances_grow_with_the_skill_level() -> void:
	var box := _build_box()

	box.show_info(_game_content, 11, 1, 0)

	assert_eq(box.get_tier_rows()[0] as Array, ["Normal", "+0 %", "49,9 %"])
	assert_eq((box.get_tier_rows()[3] as Array)[2], "5 %")


func test_without_a_quality_recipe_the_rows_have_no_chance() -> void:
	var box := _build_box()

	box.show_info(_game_content, 1, QualityInfoBox.NO_RECIPE, 0)

	assert_eq((box.get_tier_rows()[3] as Array).size(), 2)
	assert_eq((box.get_tier_rows()[3] as Array)[1], "+20 %")


func test_the_level_hint_names_the_levels_to_the_maximum() -> void:
	var box := _build_box()

	box.show_info(_game_content, 1, 1, 0)

	assert_string_contains(box.get_hint_texts()[0], "voll bei +10")


func test_the_pity_line_counts_down() -> void:
	var box := _build_box()

	box.show_info(_game_content, 1, 1, 12)

	assert_has(box.get_hint_texts(), "Garantiert Meisterwerk in 18 Herstellungen.")


func test_the_last_craft_before_the_pity_is_singular() -> void:
	var box := _build_box()

	box.show_info(_game_content, 1, 1, 29)

	assert_has(box.get_hint_texts(), "Garantiert Meisterwerk in 1 Herstellung.")


func test_without_pity_there_is_no_pity_line() -> void:
	var config := _game_content.quality_config.duplicate() as QualityConfig
	config.pity_enabled = false
	var content := _game_content.duplicate() as GameContent
	content.quality_config = config
	var box := _build_box()

	box.show_info(content, 1, 1, 0)

	for hint_text in box.get_hint_texts():
		assert_false(hint_text.begins_with("Garantiert"))


func test_all_six_effects_are_listed_with_their_real_numbers() -> void:
	var box := _build_box()

	box.show_info(_game_content, 1, 1, 0)

	var effects := box.get_effect_entries()
	assert_eq(effects.size(), 6)
	var twin_fire := effects.filter(
		func(entry: Array) -> bool: return entry[0] == "Zwillingsfeuer (16,67 %)"
	)
	assert_eq(twin_fire.size(), 1)
	assert_string_contains((twin_fire[0] as Array)[1], "Jeder 3. Feuerball")


func test_the_effect_note_explains_random_stacking_and_scope() -> void:
	var box := _build_box()

	box.show_info(_game_content, 1, 1, 0)

	assert_has(
		box.get_hint_texts(),
		(
			"Ein Kunstwerk bekommt einen zufälligen Effekt. Gleiche Effekte wirken nur einmal. "
			+ "Wirkt nur im aktiven Inventar, in Dungeon und Boss-Kampf."
		)
	)


# Neu (Daniel 23.11.2026): Beim Juwelier erklärt das "i" auch die Rahmen-Typen. Von Hand aus
# frame_types.tres: 8 Typen mit einem Wert (Gewicht 10), 5 mit zwei Werten (Gewicht 5), seit PRD
# Elemente und Zustände (Etappe 5) Weite und Nachwirkung und seit PRD Barriere (Etappe 1) Schutz (je
# Gewicht 10), Summe 135; Leben also 10 / 135 = 7,4 %, Krit 5 / 135 = 3,7 %. Ein Wert +25 %, zwei
# Werte je +15 %; Weite +2,5 % je Feld, Schutz +5 Barriere je Feld.
func test_the_frame_types_show_chance_and_effect() -> void:
	var box := _build_box()

	box.show_info(_game_content, 1, 1, 0, null, _game_content.frame_types)

	var entries := box.get_frame_type_entries()
	assert_eq(entries.size(), 16)
	assert_eq(entries[0], ["Leben (7,4 %)", "Leben +25 %"])
	assert_eq(entries[8], ["Krit (3,7 %)", "Kritische Trefferchance und Kritischer Schaden +15 %"])
	assert_eq(entries[13], ["Weite (7,4 %)", "Wirkungsbereich +2,5 % je belegtes Feld"])
	assert_eq(entries[14], ["Nachwirkung (7,4 %)", "Zustandsstärke +5 % je belegtes Feld"])
	assert_eq(entries[15], ["Schutz (7,4 %)", "Barriere +5 je belegtes Feld"])
	assert_string_contains(box.get_frame_rules_text(), "+10 %")


func test_without_frame_types_the_box_shows_none() -> void:
	var box := _build_box()

	box.show_info(_game_content, 1, 1, 0)

	assert_true(box.get_frame_type_entries().is_empty())
	assert_eq(box.get_frame_rules_text(), "")
