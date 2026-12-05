extends DungeonInfoTestCase

# Neu (PRD Zauber, Auslöser, Runenwörter 6.2 und 7, Etappe 15, Regel 12): die Seite „Runenwörter“
# im Regeln-Fenster und in der Enzyklopädie. Regeln und Entdecken (Runentafel 5 % je Gold-Truhe,
# sicher beim ersten Sieg über den Archivar, aus `rune_word_catalog.tres`), je bekanntes Wort Name
# in seiner Farbe, Beschreibung, Runenfolge und vier Stufen; ein unbekanntes Wort nur als „???“ mit
# der Zahl seiner Runen, ohne Name, Beschreibung und Runenfolge (F4). Dazu die Tafel-Zeilen in den
# Infos der Gold-Truhen und des Archivars und die Begriffe Runenwort und Runentafel.

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


func _sections(known: PackedStringArray) -> Array[InfoSection]:
	return RuneWordInfoBuilder.build(_content, known)


func _all_text(sections: Array[InfoSection]) -> String:
	var parts: PackedStringArray = []
	for section in sections:
		parts.append(section.heading)
		for line in section.lines:
			parts.append(line.text)
	return "\n".join(parts)


func _rune_name(rune_id: StringName) -> String:
	return _content.runes.get_support_rune(rune_id).display_name


func test_every_section_is_on_the_new_page() -> void:
	var sections := _sections(PackedStringArray())
	assert_eq(sections.size(), 2 + _content.runes.words.words.size())
	for section in sections:
		assert_eq(section.category, InfoSection.Category.RUNE_WORDS, section.heading)
		assert_true(section.has_heading_color, section.heading)
	assert_eq(
		_content.dungeon.info_ui.get_category_label(InfoSection.Category.RUNE_WORDS), "Runenwörter"
	)


func test_unknown_words_show_only_question_marks_and_their_rune_count() -> void:
	var text := _all_text(_sections(PackedStringArray()))

	for word in _content.runes.words.words:
		assert_false(text.contains(word.display_name), word.display_name)
		assert_false(text.contains(word.description), word.display_name)
	assert_string_contains(text, "Ein unbekanntes Runenwort aus 2 Runen.")
	assert_string_contains(text, "Ein unbekanntes Runenwort aus 3 Runen.")
	var unknown := _sections(PackedStringArray()).filter(
		func(section: InfoSection) -> bool: return section.heading == "???"
	)
	assert_eq(unknown.size(), _content.runes.words.words.size())


func test_a_known_word_shows_name_color_sequence_and_all_levels() -> void:
	var word := _content.runes.words.get_word(&"barrage")
	var sections := _sections(PackedStringArray(["barrage"]))
	var section: InfoSection = null
	for candidate in sections:
		if candidate.heading == word.display_name:
			section = candidate
	assert_not_null(section)
	if section == null:
		return
	var ui := _content.runes.ui
	assert_eq(
		section.heading_color,
		ColorContrast.readable(word.accent_color, ui.text_background_color, ui.min_text_contrast)
	)
	var lines: Array[String] = []
	for line in section.lines:
		lines.append(line.text)
	assert_true(lines.has(word.description))
	assert_true(
		lines.has(
			"Runenfolge: %s → %s" % [_rune_name(word.rune_ids[0]), _rune_name(word.rune_ids[1])]
		),
		str(lines)
	)
	assert_true(lines.has("Bildet sich nur mit: Projektil"), str(lines))
	var texts := UpgradeStrengthTexts.new()
	assert_true(lines.has("Stufe 1: %s" % word.get_effect(1).describe_strength(texts)))
	assert_true(lines.has("Stufe 3: %s" % word.get_effect(3).describe_strength(texts)))
	assert_true(
		lines.has("Stufe 4 (nur mit Wortgewalt): %s" % word.get_effect(4).describe_strength(texts)),
		str(lines)
	)
	var others := _all_text(sections)
	assert_false(others.contains(_content.runes.words.get_word(&"hunter").display_name))


func test_the_rules_and_the_tablet_sources_come_from_the_config() -> void:
	var texts := _content.runes.words.info
	var text := _all_text(_sections(PackedStringArray()))

	assert_string_contains(text, texts.rules_heading)
	assert_string_contains(text, "höchstens 3")
	assert_string_contains(text, "bis Stufe 4")
	assert_string_contains(text, "Runentafel: in Gold-Truhen mit 5 %")
	assert_string_contains(text, _content.get_boss_encounter("archivist").display_name)


