extends BossDetailTestCase

# PRD GUI-Untermenüs P9 (4.2): Die linke Spalte des Boss-Detailfensters hat drei Gruppen wie das
# Dungeon-Detail (P8). Kopf (Bild, Bilanz) und Aktion (Sperrhinweis, "Kampf beginnen") stehen fest,
# dazwischen scrollt bei Bedarf die Gruppe Bedingungen (PRD Boss-Bedingungen, Etappe 2: Kästchen,
# was sie erhöhen, Belohnung, Stärke, Bewertung). "Kampf beginnen" liegt in keinem Scrollbereich und
# ist damit bei jeder UI-Größe sichtbar. Tastatur: Startfokus auf "Kampf beginnen" (gesperrt: erster
# Reiter), Enter startet, Pfeil hoch führt zu den Bedingungen, Enter hakt sie an und der Fokus
# bleibt, Reiter per Pfeil und Enter. Der Enzyklopädie-Knopf steht rechts in der Reiterzeile.

const WARLOCK_ARENA_PATH: String = "res://src/features/boss_arena/boss_arena.tscn"


## Das Fenster des Warlock mit Stab (Start frei); `cleared_tier` > 0: so hohe Stufe geschafft.
func _open_free_warlock(cleared_tier: int = 0) -> BossDetailWindow:
	var records: Dictionary[String, BossRecord] = {}
	if cleared_tier > 0:
		records["warlock"] = BossRecord.create(
			cleared_tier, cleared_tier, 1000, 1, "", cleared_tier
		)
	var save_data := SaveFixture.with_staff(SaveData.create_new(game_content), game_content)
	return _open_with(save_data.with_boss_records(records))


## Das Fenster des Archivars mit Stab (Start frei).
func _open_archivist() -> BossDetailWindow:
	var save_data := SaveFixture.with_staff(SaveData.create_new(game_content), game_content)
	var index := 0
	for encounter in game_content.boss_encounters:
		if encounter.boss_id == "archivist":
			break
		if _panel_roster_has(encounter.boss_id):
			index += 1
	return _open_with(save_data, index)


func _panel_roster_has(boss_id: String) -> bool:
	var roster := load("res://src/features/boss_arena/boss_roster.tres") as BossRoster
	var entry := roster.get_entry(boss_id)
	return entry != null and entry.enabled


## Die erste Taste der Action, gedrückt und losgelassen, durch den Viewport (wie die Tastatur).
func _press(action: StringName) -> void:
	for is_pressed: bool in [true, false]:
		var event := InputMap.action_get_events(action)[0].duplicate() as InputEvent
		(event as InputEventKey).pressed = is_pressed
		get_viewport().push_input(event)


func _has_scroll_ancestor(node: Node, stop_at: Node) -> bool:
	var parent := node.get_parent()
	while parent != null and parent != stop_at:
		if parent is ScrollContainer:
			return true
		parent = parent.get_parent()
	return false


# Gruppen


func test_the_fight_button_is_in_no_scroll_area() -> void:
	var window := _open_free_warlock()

	assert_false(_has_scroll_ancestor(window.get_fight_button(), window), "fest am unteren Rand")


func test_the_left_column_has_head_condition_and_action_groups() -> void:
	var window := _open_free_warlock(2)

	var head := window.get_node("%HeadGroup") as Control
	var conditions := window.get_node("%ConditionGroup") as Control
	var action := window.get_node("%ActionGroup") as Control
	var scroll := window.get_node("%GroupScroll") as ScrollContainer

	assert_true(head.is_ancestor_of(window.get_portrait()))
	assert_true(head.is_ancestor_of(window.get_node("%RecordLabel")))
	assert_true(conditions.is_ancestor_of(window.get_condition_boxes()[0]))
	assert_true(conditions.is_ancestor_of(_power_bar(window)))
	assert_true(scroll.is_ancestor_of(conditions))
	assert_false(scroll.is_ancestor_of(head), "der Kopf scrollt nicht")
	assert_true(action.is_ancestor_of(window.get_fight_button()))
	assert_true(action.is_ancestor_of(window.get_node("%StartBlockLabel")))
	assert_true(scroll.follow_focus, "der Fokus bleibt beim Tabben sichtbar")
	assert_eq((window.get_node("%ConditionHeading") as Label).text, "Bedingungen")


func test_the_head_portrait_is_a_square_of_the_configured_size() -> void:
	var window := _open_free_warlock()

	var portrait_view := window.get_node("%Portrait") as PortraitView
	var size_px := float(_panel.ui_config.detail_portrait_size_px)

	assert_eq(portrait_view.custom_minimum_size, Vector2(size_px, size_px))
	assert_eq(window.get_portrait(), portrait_view.get_portrait())


