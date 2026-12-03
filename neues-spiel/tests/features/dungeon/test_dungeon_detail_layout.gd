extends UiStateTestCase

# PRD GUI-Untermenüs P8 (4.4 nach 4.2): Die linke Spalte des Dungeon-Detailfensters hat drei
# Gruppen. Kopf (Bild, Bilanz, Beschreibung) und Aktion (Sperrhinweis, gewählte Stufe, "Dungeon
# betreten") stehen fest, dazwischen scrollt Stufe (Stufenwahl, Modifikatoren, Stärke) und die
# einklappbare Vorbereitung. "Dungeon betreten" liegt in keinem Scrollbereich und ist damit bei
# jeder UI-Größe sichtbar. Tastatur: Startfokus auf "Dungeon betreten", Enter betritt, Pfeil
# links/rechts wechselt die Stufe, Reiter per Pfeil und Enter, die Vorbereitung bleibt bedienbar
# (der Fokus bleibt nach +/− auf dem Knopf). Der Enzyklopädie-Knopf steht rechts in der Reiterzeile.

const PanelScene = preload("res://src/features/dungeon/panel/dungeon_panel.tscn")

var _panel: DungeonPanel
var _crypt: DungeonDef
var _requested_scene: PackedScene = null


func before_each() -> void:
	super.before_each()
	_requested_scene = null
	ConsumablePreparation._remembered = {}
	ConsumablePreparation._is_collapsed = false


func after_each() -> void:
	DungeonWorld.restart_dungeon_id = ""
	DungeonWorld.restart_tier = 0
	DungeonWorld.restart_modifier_ids = PackedStringArray()
	DungeonWorld.start_consumables = {}
	ConsumablePreparation._remembered = {}
	ConsumablePreparation._is_collapsed = false
	super.after_each()


func _build_panel(has_staff: bool = true, stock: Dictionary[String, int] = {}) -> DungeonPanel:
	_crypt = game_content.dungeon.get_first_dungeon()
	var save_data := SaveData.create_new(game_content)
	if has_staff:
		save_data = SaveFixture.with_staff(save_data, game_content)
	if not stock.is_empty():
		save_data = save_data.with_meta_progression(
			save_data.meta_progression.with_consumables(stock)
		)
	start_game_with(save_data)
	_panel = PanelScene.instantiate() as DungeonPanel
	_panel.fullscreen_scene_requested.connect(_on_scene_requested)
	return add_child_autofree(_panel) as DungeonPanel


func _on_scene_requested(scene: PackedScene, _starts_at_once: bool) -> void:
	_requested_scene = scene


func _open_crypt() -> DungeonDetailWindow:
	_panel.get_tiles()[0].activated.emit()
	return _panel.get_detail_window()


func _clear_tier(tier: int) -> void:
	assert_true(GameState.record_dungeon_result(_crypt, tier, true).is_ok)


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


func test_the_enter_button_is_in_no_scroll_area() -> void:
	_build_panel()
	var window := _open_crypt()

	var enter := window.get_bar().get_enter_button()

	assert_false(_has_scroll_ancestor(enter, window), "fest am unteren Rand")
	assert_true(window.get_bar().is_ancestor_of(enter))


func test_the_left_column_has_head_tier_preparation_and_action_groups() -> void:
	_build_panel()
	var bar := _open_crypt().get_bar()

	var head := bar.get_node("%HeadGroup") as Control
	var tier := bar.get_node("%TierGroup") as Control
	var action := bar.get_node("%ActionGroup") as Control
	var scroll := bar.get_node("%GroupScroll") as ScrollContainer

	assert_true(head.is_ancestor_of(bar.get_portrait()))
	assert_true(head.is_ancestor_of(bar.get_node("%StatusLabel")))
	assert_true(tier.is_ancestor_of(bar.get_tier_up_button()))
	assert_true(tier.is_ancestor_of(bar.get_node("%PowerBar")))
	assert_true(scroll.is_ancestor_of(tier))
	assert_true(scroll.is_ancestor_of(bar.get_preparation()))
	assert_false(scroll.is_ancestor_of(head), "der Kopf scrollt nicht")
	assert_true(action.is_ancestor_of(bar.get_enter_button()))
	assert_true(scroll.follow_focus, "der Fokus bleibt beim Tabben sichtbar")
	assert_eq((bar.get_node("%TierHeading") as Label).text, "Stufe")


func test_the_head_shows_the_portrait_of_the_dungeon_and_its_progress() -> void:
	_build_panel()
	var bar := _open_crypt().get_bar()

	assert_eq(bar.get_portrait().get_portrait().get_clip(), _crypt.portrait_sprite.walk)
	assert_eq(bar.get_status_text(), "Noch keine Stufe geschafft")


# Tastatur


func test_the_start_focus_is_on_enter_and_the_enter_key_enters() -> void:
	_build_panel()
	var window := _open_crypt()
	assert_true(window.get_bar().get_enter_button().has_focus())

	_press(&"ui_accept")

	assert_eq(_requested_scene, _panel.world_scene)
	assert_false(window.is_open())


