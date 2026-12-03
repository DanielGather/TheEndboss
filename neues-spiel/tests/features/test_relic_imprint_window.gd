extends BagUiTestCase

# Neu (PRD GUI-Untermenüs P13): Das Fenster „Prägen“ nach den gemeinsamen Kriterien. Es öffnet aus
# dem Juwelier („Prägen…“) als `UiModal` in der Mitte; oben rechts steht der Enzyklopädie-Knopf
# (Seite Relikte, G11); ein Item ist vorgewählt (G7), die Tastatur steht auf dem nächsten Schritt
# (G5); „Prägen“ bleibt sichtbar und nennt gesperrt den Grund (G6); Leeren fragt mit „Abbrechen“ im
# Fokus nach (G2); Esc schließt erst die Rückfrage, dann „Prägen“, dann den Juwelier; die
# Dev-Knöpfe stehen in einer eingeklappten Zeile (G12); das Fenster passt bei 130 % in die schmalste
# Fläche (G9).
#
# Erwartete Werte: Kupferhut (`iron_hat`) und Kupferring haben 1 Sockel, ab Meisterwerk 2;
# Glutsplitter ist 1×1, Seherauge 1×2 (braucht 2 Sockel).

const GridsScene = preload("res://src/features/inventory_grid/inventory_grids.tscn")
const INTERFACE_CONFIG_PATH: String = "res://src/config/interface_config.tres"
const STATION: String = "jeweler-1"
const IMPRINT_HAT: String = "hat-1"
const IMPRINT_RING: String = "ring-1"
const IMPRINT_AMULET: String = "amulet-1"


func _start(with_items: bool = true, with_relics: bool = true) -> void:
	var base := new_character_with_inventory({"ingot_copper": 40})
	var storage: Array[GridItemEntry] = []
	storage.append_array(base.storage_grid)
	storage.append(GridItemEntry.create(STATION, "station_jeweler", 6, 2, 0))
	if with_items:
		storage.append(GridItemEntry.create(IMPRINT_HAT, "iron_hat", 0, 9, 0))
		storage.append(GridItemEntry.create(IMPRINT_RING, "copper_ring", 2, 9, 0))
		storage.append(GridItemEntry.create(IMPRINT_AMULET, "deathknight_amulet", 4, 9, 0))
	var holdings := base.holdings.with_storage_grid(storage)
	if not with_items:
		# Der neue Charakter trägt einen Kupferhut (1 Sockel); ohne Items nehmen wir ihn weg.
		holdings = holdings.with_active_grid(_without_hats(holdings.active_grid))
		holdings = holdings.with_storage_grid(_without_hats(holdings.storage_grid))
	start_game_with(base.with_holdings(holdings))
	if with_relics:
		GameState.add_debug_relic("seherauge", 1.0)
		GameState.add_debug_relic("glutsplitter", 0.7)


func _without_hats(entries: Array[GridItemEntry]) -> Array[GridItemEntry]:
	var kept: Array[GridItemEntry] = []
	for entry in entries:
		if entry.item_id != "iron_hat":
			kept.append(entry)
	return kept


func _open_jeweler() -> JewelerWindowContent:
	var grids := add_child_autofree(GridsScene.instantiate()) as InventoryGrids
	(grids.get_node("%StorageBoard") as ItemGridBoard).bag_open_requested.emit(STATION)
	var manager := grids.get_node("%WindowManager") as InventoryWindowManager
	var window := manager.get_open_window(StringName(STATION))
	return window.get_content().get_child(0) as JewelerWindowContent


func _open() -> RelicImprintPanel:
	var jeweler := _open_jeweler()
	(jeweler.get_node("ButtonRow/ImprintButton") as Button).pressed.emit()
	return jeweler.get_imprint_panel()


func _button_with_text(root: Node, text: String) -> Button:
	for child in root.find_children("*", "Button", true, false):
		if (child as Button).text == text:
			return child as Button
	return null


func _press_escape() -> void:
	for is_pressed: bool in [true, false]:
		var escape := InputEventKey.new()
		escape.keycode = KEY_ESCAPE
		escape.physical_keycode = KEY_ESCAPE
		escape.pressed = is_pressed
		get_viewport().push_input(escape)


func _config() -> RelicImprintConfig:
	return game_content.relic_imprint


# Rahmen und Kopfzeile


func test_imprint_opens_as_a_modal_with_the_title_in_its_head() -> void:
	_start()
	var jeweler := _open_jeweler()

	jeweler.open_imprint()

	var modal: UiModal = jeweler.get_imprint_modal()
	assert_not_null(modal)
	assert_true(modal.is_open())
	assert_eq(modal.title, _config().title)
	assert_true(modal.is_ancestor_of(jeweler.get_imprint_panel()))


