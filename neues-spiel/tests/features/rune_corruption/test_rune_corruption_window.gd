extends BagUiTestCase

# Neu (PRD Barriere/Schwarzglut/Verderben 5.1, 6.1, 6.7, Etappe 9): Das Fenster „Schwarzglut“ öffnet
# aus dem Juwelier („Schwarzglut…“, eine Nebenaktion links) als `UiModal` mit zwei Reitern. Beim
# Verderben stehen die fünf Ausgänge mit ihren Chancen offen da, die Hauptaktion nennt gesperrt
# ihren Grund, vor dem Verderben fragt es mit „Abbrechen“ im Fokus nach; danach spielt die Bühne das
# Schauspiel, Esc überspringt es zuerst. Beim Zerlegen stehen auch verderbte Runen in der Liste,
# Runen unter Stufe 3 gesperrt mit Grund. Es passt bei 130 % in die schmalste Fläche.
#
# Erwartete Werte aus den Configs: Gewichte 40/15/10/25/10 (Summe 100), 15 Boni, Überladen bis
# Stufe 4, Verderben kostet 1 Schwarzglut, Zerlegen ab Stufe 3 gibt 1.

const GridsScene = preload("res://src/features/inventory_grid/inventory_grids.tscn")
const INTERFACE_CONFIG_PATH: String = "res://src/config/interface_config.tres"
const STATION: String = "jeweler-1"
const EMBER: String = "black_ember"

var _settings_before: UiSettings
var _weights_before: PackedInt32Array = PackedInt32Array()


func before_each() -> void:
	super.before_each()
	_settings_before = InterfaceService.get_settings()
	InterfaceService.apply_settings(_settings_before.with_reduce_motion(false))


func after_each() -> void:
	InterfaceService.apply_settings(_settings_before)
	if not _weights_before.is_empty():
		_force_outcome(_weights_before)
		_weights_before = PackedInt32Array()
	super.after_each()


## Setzt die Gewichte der fünf Ausgänge (Bonus, Überladen, Umformung, Nichts, Zerbricht).
func _force_outcome(weights: PackedInt32Array) -> void:
	var corruption := game_content.runes.corruption
	if _weights_before.is_empty():
		_weights_before = PackedInt32Array(
			[
				corruption.bonus_weight,
				corruption.overload_weight,
				corruption.transform_weight,
				corruption.nothing_weight,
				corruption.shatter_weight,
			]
		)
	corruption.bonus_weight = weights[0]
	corruption.overload_weight = weights[1]
	corruption.transform_weight = weights[2]
	corruption.nothing_weight = weights[3]
	corruption.shatter_weight = weights[4]


func _rune_id(level: int) -> String:
	return RuneItemDef.support_item_id(&"pierce", level)


func _start(materials: Dictionary[String, int], with_piece: bool = false) -> void:
	var base := new_character_with_inventory({})
	var storage: Array[GridItemEntry] = []
	storage.append_array(base.storage_grid)
	storage.append(GridItemEntry.create(STATION, "station_jeweler", 6, 2, 0))
	var save := base.with_holdings(base.holdings.with_storage_grid(storage))
	if with_piece:
		save = SaveFixture.with_corrupted_piece(save, &"heavy_ember", 3, game_content, &"loner")
	start_game_with(
		save.with_holdings(SaveFixture.holdings_with(materials, game_content, save.holdings))
	)


func _open_jeweler() -> JewelerWindowContent:
	var grids := add_child_autofree(GridsScene.instantiate()) as InventoryGrids
	(grids.get_node("%StorageBoard") as ItemGridBoard).bag_open_requested.emit(STATION)
	var manager := grids.get_node("%WindowManager") as InventoryWindowManager
	var window := manager.get_open_window(StringName(STATION))
	return window.get_content().get_child(0) as JewelerWindowContent


func _open() -> RuneCorruptionPanel:
	var jeweler := _open_jeweler()
	(jeweler.get_node("ButtonRow/CorruptionButton") as Button).pressed.emit()
	return jeweler.get_corruption_panel()


func _config() -> RuneCorruptionUiConfig:
	return load("res://src/config/runes/corruption/rune_corruption_ui_config.tres")


func _press_escape() -> void:
	for is_pressed: bool in [true, false]:
		var escape := InputEventKey.new()
		escape.keycode = KEY_ESCAPE
		escape.physical_keycode = KEY_ESCAPE
		escape.pressed = is_pressed
		get_viewport().push_input(escape)


func _count(item_id: String) -> int:
	return GameState.save_data.holdings.count_of(item_id)


# Rahmen


