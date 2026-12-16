extends UiStateTestCase

# Neu (Enzyklopädie, Etappe 1): alle Seiten des Regeln-Fensters in Kapiteln, Dungeon und Stufe zur
# Wahl, Gesperrtes als "???".

const ScreenScene = preload("res://src/features/encyclopedia/encyclopedia_screen.tscn")

var _second_dungeon: DungeonDef


func before_each() -> void:
	super()
	# Es gibt zurzeit nur einen Dungeon; ein zweiter mit eigenen Werten für die Tests.
	_second_dungeon = game_content.dungeon.get_first_dungeon().duplicate() as DungeonDef
	_second_dungeon.id = "test_second"
	_second_dungeon.display_name = "Testgruft"
	_second_dungeon.sort_order = 99
	game_content.dungeon.dungeons.append(_second_dungeon)


func after_each() -> void:
	game_content.dungeon.dungeons.erase(_second_dungeon)
	super()


func _lock_second_dungeon() -> void:
	var requirement := DungeonUnlockRequirement.new()
	requirement.dungeon_id = game_content.dungeon.get_first_dungeon().id
	requirement.tier = 5
	_second_dungeon.unlock_requirement = requirement


func _build_screen() -> EncyclopediaScreen:
	return add_child_autofree(ScreenScene.instantiate()) as EncyclopediaScreen


func _choices() -> Array[DungeonChoice]:
	return DungeonSelection.build_choices(
		game_content.dungeon,
		GameState.save_data.dungeon_progress,
		GameState.save_data.boss_records,
		game_content.get_boss_names(),
		OS.is_debug_build()
	)


func test_before_the_game_is_loaded_the_screen_says_so() -> void:
	var screen := _build_screen()

	assert_true((screen.get_node("%NotLoadedLabel") as Control).visible)
	assert_false((screen.get_node("%Content") as Control).visible)


func test_every_rules_page_stands_in_a_chapter() -> void:
	start_game_with(SaveData.create_new(game_content))
	var screen := _build_screen()
	var info := EncyclopediaSource.list_dungeons(screen.config.info)[0].build_info(1)

	for category in info.get_categories():
		assert_not_null(screen.config.find_chapter(category), InfoSection.Category.keys()[category])


func test_pages_without_a_dungeon_choice_are_the_same_for_every_dungeon() -> void:
	start_game_with(SaveData.create_new(game_content))
	var first := DungeonInfoSource.build(_choices()[0].dungeon, 1)
	var second := DungeonInfoSource.build(_choices()[1].dungeon, 3)
	var config := _build_screen().config

	for chapter in config.chapters:
		if chapter.subject != EncyclopediaChapterDef.Subject.NONE:
			continue
		assert_eq(_texts(first, chapter.categories), _texts(second, chapter.categories))


func _texts(data: DungeonInfoData, categories: Array[InfoSection.Category]) -> Array[String]:
	var texts: Array[String] = []
	for section in data.get_sections(categories):
		texts.append(section.heading)
		for line in section.lines:
			texts.append(line.text)
	return texts


func test_every_chapter_shows_its_pages() -> void:
	start_game_with(SaveData.create_new(game_content))
	var screen := _build_screen()

	for chapter_index in screen.config.chapters.size():
		screen.select_chapter(chapter_index)
		assert_gt(screen.get_page_titles().size(), 0)
		for page_index in screen.get_page_titles().size():
			screen.select_page(page_index)
			assert_gt(screen.get_info_panel().get_section_headings().size(), 0)
		var subject := screen.config.chapters[chapter_index].subject
		assert_eq(
			(screen.get_node("%SubjectRow") as Control).visible,
			subject != EncyclopediaChapterDef.Subject.NONE
		)


func test_switching_from_a_long_to_a_short_chapter_starts_on_the_first_page() -> void:
	start_game_with(SaveData.create_new(game_content))
	var screen := _build_screen()
	screen.select_chapter(1)
	screen.select_page(4)

	screen.get_chapter_buttons()[2].pressed.emit()

	assert_eq((screen.get_node("%PageTabs") as UiTabs).get_selected(), 0)


func test_a_locked_dungeon_is_a_secret_on_every_page() -> void:
	_lock_second_dungeon()
	start_game_with(SaveData.create_new(game_content))
	var screen := _build_screen()

	var button := screen.get_subject_buttons()[1]
	assert_eq(button.text, "???")
	assert_true(button.disabled)
	for chapter_index in screen.config.chapters.size():
		screen.select_chapter(chapter_index)
		for page_index in screen.get_page_titles().size():
			screen.select_page(page_index)
			var panel := screen.get_info_panel()
			for heading in panel.get_section_headings():
				var text := heading + " ".join(panel.get_line_texts(heading))
				assert_false(text.contains(_second_dungeon.display_name), heading)


