extends BossDetailTestCase

# Neu (PRD UI-Überarbeitung, Etappe 6): Rechts im Detailfenster eines Bosses stehen Reiter: die
# Fähigkeiten (die Regeln des Kampfes, gebaut ohne die Arena zu starten) und die Seiten der
# gewählten Stufe (Stärke und Stufen, Beute, beim Seelenhirten Ausrüstung). Der gewählte Reiter
# bleibt beim Stufenwechsel.

# Reiter (rechts)


func test_the_tabs_are_the_abilities_and_the_pages_of_the_tier() -> void:
	var window := _open_warlock(2)

	assert_eq(
		window.get_tab_titles(), ["Fähigkeiten", "Stärke und Stufen", "Beute"] as Array[String]
	)


func test_the_abilities_tab_shows_the_rules_of_the_fight() -> void:
	var window := _open_warlock()
	var rules := _panel.roster.get_entry("warlock").build_rules_info()

	var expected: Array[String] = []
	for section in rules.sections:
		expected.append(section.heading)
	assert_eq(window.get_info_panel().get_section_headings(), expected)


func test_the_rules_come_without_starting_an_arena_and_leave_nothing_behind() -> void:
	var roster := load("res://src/features/boss_arena/boss_roster.tres") as BossRoster

	for entry in roster.entries:
		var rules := entry.build_rules_info()
		assert_not_null(rules, entry.boss_id)
		assert_gt(rules.sections.size(), 0, entry.boss_id)
	assert_eq(get_tree().root.find_children("*", "BossArena", true, false).size(), 0)
	assert_no_new_orphans("Arena und Boss samt ihrer Teile werden freigegeben")


func test_the_loot_tab_shows_the_loot_of_the_chosen_tier() -> void:
	# Wunsch von Daniel vom 20.11.2026: Was keine Kampfmechanik ist, steht vor dem Kampf.
	var window := _open_warlock(2)

	window.select_tab(2)

	var headings := window.get_info_panel().get_section_headings()
	assert_eq(headings[0], "Beute-Auswahl")
	assert_has(headings, "Material nach dem Sieg")


func test_another_tier_keeps_the_chosen_tab() -> void:
	var window := _open_warlock(2)
	window.select_tab(2)

	window.get_tier_buttons()[0].pressed.emit()

	assert_eq(window.get_selected_tab(), 2)
	assert_eq(window.get_info_panel().get_section_headings()[0], "Beute-Auswahl")


func test_the_soul_shepherd_explains_his_equipment_scaling_before_the_fight() -> void:
	# Handschuhe mit +54 Leben (Grundwert Leben T1, Wurf 0: 36 * 1,5): Der Boss passt sich nicht an
	# (Anteil 0), die Faktoren bleiben 1; die Heilbremse bleibt.
	var gloves := GridItemEntry.create("test-gloves", "gear_hands", 0, 0, 0)
	var save := SaveFixture.with_affixes(
		new_character_with_inventory({}).with_active_grid([gloves] as Array[GridItemEntry]),
		"test-gloves",
		SaveFixture.rolled_piece(&"life", 1, 0.0)
	)
	var window := _open_with(save, 2)
	assert_almost_eq(GameState.get_final_stats().max_hp.total, 154.0, 0.0001)

	var equipment_tab := window.get_tab_titles().find("Ausrüstung")
	assert_gt(equipment_tab, 0)
	window.select_tab(equipment_tab)
	assert_eq(
		window.get_info_panel().get_line_texts("Dieser Kampf"),
		["Ziele haben × 1 Leben, Mechaniken machen × 1 Schaden, Heilung 50 %."] as Array[String]
	)


func test_a_newly_opened_window_starts_with_the_abilities() -> void:
	# Die Reiter der Bosse unterscheiden sich (der Seelenhirte hat "Ausrüstung"): Ein Reiter von
	# vorher stünde sonst auf einer anderen Seite.
	var window := _open_warlock()
	window.select_tab(2)
	window.close()

	_panel.get_tiles()[2].activated.emit()

	assert_eq(window.get_selected_tab(), 0)
	var rules := _panel.roster.get_entry("soul_shepherd").build_rules_info()
	assert_eq(window.get_info_panel().get_section_headings()[0], rules.sections[0].heading)


# Daniel (25.11.2026): Die Boss-Auswahl verrät Beute erst, wenn man sie einmal hatte.
func test_the_loot_tab_hides_gear_that_was_never_found() -> void:
	var window := _open_warlock()
	window.select_tab(2)
	var headings := window.get_info_panel().get_section_headings()
	assert_has(headings, "???")
	for item in FoundItems.get_hidden_items(GameState.save_data, game_content):
		assert_false(headings.has(item.display_name), item.display_name)

	window = _open_with(SaveFixture.rich_save())
	window.select_tab(2)
	headings = window.get_info_panel().get_section_headings()
	assert_has(headings, game_content.get_item("warlock_ring").display_name)
	assert_has(headings, "???")