func test_the_window_opens_from_the_jeweler_as_a_modal_with_two_tabs() -> void:
	_start({_rune_id(1): 2})
	var jeweler := _open_jeweler()
	var open_button := jeweler.get_node("ButtonRow/CorruptionButton") as Button
	var craft_button := jeweler.get_node("%CraftButton") as Button

	open_button.pressed.emit()

	assert_eq(open_button.text, "Schwarzglut…")
	assert_ne(open_button.theme_type_variation, &"PrimaryButton", "eine Nebenaktion")
	assert_lt(open_button.get_index(), craft_button.get_index() - 1, "links, vor dem Abstand")
	var modal := jeweler.get_corruption_modal()
	assert_true(modal.is_open())
	assert_eq(modal.title, "Schwarzglut")
	var tabs := jeweler.get_corruption_panel().get_node("%Tabs") as UiTabs
	var titles: Array[String] = []
	for tab_button in tabs.get_tab_buttons():
		titles.append(tab_button.text)
	assert_eq(titles, ["Verderben", "Zerlegen"] as Array[String])
	assert_eq(jeweler.get_corruption_panel().get_mode(), RuneCorruptionPanel.Mode.CORRUPT)


func test_the_encyclopedia_button_sits_top_right_on_the_corruption_page() -> void:
	_start({_rune_id(1): 2})
	var panel := _open()

	var head_row := panel.get_node("%HeadRow") as HBoxContainer
	var button := panel.get_node("%EncyclopediaButton") as EncyclopediaButton
	assert_eq(head_row.get_index(), 0)
	assert_eq(button.get_index(), head_row.get_child_count() - 1)
	assert_eq(button.page, InfoSection.Category.CORRUPTION)


# Verderben


func test_the_five_outcomes_stand_with_their_chances() -> void:
	_start({_rune_id(1): 2, EMBER: 1})
	var panel := _open()

	assert_eq(
		panel.get_chance_texts(),
		(
			[
				"40 %  Zusatzbonus – einer von 15 Boni",
				"15 %  Überladen – eine Stufe höher (bis Stufe 4)",
				"10 %  Umformung – eine andere Rune derselben Stufe",
				"25 %  Nichts – nur verderbt",
				"10 %  Zerbricht – die Rune ist weg",
			]
			as Array[String]
		)
	)
	assert_true((panel.get_node("%WarningLabel") as Label).visible)
	assert_eq(
		(panel.get_node("%WarningLabel") as Label).text, "Das lässt sich nicht rückgängig machen."
	)


func test_without_black_ember_the_main_action_names_why() -> void:
	_start({_rune_id(1): 2})
	var panel := _open()

	assert_true(panel.get_action_button().disabled)
	assert_eq(panel.get_action_button().text, "Verderben · 1 Schwarzglut")
	assert_string_contains(panel.get_block_text(), "Schwarzglut")


func test_corrupting_asks_first_with_the_focus_on_cancel() -> void:
	_start({_rune_id(1): 2, EMBER: 1})
	var panel := _open()
	assert_false(panel.get_action_button().disabled)

	panel.get_action_button().pressed.emit()

	assert_true((panel.get_node("%Confirm") as Control).visible)
	assert_true((panel.get_node("%CancelButton") as Button).has_focus())
	assert_eq((panel.get_node("%ConfirmButton") as Button).theme_type_variation, &"DangerButton")
	assert_string_contains((panel.get_node("%ConfirmLabel") as Label).text, "10 %")
	assert_eq(_count(EMBER), 1, "noch nichts verbraucht")


func test_confirming_corrupts_plays_the_show_and_then_names_the_result() -> void:
	_start({_rune_id(1): 2, EMBER: 1})
	var panel := _open()
	panel.get_action_button().pressed.emit()

	(panel.get_node("%ConfirmButton") as Button).pressed.emit()

	assert_eq(_count(EMBER), 0)
	assert_eq(_count(_rune_id(1)), 1)
	assert_true(panel.get_stage().is_running())
	assert_true(panel.get_action_button().disabled, "nicht während des Schauspiels")
	assert_eq(panel.get_result_text(), _config().skip_hint_text)
	panel.get_stage().skip()
	assert_ne(panel.get_result_text(), _config().skip_hint_text)
	assert_ne(panel.get_result_text(), "")


func test_escape_skips_the_show_then_closes_the_window_then_the_jeweler() -> void:
	_start({_rune_id(1): 2, EMBER: 1})
	var jeweler := _open_jeweler()
	jeweler.open_corruption()
	var panel := jeweler.get_corruption_panel()
	panel.get_action_button().pressed.emit()
	(panel.get_node("%ConfirmButton") as Button).pressed.emit()
	var manager := jeweler.find_parent("WindowManager") as InventoryWindowManager

	_press_escape()

	assert_false(panel.get_stage().is_running(), "das erste Esc überspringt")
	assert_true(jeweler.get_corruption_modal().is_open())

	_press_escape()

	assert_false(jeweler.get_corruption_modal().is_open(), "das zweite schließt das Fenster")
	assert_not_null(manager.get_open_window(StringName(STATION)), "der Juwelier bleibt offen")

	_press_escape()

	assert_null(manager.get_open_window(StringName(STATION)))