func test_the_tier_can_be_chosen_among_the_free_ones() -> void:
	var dungeon := game_content.dungeon.get_dungeons_sorted()[0]
	var save := SaveData.create_new(game_content)
	start_game_with(
		save.with_dungeon_progress(
			DungeonProgress.apply_run_result(save.dungeon_progress, dungeon, 1, true)
		)
	)
	var screen := _build_screen()
	var label := screen.get_node("%TierLabel") as Label
	var up := screen.get_node("%TierUpButton") as Button
	assert_eq(label.text, "Stufe 1")

	up.pressed.emit()

	assert_eq(label.text, "Stufe 2")
	assert_true(up.disabled, "Stufe 3 ist noch nicht frei")


# Kapitel „Bosse“ (Etappe 2)


func _build_boss_chapter() -> EncyclopediaScreen:
	var screen := _build_screen()
	for chapter_index in screen.config.chapters.size():
		if screen.config.chapters[chapter_index].subject == EncyclopediaChapterDef.Subject.BOSS:
			screen.select_chapter(chapter_index)
	return screen


func test_every_page_of_every_boss_stands_in_the_boss_chapter() -> void:
	start_game_with(SaveData.create_new(game_content))
	var screen := _build_boss_chapter()
	var texts := screen.get_info_panel().texts
	var bosses := EncyclopediaSource.list_bosses(screen.roster, screen.fireball_config)
	assert_eq(bosses.size(), game_content.boss_encounters.size())

	for boss_index in bosses.size():
		screen.select_subject(boss_index)
		assert_eq(screen.get_subject_buttons()[boss_index].text, bosses[boss_index].title)
		var titles := screen.get_page_titles()
		for category in bosses[boss_index].build_info(1).get_categories():
			assert_has(titles, texts.get_category_label(category), bosses[boss_index].title)
		for page_index in titles.size():
			screen.select_page(page_index)
			assert_gt(screen.get_info_panel().get_section_headings().size(), 0)


func test_switching_the_boss_starts_on_its_first_page() -> void:
	start_game_with(SaveData.create_new(game_content))
	var screen := _build_boss_chapter()
	screen.select_page(2)

	screen.get_subject_buttons()[1].pressed.emit()

	assert_eq((screen.get_node("%PageTabs") as UiTabs).get_selected(), 0)


func test_the_boss_pages_count_conditions_instead_of_tiers() -> void:
	var boss_id := game_content.boss_encounters[0].boss_id
	var save := SaveData.create_new(game_content)
	start_game_with(
		save.with_boss_records(
			BossRecord.add_result_to_records(save.boss_records, boss_id, true, 1000, 1, "1", 1)
		)
	)
	var screen := _build_boss_chapter()
	var label := screen.get_node("%TierLabel") as Label
	assert_eq(label.text, "ab 3 Bedingungen", "nach dem ersten Sieg ist alles frei")
	assert_true((screen.get_node("%TierUpButton") as Button).disabled)

	(screen.get_node("%TierDownButton") as Button).pressed.emit()

	assert_eq(label.text, "mit 2 Bedingungen")


# Suche, Sprünge und ungefundene Ausrüstung (Etappe 4)


func test_a_search_lists_hits_and_a_click_opens_the_page() -> void:
	start_game_with(SaveData.create_new(game_content))
	var screen := _build_screen()
	var edit := screen.get_node("%SearchEdit") as LineEdit

	edit.text = "Stapel"
	edit.text_changed.emit(edit.text)

	assert_true((screen.get_node("%ResultScroll") as Control).visible)
	assert_gt(screen.get_result_buttons().size(), 0)
	screen.get_result_buttons()[0].pressed.emit()
	assert_false((screen.get_node("%ResultScroll") as Control).visible)
	assert_true((screen.get_node("%Scroll") as Control).visible)
	assert_eq(edit.text, "")
	assert_has(screen.get_info_panel().get_section_headings(), screen.config.info.stacks_heading)


func test_a_single_letter_does_not_search() -> void:
	start_game_with(SaveData.create_new(game_content))
	var screen := _build_screen()

	(screen.get_node("%SearchEdit") as LineEdit).text_changed.emit("a")

	assert_false((screen.get_node("%ResultScroll") as Control).visible)


func test_open_page_goes_to_the_boss_and_its_page() -> void:
	start_game_with(SaveData.create_new(game_content))
	var screen := _build_screen()
	var encounter := game_content.boss_encounters[1]

	screen.open_page(
		InfoSection.Category.BOSS_LOOT, EncyclopediaSource.BOSS_PREFIX + encounter.boss_id
	)

	var tabs := screen.get_node("%SubjectTabs") as UiTabs
	assert_eq(screen.get_subject_buttons()[tabs.get_selected()].text, encounter.display_name)
	var page_tabs := screen.get_node("%PageTabs") as UiTabs
	assert_eq(
		screen.get_page_titles()[page_tabs.get_selected()],
		screen.get_info_panel().texts.get_category_label(InfoSection.Category.BOSS_LOOT)
	)


