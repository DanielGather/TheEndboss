extends BossDetailTestCase

# PRD GUI-Untermenüs P9 (4.2): Die linke Spalte des Boss-Detailfensters hat drei Gruppen wie das
# Dungeon-Detail (P8). Kopf (Bild, Bilanz) und Aktion (Sperrhinweis, "Kampf beginnen") stehen fest,
# dazwischen scrollt bei Bedarf die Gruppe Stufe (Stufenwahl, was sie erhöht, Affixe, Belohnung,
# Stärke, Bewertung). "Kampf beginnen" liegt in keinem Scrollbereich und ist damit bei jeder
# UI-Größe sichtbar. Tastatur: Startfokus auf "Kampf beginnen" (gesperrt: erster Reiter), Enter
# startet, Pfeil links/rechts wechselt die Stufe, der Fokus bleibt nach einer Stufenwahl, Reiter per
# Pfeil und Enter. Der Enzyklopädie-Knopf steht rechts in der Reiterzeile. Der Archivar hat keine
# Stufen: Die Gruppe Stufe sagt das (P15).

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


## Das Fenster des Archivars; `has_staff` = false: ohne Stab (Start gesperrt).
func _open_archivist(has_staff: bool = true) -> BossDetailWindow:
	var save_data := SaveData.create_new(game_content)
	if has_staff:
		save_data = SaveFixture.with_staff(save_data, game_content)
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


func test_the_left_column_has_head_tier_and_action_groups() -> void:
	var window := _open_free_warlock(2)

	var head := window.get_node("%HeadGroup") as Control
	var tier := window.get_node("%TierGroup") as Control
	var action := window.get_node("%ActionGroup") as Control
	var scroll := window.get_node("%GroupScroll") as ScrollContainer

	assert_true(head.is_ancestor_of(window.get_portrait()))
	assert_true(head.is_ancestor_of(window.get_node("%RecordLabel")))
	assert_true(tier.is_ancestor_of(window.get_tier_buttons()[0]))
	assert_true(tier.is_ancestor_of(_power_bar(window)))
	assert_true(scroll.is_ancestor_of(tier))
	assert_false(scroll.is_ancestor_of(head), "der Kopf scrollt nicht")
	assert_true(action.is_ancestor_of(window.get_fight_button()))
	assert_true(action.is_ancestor_of(window.get_node("%StartBlockLabel")))
	assert_true(scroll.follow_focus, "der Fokus bleibt beim Tabben sichtbar")
	assert_eq((window.get_node("%TierHeading") as Label).text, "Stufe")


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


func test_the_arrow_keys_change_the_tier_while_the_fight_has_the_focus() -> void:
	var window := _open_free_warlock(2)
	assert_eq(window.get_selected_tier(), 3)

	_press(&"ui_right")
	assert_eq(window.get_selected_tier(), 3, "Stufe 4 ist noch gesperrt")
	_press(&"ui_left")
	_press(&"ui_left")
	_press(&"ui_left")

	assert_eq(window.get_selected_tier(), 1)
	assert_true(window.get_tier_buttons()[0].button_pressed)
	assert_true(window.get_fight_button().has_focus(), "der Fokus bleibt auf der Hauptaktion")
	_press(&"ui_accept")
	assert_eq(BossArena.selected_tier, 1)


func test_the_arrow_keys_on_a_tier_button_choose_and_keep_the_focus_there() -> void:
	var window := _open_free_warlock(2)
	window.get_tier_buttons()[2].grab_focus()

	_press(&"ui_left")

	assert_eq(window.get_selected_tier(), 2)
	assert_true(window.get_tier_buttons()[1].has_focus(), "der Fokus folgt der Stufe")
	assert_true(window.get_tier_buttons()[1].button_pressed)


func test_clicking_a_tier_keeps_the_focus_on_its_button() -> void:
	var window := _open_free_warlock(2)
	var second := window.get_tier_buttons()[1]
	second.grab_focus()

	second.pressed.emit()

	assert_eq(window.get_selected_tier(), 2)
	assert_true(window.get_tier_buttons()[1].has_focus(), "trotz neu gebauter Knöpfe")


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


# Archivar (ohne Stufen)


func test_the_archivist_has_no_tier_buttons_and_the_arrows_do_nothing() -> void:
	var window := _open_archivist()
	assert_true(window.get_fight_button().has_focus())
	watch_signals(window)

	_press(&"ui_left")
	_press(&"ui_right")

	assert_eq(_text(window, "Modal/%TitleLabel"), "Der Archivar")
	assert_false((window.get_node("%TierStrip") as Control).visible)
	assert_signal_not_emitted(window, "tier_selected")
	assert_not_null(window.get_portrait().get_clip())


# PRD GUI-Untermenüs P15 (Wunsch von Daniel aus P9): Statt einer leeren Mitte steht in der Gruppe
# Stufe "Ohne Stufen" mit einer kurzen Erklärung; die Werte einer Stufe (auch die eines vorher
# gezeigten Bosses) sind verborgen. Ein einzelner Reiter ist kein Reiter: Die Reiterzeile ist
# verborgen, der Enzyklopädie-Knopf bleibt rechts oben.


func test_the_archivist_explains_in_the_tier_group_that_he_has_no_tiers() -> void:
	var window := _open_free_warlock()
	_panel.get_tiles()[_archivist_index()].activated.emit()

	var config := _panel.ui_config
	assert_true((window.get_node("%TierGroup") as Control).visible)
	assert_false((window.get_node("%TierDetails") as Control).visible, "keine alten Stufenwerte")
	var no_tiers := window.get_node("%NoTiersLabel") as Label
	assert_true(no_tiers.visible)
	assert_eq(no_tiers.text, config.no_tiers_text)
	var hint := window.get_node("%NoTiersHintLabel") as Label
	assert_true(hint.visible)
	assert_eq(hint.text, config.no_tiers_hint)


func test_a_boss_with_tiers_hides_the_no_tiers_lines() -> void:
	var window := _open_free_warlock()

	assert_false((window.get_node("%NoTiersLabel") as Control).visible)
	assert_false((window.get_node("%NoTiersHintLabel") as Control).visible)
	assert_true((window.get_node("%TierDetails") as Control).visible)


func test_a_single_tab_hides_the_tab_row_but_not_the_encyclopedia_button() -> void:
	var window := _open_archivist()
	await wait_process_frames(2)

	var row := window.get_node("%TabRow") as Control
	var button := window.get_node("%EncyclopediaButton") as Control
	assert_false((window.get_node("%Tabs") as Control).visible, "ein Reiter ist kein Reiter")
	assert_true(button.visible)
	assert_almost_eq(button.get_global_rect().end.x, row.get_global_rect().end.x, 0.5, "rechts")


func test_several_tabs_show_the_tab_row() -> void:
	var window := _open_free_warlock()

	assert_true((window.get_node("%Tabs") as Control).visible)


func test_a_blocked_archivist_puts_the_start_focus_on_the_encyclopedia_button() -> void:
	var window := _open_archivist(false)

	assert_true(window.get_fight_button().disabled)
	assert_true((window.get_node("%EncyclopediaButton") as Control).has_focus())


func _archivist_index() -> int:
	var tiles := _panel.get_tiles()
	for index in tiles.size():
		if tiles[index].get_name_text() == "Der Archivar":
			return index
	return -1
