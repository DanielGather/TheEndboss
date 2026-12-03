extends UiStateTestCase

# Neu (PRD GUI-Untermenüs P12): das Fenster „Runen im Stab“ und „Rune wählen“ nach den gemeinsamen
# Kriterien. Der Enzyklopädie-Knopf steht oben rechts in einer Kopfzeile (G11), auch ohne Stab;
# beim Öffnen liegt die Tastatur auf dem ersten Platz (G5); Esc schließt erst „Rune wählen“, dann
# das Fenster; beide Fenster passen bei der größten UI-Größe in die schmalste Fläche (G9).
#
# Erwartete Werte: Runenzepter des Todesritters mit 4 Plätzen für Unterstützungs-Runen (der Stab
# mit den meisten Plätzen, also die breiteste Zeile).

const PanelScene = preload("res://src/features/runes/rune_panel.tscn")
const ButtonScene = preload("res://src/features/runes/rune_window_button.tscn")
const INTERFACE_CONFIG_PATH: String = "res://src/config/interface_config.tres"
const MODAL_CONFIG_PATH: String = "res://src/config/small_modal_ui_config.tres"
const STAFF: String = "staff-1"
const WIDEST_STAFF: String = "deathknight_rune_staff"


func _character(runes: Dictionary[String, int], with_staff: bool = true) -> SaveData:
	var active: Array[GridItemEntry] = []
	if with_staff:
		active.append(GridItemEntry.create(STAFF, WIDEST_STAFF, 0, 0, 0))
	var holdings := SaveFixture.holdings_with(runes, game_content, ItemHoldings.create(active, []))
	var save_data := SaveData.create_new(game_content).with_holdings(holdings)
	var rune_sets: Dictionary[String, StaffRuneSet] = {STAFF: StaffRuneSet.create(&"fireball")}
	return save_data.with_meta_progression(
		save_data.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
	)


func _build_panel(is_embedded: bool = false) -> RunePanel:
	var panel := PanelScene.instantiate() as RunePanel
	panel.is_embedded = is_embedded
	add_child_autofree(panel)
	panel.show_staff(STAFF)
	return panel


func _build_window() -> RuneWindowButton:
	return add_child_autofree(ButtonScene.instantiate()) as RuneWindowButton


func _press_escape() -> void:
	for is_pressed: bool in [true, false]:
		var escape := InputEventKey.new()
		escape.keycode = KEY_ESCAPE
		escape.physical_keycode = KEY_ESCAPE
		escape.pressed = is_pressed
		get_viewport().push_input(escape)


## Die logische Breite eines Fensters bei 16:9 (Stretch `expand`: 1920 breit) und der größten
## UI-Größe, abzüglich der Ränder um das Fenster und seines Innenabstands.
func _narrowest_body_width(modal: UiModal) -> float:
	var interface := load(INTERFACE_CONFIG_PATH) as InterfaceConfig
	var largest_scale := interface.base_content_scale * interface.max_percent / 100.0
	var margins := 2.0 * modal.get_theme_constant(&"margin_left", &"ModalMargin")
	var panel_style := modal.get_theme_stylebox(&"panel", &"ModalPanel")
	return 1920.0 / largest_scale - margins - panel_style.get_minimum_size().x


# Enzyklopädie-Knopf (G11)


func test_the_encyclopedia_button_sits_at_the_right_of_the_head_row_above_the_slots() -> void:
	start_game_with(_character({}))
	var panel := _build_panel()

	var head_row := panel.get_node("%HeadRow") as Control
	var button := panel.get_node("%EncyclopediaButton") as Control

	assert_eq(button.get_parent(), head_row)
	assert_eq(head_row.get_child(head_row.get_child_count() - 1), button, "ganz rechts")
	assert_eq(panel.get_child(0), head_row, "ganz oben")
	assert_eq((panel.get_node("%StaffNameLabel") as Node).get_parent(), head_row, "links der Name")
	assert_true(button.visible)


func test_without_a_staff_the_encyclopedia_button_stays_reachable() -> void:
	start_game_with(_character({}, false))
	var panel := PanelScene.instantiate() as RunePanel
	panel.follows_active_staff = true
	add_child_autofree(panel)

	assert_true(panel.is_no_staff_hint_visible())
	assert_true((panel.get_node("%HeadRow") as Control).visible)
	var button := panel.get_node("%EncyclopediaButton") as Control
	assert_true(button.visible)
	assert_false((panel.get_node("%StaffNameLabel") as Control).visible)
	panel.size.x = 600.0
	await wait_frames(2)
	assert_almost_eq(button.get_global_rect().end.x, panel.get_global_rect().end.x, 1.0, "rechts")