func test_boss_gear_is_a_secret_until_it_is_found() -> void:
	start_game_with(SaveData.create_new(game_content))
	var screen := _build_screen()
	var hidden := FoundItems.get_hidden_items(GameState.save_data, game_content)
	var boss_id := EncyclopediaSource.BOSS_PREFIX + game_content.boss_encounters[0].boss_id

	screen.open_page(InfoSection.Category.BOSS_LOOT, boss_id)
	for heading in screen.get_info_panel().get_section_headings():
		for item in hidden:
			assert_false(heading.contains(item.display_name), heading)
	assert_has(screen.get_info_panel().get_section_headings(), "???")


# Neu (PRD Berufungen und Passivbaum 6, Etappe 9): Das Kapitel „Berufungen“ zeigt die Regeln immer,
# die drei Berufungen erst nach dem ersten Sieg über den Deathknight (vorher „???“). Danach bleibt
# „Blutmagier“ lesbar, auch solange die Rune „Blutmagie“ noch nicht gefunden ist.
func test_the_vocations_are_a_secret_until_the_deathknight_is_beaten() -> void:
	start_game_with(SaveData.create_new(game_content))
	var screen := _build_screen()

	screen.open_page(InfoSection.Category.VOCATIONS)
	var headings := screen.get_info_panel().get_section_headings()
	assert_has(headings, "Regeln der Berufung")
	assert_has(headings, "???")
	var page_text := " ".join(headings)
	for heading in headings:
		page_text += " ".join(screen.get_info_panel().get_line_texts(heading))
	for vocation_name: String in ["Pyromant", "Sturmrufer", "Blutmagier", "Scheiterhaufen"]:
		assert_false(page_text.contains(vocation_name), vocation_name)


func test_after_the_deathknight_the_vocations_stand_with_their_names() -> void:
	var save_data := SaveData.create_new(game_content).with_boss_records(
		VocationFixture.records({"deathknight": 1})
	)
	start_game_with(save_data)
	assert_has(FoundItems.get_hidden_names(save_data, game_content), "Blutmagie")
	var screen := _build_screen()

	screen.open_page(InfoSection.Category.VOCATIONS)
	var headings := screen.get_info_panel().get_section_headings()
	assert_eq(screen.get_page_titles(), ["Berufungen"] as Array[String])
	for vocation_name: String in ["Pyromant", "Sturmrufer", "Blutmagier"]:
		assert_has(headings, vocation_name)
	var chapter := screen.config.find_chapter(InfoSection.Category.VOCATIONS)
	assert_eq(chapter.title, "Berufungen")


# Item-Umbau Teil 3, Etappe 8 (PRD Boss-Ressourcen und Unikate 7): Auf der Seite „Unikate“ und auf
# der Beute-Seite der Bosse steht ein nie gefundenes Unikat als „???“; Wirkung, Preis, Chance und
# Garantie bleiben lesbar (die Seite soll sagen, wofür sich Bedingungen lohnen). Ein gefundenes
# (`unique_<item_id>` in `found_item_ids`) steht mit Namen da.
func test_a_unique_is_a_secret_until_it_is_found() -> void:
	start_game_with(SaveData.create_new(game_content))
	var screen := _build_screen()

	screen.open_page(InfoSection.Category.UNIQUES)
	var headings := screen.get_info_panel().get_section_headings()
	assert_has(headings, "Regeln für alle Unikate")
	assert_has(headings, "???")
	var page_text := " ".join(headings)
	for heading in headings:
		page_text += " ".join(screen.get_info_panel().get_line_texts(heading))
	assert_false(page_text.contains("Glutträger"), "Name verdeckt")
	assert_false(page_text.contains("Splitterhandschuhe"), "Name verdeckt")
	assert_string_contains(page_text, "+40 % Radius")
	screen.open_page(InfoSection.Category.BOSS_LOOT, EncyclopediaSource.BOSS_PREFIX + "warlock")
	assert_has(screen.get_info_panel().get_section_headings(), "Unikat: ???")


func test_a_found_unique_stands_with_its_name() -> void:
	var save_data := SaveData.create_new(game_content)
	var found := PackedStringArray([FoundItems.unique_key("unique_ember_bearer")])
	save_data = save_data.with_meta_progression(save_data.meta_progression.with_found_items(found))
	start_game_with(save_data)
	var screen := _build_screen()

	screen.open_page(InfoSection.Category.UNIQUES)
	var headings := screen.get_info_panel().get_section_headings()
	assert_has(headings, "Glutträger")
	assert_does_not_have(headings, "Splitterhandschuhe")
	assert_has(headings, "???")
