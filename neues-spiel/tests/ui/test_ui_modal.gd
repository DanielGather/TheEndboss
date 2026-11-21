extends GutTest

# Neu, ohne TS-Vorlage (PRD UI-Überarbeitung, Etappe 6): `UiModal` ist ein Fenster über dem
# abgedunkelten Spiel mit Titel, Schließen-Knopf (✕) und Inhalt. Es zoomt weich auf und zu
# (`UiMotion`); Esc, ✕ und ein Klick daneben schließen es; es läuft auch in der Pause. Den Inhalt
# hängt die einbindende Szene als Kinder ein, das Fenster verschiebt ihn in seinen Inhaltsbereich.

const ModalScene = preload("res://src/ui/ui_modal.tscn")

var _modal: UiModal
var _content: Label


func before_each() -> void:
	InterfaceService.setup(InterfaceService.interface_config)
	_modal = ModalScene.instantiate() as UiModal
	_content = Label.new()
	_content.name = "Content"
	_modal.add_child(_content)
	add_child_autofree(_modal)


func after_each() -> void:
	InterfaceService.setup(InterfaceService.interface_config)


func _reduce_motion() -> void:
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_motion(true))


func _escape() -> InputEventAction:
	var escape := InputEventAction.new()
	escape.action = &"ui_cancel"
	escape.pressed = true
	return escape


func test_the_content_moves_into_the_body() -> void:
	assert_eq(_content.get_parent(), _modal.get_body())


func test_the_window_is_closed_and_runs_while_paused() -> void:
	assert_false(_modal.is_open())
	assert_false(_modal.visible)
	assert_eq(_modal.process_mode, Node.PROCESS_MODE_ALWAYS)


func test_the_title_is_shown() -> void:
	_modal.title = "Warlock"

	assert_eq((_modal.get_node("%TitleLabel") as Label).text, "Warlock")


func test_the_close_button_has_the_symbol_and_tooltip_of_the_config() -> void:
	var close_button := _modal.get_node("%CloseButton") as Button

	assert_eq(close_button.icon, _modal.ui_config.close_icon)
	assert_eq(close_button.tooltip_text, _modal.ui_config.close_tooltip)


func test_opening_shows_the_window_and_zooms_it_in() -> void:
	_modal.open()

	assert_true(_modal.is_open())
	assert_true(_modal.visible)
	assert_lt((_modal.get_node("%Panel") as Control).scale.x, 1.0)


func test_the_close_button_closes_and_reports_it() -> void:
	_reduce_motion()
	_modal.open()
	watch_signals(_modal)

	(_modal.get_node("%CloseButton") as Button).pressed.emit()

	assert_false(_modal.is_open())
	assert_false(_modal.visible)
	assert_signal_emitted(_modal, "closed")


func test_escape_closes_the_open_window() -> void:
	_modal.open()

	_modal._unhandled_input(_escape())

	assert_false(_modal.is_open())


func test_escape_does_nothing_while_closed() -> void:
	watch_signals(_modal)

	_modal._unhandled_input(_escape())

	assert_signal_not_emitted(_modal, "closed")


func test_a_click_beside_the_window_closes_it() -> void:
	_modal.open()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true

	(_modal.get_node("%Dimmer") as Control).gui_input.emit(click)

	assert_false(_modal.is_open())


func test_it_hides_only_after_zooming_out() -> void:
	_modal.open()

	_modal.close()

	assert_true(_modal.visible, "zoomt noch zu")
	var motion := InterfaceService.interface_config.motion
	await wait_seconds(motion.window_close_duration_s + 0.1)
	assert_false(_modal.visible)


func test_without_an_accent_there_is_no_line_under_the_header() -> void:
	assert_false((_modal.get_node("%AccentLine") as Control).visible)


func test_an_accent_shows_a_line_under_the_header_in_that_color() -> void:
	# Regel 14: Der Fensterkopf trägt die Akzentfarbe des Inhalts.
	_modal.set_accent(Color8(0x9b, 0x6c, 0xe8))

	var accent_line := _modal.get_node("%AccentLine") as ColorRect
	assert_true(accent_line.visible)
	assert_eq(accent_line.color, Color8(0x9b, 0x6c, 0xe8))


func test_on_a_big_screen_the_window_stays_at_its_largest_size_in_the_middle() -> void:
	# PRD UI-Überarbeitung (Etappe 12, Durchsicht 2560 × 1440): sonst wird das Fenster riesig.
	var largest := _modal.ui_config.max_panel_size_px
	_modal.set_anchors_preset(Control.PRESET_TOP_LEFT)

	_modal.size = largest + Vector2(1000, 600)

	var frame := _modal.get_node("%Frame") as MarginContainer
	assert_eq(frame.get_theme_constant(&"margin_left"), 500)
	assert_eq(frame.get_theme_constant(&"margin_top"), 300)


func test_on_a_small_screen_the_window_keeps_its_usual_margin() -> void:
	_modal.set_anchors_preset(Control.PRESET_TOP_LEFT)

	_modal.size = Vector2(800, 600)

	var frame := _modal.get_node("%Frame") as MarginContainer
	assert_eq(
		frame.get_theme_constant(&"margin_left"),
		frame.get_theme_constant(&"margin_left", &"ModalMargin")
	)