func test_the_arrow_keys_change_the_tier_while_enter_has_the_focus() -> void:
	_build_panel()
	_clear_tier(2)
	var window := _open_crypt()
	var bar := window.get_bar()
	assert_eq(bar.get_selected_tier(), 2)

	_press(&"ui_right")
	assert_eq(bar.get_selected_tier(), 3)
	_press(&"ui_right")
	assert_eq(bar.get_selected_tier(), 3, "Stufe 3 ist noch nicht geschafft")
	_press(&"ui_left")
	_press(&"ui_left")

	assert_eq(bar.get_selected_tier(), 1)
	assert_true(bar.get_enter_button().has_focus(), "der Fokus bleibt auf der Hauptaktion")
	_press(&"ui_accept")
	assert_eq(DungeonWorld.restart_tier, 1)


func test_the_arrow_keys_also_step_on_the_tier_arrows() -> void:
	_build_panel()
	_clear_tier(2)
	var bar := _open_crypt().get_bar()
	bar.get_tier_down_button().grab_focus()

	_press(&"ui_left")

	assert_eq(bar.get_selected_tier(), 1)
	assert_true(bar.get_tier_down_button().has_focus())


func test_the_tabs_work_with_the_keyboard() -> void:
	_build_panel()
	var window := _open_crypt()
	var tab_buttons := (window.get_node("%Tabs") as UiTabs).get_tab_buttons()
	await get_tree().process_frame
	tab_buttons[0].grab_focus()

	_press(&"ui_right")
	_press(&"ui_accept")

	assert_true(tab_buttons[1].has_focus())
	assert_eq(window.get_selected_tab(), 1)


func test_a_blocked_start_names_its_reason_above_the_button_and_keeps_the_progress() -> void:
	_build_panel(false)
	var window := _open_crypt()
	var bar := window.get_bar()

	var reason := "Lege einen Stab mit einer Fertigkeits-Rune ins aktive Raster."
	assert_true(bar.get_enter_button().disabled)
	assert_eq(bar.get_start_block_text(), reason)
	assert_eq(bar.get_enter_button().tooltip_text, reason)
	assert_eq(bar.get_status_text(), "Noch keine Stufe geschafft")
	var tab_buttons := (window.get_node("%Tabs") as UiTabs).get_tab_buttons()
	assert_true(tab_buttons[0].has_focus(), "gesperrt: Fokus auf dem ersten Reiter")


func test_without_a_block_there_is_no_block_text() -> void:
	_build_panel()

	var bar := _open_crypt().get_bar()

	assert_eq(bar.get_start_block_text(), "")
	assert_false((bar.get_node("%StartBlockLabel") as Label).visible)


func test_the_encyclopedia_button_sits_right_in_the_tab_row() -> void:
	_build_panel()
	var window := _open_crypt()

	var row := window.get_node("%TabRow") as HBoxContainer
	var button := window.get_node("%EncyclopediaButton") as Control

	assert_eq(button.get_parent(), row)
	assert_eq(button.get_index(), row.get_child_count() - 1)
	assert_true(row.is_ancestor_of(window.get_node("%Tabs")))


# Vorbereitung


func test_the_preparation_folds_and_its_header_names_what_is_planned() -> void:
	_build_panel(true, {"wuerfelmarke": 2} as Dictionary[String, int])
	var preparation := _open_crypt().get_preparation()
	preparation.change("wuerfelmarke", 1)
	var toggle := preparation.get_toggle_button()

	toggle.toggled.emit(false)

	assert_false((preparation.get_node("%Content") as Control).visible)
	assert_eq(toggle.text, "Vorbereitung · 1 eingesetzt")
	assert_eq(preparation.get_planned(), {"wuerfelmarke": 1} as Dictionary[String, int])


func test_without_a_plan_the_header_is_just_the_heading() -> void:
	_build_panel()

	var preparation := _open_crypt().get_preparation()

	assert_eq(preparation.get_toggle_button().text, "Vorbereitung")
	assert_true((preparation.get_node("%Content") as Control).visible, "anfangs aufgeklappt")


func test_the_fold_toggles_with_the_keyboard_and_is_remembered() -> void:
	_build_panel()
	var window := _open_crypt()
	var toggle := window.get_preparation().get_toggle_button()
	toggle.grab_focus()

	_press(&"ui_accept")

	assert_false((window.get_preparation().get_node("%Content") as Control).visible)
	window.close()
	_open_crypt()
	assert_false(window.get_preparation().get_toggle_button().button_pressed, "bleibt zu")


func test_plus_and_minus_keep_the_focus_for_the_keyboard() -> void:
	_build_panel(true, {"wuerfelmarke": 2} as Dictionary[String, int])
	var preparation := _open_crypt().get_preparation()
	preparation.get_step_button("wuerfelmarke", 1).grab_focus()

	_press(&"ui_accept")
	_press(&"ui_accept")

	assert_eq(preparation.get_row_texts(), ["Würfelmarke 2 / 2"] as Array[String])
	assert_true(preparation.get_step_button("wuerfelmarke", 1).has_focus())
	await get_tree().process_frame
	_press(&"ui_left")
	_press(&"ui_accept")
	assert_eq(preparation.get_row_texts(), ["Würfelmarke 1 / 2"] as Array[String])
	assert_true(preparation.get_step_button("wuerfelmarke", -1).has_focus())