func test_the_encyclopedia_button_sits_right_in_the_tab_row() -> void:
	var window := _open_free_warlock()

	var row := window.get_node("%TabRow") as HBoxContainer
	var button := window.get_node("%EncyclopediaButton") as Control

	assert_eq(button.get_parent(), row)
	assert_eq(button.get_index(), row.get_child_count() - 1)
	assert_true(row.is_ancestor_of(window.get_node("%Tabs")))


# Tastatur


func test_the_start_focus_is_on_the_fight_and_the_enter_key_starts_it() -> void:
	var window := _open_free_warlock()
	watch_signals(_panel)
	assert_true(window.get_fight_button().has_focus())

	_press(&"ui_accept")

	var requested: PackedScene = get_signal_parameters(_panel, "fullscreen_scene_requested")[0]
	assert_eq(requested.resource_path, WARLOCK_ARENA_PATH)
	assert_false(window.is_open())


func test_the_keyboard_chooses_conditions_and_keeps_the_focus_there() -> void:
	var window := _open_free_warlock(1)
	await wait_process_frames(2)

	_press(&"ui_up")
	var boxes := window.get_condition_boxes()
	var focused := boxes.find(get_viewport().gui_get_focus_owner() as CheckBox)
	assert_gt(focused, -1, "Pfeil hoch führt von der Hauptaktion zu den Bedingungen")
	_press(&"ui_accept")

	assert_true(boxes[focused].button_pressed)
	assert_true(boxes[focused].has_focus(), "der Fokus bleibt")
	assert_same(window.get_condition_boxes()[focused], boxes[focused], "dasselbe Kästchen")
	assert_string_starts_with(
		_text(window, "ConditionHintLabel"), boxes[focused].text.split(" ")[1] + ": "
	)


func test_the_tab_key_reaches_every_condition() -> void:
	var window := _open_free_warlock(1)
	await wait_process_frames(2)
	var boxes := window.get_condition_boxes()

	for index in range(1, boxes.size()):
		assert_eq(boxes[index - 1].find_next_valid_focus(), boxes[index], boxes[index].text)


func test_the_tabs_work_with_the_keyboard() -> void:
	var window := _open_free_warlock()
	var tab_buttons := (window.get_node("%Tabs") as UiTabs).get_tab_buttons()
	await get_tree().process_frame
	tab_buttons[0].grab_focus()

	_press(&"ui_right")
	_press(&"ui_accept")

	assert_true(tab_buttons[1].has_focus())
	assert_eq(window.get_selected_tab(), 1)


func test_a_blocked_fight_puts_the_start_focus_on_the_first_tab() -> void:
	var window := _open_warlock()

	assert_true(window.get_fight_button().disabled)
	var tab_buttons := (window.get_node("%Tabs") as UiTabs).get_tab_buttons()
	assert_true(tab_buttons[0].has_focus(), "gesperrt: Fokus auf dem ersten Reiter")


# PRD Boss-Bedingungen: Auch der Archivar hat Bedingungen, ohne Zäh (er heilt sich nicht).


func test_the_archivist_has_five_conditions() -> void:
	var window := _open_archivist()

	assert_eq(_text(window, "Modal/%TitleLabel"), "Der Archivar")
	assert_eq(window.get_condition_boxes().size(), 5)
	for box in window.get_condition_boxes():
		assert_false(box.text.contains("Zäh"), box.text)
	assert_not_null(window.get_portrait().get_clip())


# PRD GUI-Untermenüs P15: Ein einzelner Reiter ist kein Reiter: Die Reiterzeile ist verborgen, der
# Enzyklopädie-Knopf bleibt rechts oben.


func test_a_single_tab_hides_the_tab_row_but_not_the_encyclopedia_button() -> void:
	var window := _open_free_warlock()
	var rules := _panel.roster.get_entry("warlock").build_rules_info()
	window.show_pages(rules, null, false)
	await wait_process_frames(2)

	var row := window.get_node("%TabRow") as Control
	var button := window.get_node("%EncyclopediaButton") as Control
	assert_false((window.get_node("%Tabs") as Control).visible, "ein Reiter ist kein Reiter")
	assert_true(button.visible)
	assert_almost_eq(button.get_global_rect().end.x, row.get_global_rect().end.x, 0.5, "rechts")


func test_several_tabs_show_the_tab_row() -> void:
	var window := _open_free_warlock()

	assert_true((window.get_node("%Tabs") as Control).visible)


func test_blocked_with_a_single_tab_the_start_focus_is_on_the_encyclopedia_button() -> void:
	var window := _open_warlock()
	window.close()
	window.show_pages(_panel.roster.get_entry("warlock").build_rules_info(), null, false)
	window.open()

	assert_true(window.get_fight_button().disabled)
	assert_true((window.get_node("%EncyclopediaButton") as Control).has_focus())