func test_the_page_is_in_the_rules_window_and_in_the_runes_chapter() -> void:
	assert_true(DungeonInfoData.RULES_CATEGORIES.has(InfoSection.Category.RUNE_WORDS))
	assert_true(_build().get_categories().has(InfoSection.Category.RUNE_WORDS))
	var encyclopedia := (
		load("res://src/config/encyclopedia/encyclopedia_config.tres") as EncyclopediaConfig
	)
	var chapter_of_runes: EncyclopediaChapterDef = null
	for chapter in encyclopedia.chapters:
		if chapter.categories.has(InfoSection.Category.RUNES):
			chapter_of_runes = chapter
	assert_not_null(chapter_of_runes)
	assert_true(chapter_of_runes.categories.has(InfoSection.Category.RUNE_WORDS))


func test_the_dungeon_info_passes_the_known_words_on() -> void:
	var full := CharacterStats.compute_final_stats([] as Array[GridItemEntry], {}, _game_content)
	var weighted := DungeonStatCalc.compute_dungeon_stats(full, _game_content)
	var data := DungeonInfoBuilder.build(
		_game_content, _dungeon, 1, full, weighted, _list_ui, PackedStringArray(["hunter"])
	)

	assert_not_null(data.find_section(_game_content.runes.words.get_word(&"hunter").display_name))


func test_the_gold_chest_names_the_tablet_and_its_chance() -> void:
	var data := _build()
	var gold := _texts_of(data, _game_content.dungeon.info_ui.chest_gold_heading)
	var silver := _texts_of(data, _game_content.dungeon.info_ui.chest_silver_heading)

	assert_true(
		_any_contains(gold, "Mit 5 % liegt eine Runentafel dabei"), "Gold-Truhe: %s" % str(gold)
	)
	assert_false(_any_contains(silver, "Runentafel"), "nur Gold-Truhen")


func test_the_archivist_loot_names_the_tablet_of_the_first_victory() -> void:
	for encounter in _content.boss_encounters:
		var info := DungeonInfoData.new()
		BossLootInfoBuilder.add_sections(info, encounter, 1, _content)
		var section := info.find_section(_content.runes.words.tablet.info_boss_heading)
		assert_eq(section != null, encounter.boss_id == "archivist", encounter.boss_id)
		if section != null:
			assert_eq(section.heading_color, _content.runes.words.tablet.accent_color)
			assert_string_contains(section.lines[0].text, "Beim ersten Sieg sicher eine Runentafel")


func test_known_names_stay_readable_in_the_encyclopedia() -> void:
	var known := PackedStringArray()
	for word in _content.runes.words.words:
		known.append(String(word.id))
	var kept := RuneWordInfoBuilder.get_kept_names(_content, known)
	var data := DungeonInfoData.new()
	for section in _sections(known):
		data.add_section(section)
	var hidden: Array[String] = []
	for item in _content.items:
		hidden.append(item.display_name)
	for rune in _content.runes.support_runes:
		hidden.append(rune.display_name)

	var text := _all_text(InfoMask.apply(data, hidden, "???", [] as Array[String], kept).sections)

	assert_true(kept.has("Runentafel"))
	for word in _content.runes.words.words:
		assert_string_contains(text, word.display_name)
		assert_string_contains(text, RuneWordInfoBuilder.describe_sequence(word, _content.runes))
	assert_string_contains(text, "Runentafel")


func test_the_terms_explain_rune_word_and_rune_tablet() -> void:
	var terms: Array[String] = []
	for term in _list_ui.terms:
		terms.append(term.term)

	assert_true(terms.has("Runenwort"))
	assert_true(terms.has("Runentafel"))


func test_the_texts_are_valid() -> void:
	assert_eq(_content.runes.words.info.validate(), [] as Array[String])
	var broken := RuneWordInfoConfig.new()
	broken.rules_lines = ["{unbekannt}"] as Array[String]
	broken.discovery_lines = [] as Array[String]
	broken.level_format = "Stufe"
	assert_eq(broken.validate().size(), 4, str(broken.validate()))