func test_the_encyclopedia_button_sits_top_right_and_opens_the_relic_page() -> void:
	_start()
	var panel := _open()

	var head_row := panel.get_node("%HeadRow") as HBoxContainer
	var button := panel.get_node("%EncyclopediaButton") as EncyclopediaButton
	assert_eq(head_row.get_index(), 0, "ganz oben")
	assert_eq(button.get_parent(), head_row)
	assert_eq(button.get_index(), head_row.get_child_count() - 1, "rechts")
	assert_eq(
		(head_row.get_child(button.get_index() - 1) as Control).size_flags_horizontal,
		Control.SIZE_EXPAND_FILL,
		"ein Abstand schiebt ihn nach rechts"
	)
	assert_eq(button.page, InfoSection.Category.RELICS)


func test_the_panel_has_no_fixed_minimum_size() -> void:
	_start()
	var panel := _open()

	assert_eq(panel.custom_minimum_size, Vector2.ZERO)


# Vorwahl, Fokus und Hauptaktion


func test_an_item_with_a_free_socket_is_preselected() -> void:
	_start()
	var panel := _open()

	assert_ne(panel.get_selected_item_id(), "", "das erste Item mit freiem Sockel")
	assert_false((panel.get_node("%DetailName") as Label).text.is_empty())


func test_the_imprint_button_is_visible_and_names_its_reason_before_a_relic_is_chosen() -> void:
	_start()
	var panel := _open()

	var button := panel.get_imprint_button()
	var reason := panel.get_node("%BlockLabel") as Label
	assert_true(button.visible)
	assert_true(button.disabled)
	assert_eq(button.text, _config().imprint_button_text, "ohne Kosten, solange nichts gewählt ist")
	assert_true(reason.visible)
	assert_eq(reason.text, _config().choose_relic_text)


func test_the_start_focus_is_on_the_first_fitting_relic() -> void:
	_start()
	var panel := _open()

	var focused := get_viewport().gui_get_focus_owner() as Button
	assert_not_null(focused)
	assert_string_starts_with(focused.text, "Glutsplitter", "Seherauge passt nicht (1 Sockel)")


func test_choosing_a_relic_moves_the_focus_to_imprint_and_hides_the_reason() -> void:
	_start()
	var panel := _open()

	panel.select_relic("relic-1")

	assert_false(panel.get_imprint_button().disabled)
	assert_true(panel.get_imprint_button().has_focus())
	assert_false((panel.get_node("%BlockLabel") as Label).visible)


func test_after_imprinting_the_focus_stays_in_the_window() -> void:
	_start()
	var panel := _open()
	panel.select_relic("relic-1")

	panel.get_imprint_button().pressed.emit()

	var focused := get_viewport().gui_get_focus_owner()
	assert_not_null(focused)
	assert_true(panel.is_ancestor_of(focused))


# Rückfrage und Esc


func test_clearing_asks_with_the_focus_on_cancel_and_a_danger_button() -> void:
	_start()
	GameState.imprint_relic(IMPRINT_HAT, "relic-1")
	var panel := _open()
	panel.select_item(IMPRINT_HAT)

	_button_with_text(panel, _config().clear_button_text).pressed.emit()

	assert_true((panel.get_node("%Confirm") as Control).visible)
	assert_true((panel.get_node("%CancelButton") as Button).has_focus())
	assert_eq((panel.get_node("%ConfirmButton") as Button).theme_type_variation, &"DangerButton")


func test_escape_closes_the_question_then_the_window_then_the_jeweler() -> void:
	_start()
	GameState.imprint_relic(IMPRINT_HAT, "relic-1")
	var jeweler := _open_jeweler()
	var open_button := jeweler.get_node("ButtonRow/ImprintButton") as Button
	open_button.pressed.emit()
	var panel := jeweler.get_imprint_panel()
	panel.select_item(IMPRINT_HAT)
	_button_with_text(panel, _config().clear_button_text).pressed.emit()
	var manager := jeweler.find_parent("WindowManager") as InventoryWindowManager

	_press_escape()

	assert_false((panel.get_node("%Confirm") as Control).visible, "das erste Esc: Rückfrage")
	assert_true(jeweler.get_imprint_modal().is_open())
	assert_eq(GameState.get_relics().get_sockets(IMPRINT_HAT).size(), 1, "nichts zerstört")

	_press_escape()

	assert_false(jeweler.get_imprint_modal().is_open(), "das zweite Esc schließt „Prägen“")
	assert_not_null(manager.get_open_window(StringName(STATION)), "der Juwelier bleibt offen")
	assert_true(open_button.has_focus(), "die Tastatur steht wieder auf „Prägen…“")

	_press_escape()

	assert_null(manager.get_open_window(StringName(STATION)), "das dritte Esc schließt ihn")