func test_the_corrupt_list_names_what_to_do_without_runes() -> void:
	_start({EMBER: 1})
	var panel := _open()

	assert_eq(panel.get_list_texts(), [] as Array[String])
	assert_true((panel.get_node("%EmptyLabel") as Label).visible)
	assert_true(panel.get_action_button().disabled)
	assert_eq(panel.get_block_text(), _config().choose_rune_text)


# Zerlegen


func test_dismantle_lists_pieces_and_locks_runes_below_level_three() -> void:
	_start({_rune_id(1): 2, _rune_id(3): 1}, true)
	var panel := _open()

	panel.select_mode(RuneCorruptionPanel.Mode.DISMANTLE)

	var texts := panel.get_list_texts()
	assert_eq(texts.size(), 3, str(texts))
	assert_string_ends_with(texts[0], "(ab Stufe 3)")
	assert_string_contains(texts[2], "Einzelgängerin", "die verderbte Rune mit Bonus")
	assert_eq(panel.get_chance_texts(), [] as Array[String], "keine Chancen beim Zerlegen")
	assert_false((panel.get_node("%WarningLabel") as Label).visible)
	assert_eq(panel.get_action_button().text, "Zerlegen · ergibt 1 Schwarzglut")


func test_dismantling_a_rune_gives_black_ember() -> void:
	_start({_rune_id(3): 1})
	var panel := _open()
	panel.select_mode(RuneCorruptionPanel.Mode.DISMANTLE)
	panel.select_rune(_rune_id(3))

	panel.get_action_button().pressed.emit()
	(panel.get_node("%ConfirmButton") as Button).pressed.emit()

	assert_eq(_count(EMBER), 1)
	assert_eq(_count(_rune_id(3)), 0)
	assert_eq(panel.get_result_text(), "+1 Schwarzglut")


func test_dismantling_a_piece_removes_it_and_its_data() -> void:
	_start({}, true)
	var panel := _open()
	panel.select_mode(RuneCorruptionPanel.Mode.DISMANTLE)

	panel.get_action_button().pressed.emit()
	(panel.get_node("%ConfirmButton") as Button).pressed.emit()

	assert_eq(_count(EMBER), 1)
	assert_null(GameState.get_corrupted_runes().get_rune("corrupted-rune-0"))


# Skalierung (G9)


func _narrowest_body_width(modal: UiModal) -> float:
	var interface := load(INTERFACE_CONFIG_PATH) as InterfaceConfig
	var largest_scale := interface.base_content_scale * interface.max_percent / 100.0
	var margins := 2.0 * modal.get_theme_constant(&"margin_left", &"ModalMargin")
	var panel_style := modal.get_theme_stylebox(&"panel", &"ModalPanel")
	return 1920.0 / largest_scale - margins - panel_style.get_minimum_size().x


func test_the_widest_content_fits_the_narrowest_window_at_the_largest_ui_size() -> void:
	_start({_rune_id(1): 2, _rune_id(3): 1, EMBER: 1}, true)
	var jeweler := _open_jeweler()
	jeweler.open_corruption()
	var panel := jeweler.get_corruption_panel()
	panel.get_action_button().pressed.emit()
	await wait_frames(2)

	assert_lte(
		panel.get_combined_minimum_size().x, _narrowest_body_width(jeweler.get_corruption_modal())
	)


func test_the_bonus_result_fits_the_narrowest_window_at_the_largest_ui_size() -> void:
	_force_outcome(PackedInt32Array([100, 0, 0, 0, 0]))
	_start({_rune_id(1): 2, EMBER: 1})
	var jeweler := _open_jeweler()
	jeweler.open_corruption()
	var panel := jeweler.get_corruption_panel()
	panel.get_action_button().pressed.emit()
	(panel.get_node("%ConfirmButton") as Button).pressed.emit()
	panel.get_stage().skip()
	await wait_frames(2)

	assert_string_starts_with(panel.get_result_text(), "Zusatzbonus: ")
	assert_lte(
		panel.get_combined_minimum_size().x, _narrowest_body_width(jeweler.get_corruption_modal())
	)


func test_after_shattering_the_stage_shows_no_rune_and_no_level() -> void:
	_force_outcome(PackedInt32Array([0, 0, 0, 0, 100]))
	_start({_rune_id(1): 2, EMBER: 1})
	var panel := _open()
	panel.get_action_button().pressed.emit()
	(panel.get_node("%ConfirmButton") as Button).pressed.emit()

	panel.get_stage().skip()

	assert_null(panel.get_stage().get_shown_item())
	assert_eq(panel.get_stage().get_level_text(), "")
	assert_eq(panel.get_result_text(), _config().result_shatter_text)
	assert_eq(
		(panel.get_node("%ResultLabel") as Label).get_theme_color(&"font_color"),
		panel.get_theme_color(&"font_color", &"DangerLabel"),
		"ein Verlust, keine gute Nachricht"
	)