func test_inside_the_upgrade_panel_there_is_no_head_row() -> void:
	# Name und Enzyklopädie stehen dort schon im Kopf des Verbessern-Fensters.
	start_game_with(_character({}))

	var panel := _build_panel(true)

	assert_false((panel.get_node("%HeadRow") as Control).visible)


func test_the_picker_has_its_encyclopedia_button_at_the_top_right() -> void:
	start_game_with(_character({"rune_pierce_2": 1}))
	var picker := _build_panel().get_picker()

	var head_row := picker.get_node("%HeadRow") as Control
	var button := picker.get_node("%EncyclopediaButton") as Control

	assert_eq(button.get_parent(), head_row)
	assert_eq(head_row.get_child(head_row.get_child_count() - 1), button, "ganz rechts")
	assert_eq(head_row.get_parent().get_child(0), head_row, "ganz oben im Fenster")


# Tastatur (G5)


func test_opening_the_window_puts_the_keyboard_on_the_skill_slot() -> void:
	start_game_with(_character({}))
	var window := _build_window()

	window.pressed.emit()

	assert_true(window.get_rune_panel().get_skill_slot().has_focus())


func test_without_a_staff_the_keyboard_starts_on_the_encyclopedia_button() -> void:
	start_game_with(_character({}, false))
	var window := _build_window()

	window.pressed.emit()

	assert_true((window.get_rune_panel().get_node("%EncyclopediaButton") as Control).has_focus())


func test_escape_closes_the_picker_first_and_then_the_window() -> void:
	start_game_with(_character({"rune_pierce_2": 1}))
	var window := _build_window()
	window.pressed.emit()
	var panel := window.get_rune_panel()
	panel.get_support_slots()[0].pressed.emit()

	_press_escape()

	assert_false(panel.get_picker().is_open(), "das erste Esc schließt „Rune wählen“")
	assert_true(window.is_open(), "das Fenster bleibt offen")
	assert_true(panel.get_support_slots()[0].has_focus(), "die Tastatur steht wieder am Platz")

	_press_escape()

	assert_false(window.is_open(), "das zweite Esc schließt das Fenster")


# Skalierung (G9)


func test_the_widest_staff_fits_the_narrowest_window_at_the_largest_ui_size() -> void:
	start_game_with(_character({}))
	var window := _build_window()
	window.pressed.emit()
	await wait_frames(2)

	var panel := window.get_rune_panel()

	assert_eq(panel.get_support_slots().size(), 4, "der Stab mit den meisten Plätzen")
	assert_lte(
		panel.get_combined_minimum_size().x, _narrowest_body_width(window.get_node("%Modal"))
	)


func test_the_picker_with_the_longest_rows_fits_the_narrowest_window() -> void:
	# Glutbersten hat die längste Wirkung, Durchbohren den Knopf „Verschmelzen“ daneben.
	start_game_with(_character({"rune_burst_1": 3, "rune_pierce_1": 3}))
	var panel := _build_panel()
	panel.get_support_slots()[0].pressed.emit()
	await wait_frames(2)

	var picker := panel.get_picker()
	var body := (picker.get_node("%Modal") as UiModal).get_body()

	assert_eq(picker.get_list_rows().size(), 2)
	assert_lte(body.get_combined_minimum_size().x, _narrowest_body_width(picker.get_node("%Modal")))


# Im Verbessern-Fenster (Fehler 03.12.: der breiteste Stab schob die Charakter-Seite über den Rand)


func test_embedded_slots_wrap_so_the_widest_staff_does_not_widen_the_upgrade_panel() -> void:
	start_game_with(_character({}))
	var panel := _build_panel(true)
	await wait_frames(2)

	var widest_column := 0.0
	for slot in panel.get_support_slots():
		widest_column = maxf(
			widest_column, (slot.get_parent() as Control).get_combined_minimum_size().x
		)

	assert_eq(panel.get_support_slots().size(), 4, "der Stab mit den meisten Plätzen")
	assert_lte(panel.get_combined_minimum_size().x, widest_column, "die Plätze brechen um")


func test_the_window_keeps_all_slots_in_one_row() -> void:
	start_game_with(_character({}))
	var window := _build_window()
	window.pressed.emit()
	await wait_frames(2)

	var panel := window.get_rune_panel()
	var skill_top := panel.get_skill_slot().global_position.y

	for slot in panel.get_support_slots():
		assert_almost_eq(slot.global_position.y, skill_top, 0.5, "alle Plätze in einer Reihe")