func test_closing_the_window_drops_an_open_question() -> void:
	_start()
	GameState.imprint_relic(IMPRINT_HAT, "relic-1")
	var jeweler := _open_jeweler()
	jeweler.open_imprint()
	var panel := jeweler.get_imprint_panel()
	panel.select_item(IMPRINT_HAT)
	_button_with_text(panel, _config().clear_button_text).pressed.emit()
	var manager := jeweler.find_parent("WindowManager") as InventoryWindowManager

	jeweler.get_imprint_modal().close()

	assert_false((panel.get_node("%Confirm") as Control).visible, "die Rückfrage geht mit")
	_press_escape()
	assert_null(
		manager.get_open_window(StringName(STATION)), "das nächste Esc schließt den Juwelier"
	)
	assert_eq(GameState.get_relics().get_sockets(IMPRINT_HAT).size(), 1, "nichts zerstört")


# Leerzustände


func test_without_relics_the_list_says_where_relics_come_from() -> void:
	_start(true, false)
	var panel := _open()

	assert_eq(panel.get_relic_texts(), [_config().no_relics_text] as Array[String])
	assert_string_contains(_config().no_relics_text, "Truhen")


func test_without_items_the_list_names_the_next_step_and_nothing_is_chosen() -> void:
	_start(false)
	var panel := _open()

	assert_eq(panel.get_item_texts(), [_config().no_items_text] as Array[String])
	assert_eq(panel.get_selected_item_id(), "")
	assert_true((panel.get_node("%EncyclopediaButton") as Button).has_focus())


# Dev-Knöpfe (G12)


func test_the_dev_controls_sit_in_a_collapsed_row_at_the_end() -> void:
	_start()
	var panel := _open()

	var debug_box := panel.get_node("%DebugBox") as Control
	assert_eq(debug_box.get_index(), panel.get_child_count() - 1, "ganz unten")
	assert_true(debug_box.is_ancestor_of(panel.get_node("%DevFreeCheck")))
	assert_true(debug_box.is_ancestor_of(panel.get_node("%DevClearButton")))
	assert_false((panel.get_node("%DevRow") as Control).visible, "eingeklappt")

	(panel.get_node("%DevToggle") as Button).toggled.emit(true)

	assert_true((panel.get_node("%DevRow") as Control).visible)


# Skalierung (G9)


## Die logische Breite des Fensters bei 16:9 (Stretch `expand`: 1920 breit) und der größten
## UI-Größe, abzüglich der Ränder um das Fenster und seines Innenabstands.
func _narrowest_body_width(modal: UiModal) -> float:
	var interface := load(INTERFACE_CONFIG_PATH) as InterfaceConfig
	var largest_scale := interface.base_content_scale * interface.max_percent / 100.0
	var margins := 2.0 * modal.get_theme_constant(&"margin_left", &"ModalMargin")
	var panel_style := modal.get_theme_stylebox(&"panel", &"ModalPanel")
	return 1920.0 / largest_scale - margins - panel_style.get_minimum_size().x


func test_the_widest_content_fits_the_narrowest_window_at_the_largest_ui_size() -> void:
	# Breiteste Lage: ein geprägter Sockel mit drei Knöpfen, ein Relikt mit Grund (passt nicht),
	# Umprägen mit dem längsten Namen als Ziel im Knopf und die Rückfrage.
	_start()
	GameState.imprint_relic(IMPRINT_HAT, "relic-1")
	var jeweler := _open_jeweler()
	jeweler.open_imprint()
	var panel := jeweler.get_imprint_panel()
	panel.select_item(IMPRINT_HAT)
	_button_with_text(panel, _config().remint_button_text).pressed.emit()
	panel.select_item(IMPRINT_AMULET)
	_button_with_text(panel, _config().clear_button_text).pressed.emit()
	await wait_frames(2)

	assert_string_contains(panel.get_imprint_button().text, "Todesritter")
	assert_lte(
		panel.get_combined_minimum_size().x, _narrowest_body_width(jeweler.get_imprint_modal())
	)


func test_a_misfit_relic_reason_does_not_widen_the_window() -> void:
	_start()
	var jeweler := _open_jeweler()
	jeweler.open_imprint()
	var panel := jeweler.get_imprint_panel()
	await wait_frames(2)

	assert_has(panel.get_relic_texts(), "Seherauge (braucht 2 freie Sockel)")
	assert_lte(
		panel.get_combined_minimum_size().x, _narrowest_body_width(jeweler.get_imprint_modal())
	)
