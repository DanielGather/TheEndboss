extends GutTest

# Neu (PRD Inventar 3.4): das Fenster mit Kopfzeile (Titel, Ort, ✕), Inhalt, Rand zum Bildbereich
# und Aufblinken.

const WindowScene = preload("res://src/features/inventory_window/inventory_window.tscn")
const CONFIG_PATH: String = "res://src/config/inventory_grid_ui_config.tres"

var _config: InventoryGridUiConfig


func before_all() -> void:
	_config = load(CONFIG_PATH) as InventoryGridUiConfig


func _build_window() -> InventoryWindow:
	var parent := add_child_autofree(Control.new()) as Control
	parent.size = Vector2(800, 600)
	var window := WindowScene.instantiate() as InventoryWindow
	parent.add_child(window)
	return window


func test_the_header_shows_title_and_location() -> void:
	var window := _build_window()

	window.set_titles("Erzbeutel", "Lager")

	assert_eq(window.get_title(), "Erzbeutel")
	assert_eq(window.get_location_text(), "· in Lager")


func test_an_empty_location_is_hidden() -> void:
	var window := _build_window()

	window.set_titles("Erzbeutel", "")

	assert_false((window.get_node("%LocationLabel") as Label).visible)


func test_the_close_button_reports_the_window() -> void:
	var window := _build_window()
	watch_signals(window)

	(window.get_node("%CloseButton") as Button).pressed.emit()

	assert_signal_emitted_with_parameters(window, "close_requested", [window])


func test_a_fixed_window_has_no_close_button() -> void:
	var window := _build_window()

	window.is_closable = false

	assert_false((window.get_node("%CloseButton") as Button).visible)


func test_a_click_into_the_window_asks_for_the_front() -> void:
	var window := _build_window()
	watch_signals(window)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true

	window._gui_input(click)

	assert_signal_emitted_with_parameters(window, "focus_requested", [window])


func test_the_content_goes_below_the_header() -> void:
	var window := _build_window()
	var content := Label.new()

	window.get_content().add_child(content)

	assert_eq(content.get_parent(), window.get_content())


func test_the_window_stays_inside_the_bounds_with_the_margin() -> void:
	var window := _build_window()
	window.size = Vector2(200, 100)
	var margin := float(_config.window_margin_px)

	window.position = Vector2(790, 590)
	window.keep_inside(Rect2(0, 0, 800, 600))

	assert_eq(window.position, Vector2(800.0 - 200.0 - margin, 600.0 - 100.0 - margin))

	window.position = Vector2(-50, -50)
	window.keep_inside(Rect2(0, 0, 800, 600))

	assert_eq(window.position, Vector2(margin, margin))


func test_flash_starts_green() -> void:
	var window := _build_window()

	window.flash()

	assert_eq(window.self_modulate, _config.window_flash_color)


func test_a_floating_window_shrinks_when_its_content_gets_smaller() -> void:
	var window := _build_window()
	var filler := Control.new()
	filler.custom_minimum_size = Vector2(300, 400)
	window.get_content().add_child(filler)
	window.reset_size()
	var tall_height := window.size.y

	filler.custom_minimum_size = Vector2(300, 100)
	await wait_process_frames(2)

	assert_almost_eq(window.size.y, tall_height - 300.0, 1.0)


# Schmiede-Fenster überarbeitet (08.12.): Wächst der Inhalt eines schwebenden Fensters, das weit
# unten steht, rückt es nach oben, statt über den Bildrand zu ragen.
func test_a_floating_window_that_grows_stays_inside_its_parent() -> void:
	var window := _build_window()
	var filler := Control.new()
	filler.custom_minimum_size = Vector2(300, 100)
	window.get_content().add_child(filler)
	window.reset_size()
	window.position = Vector2(400, 420)
	window.keep_inside(Rect2(0, 0, 800, 600))

	filler.custom_minimum_size = Vector2(300, 400)
	await wait_process_frames(2)

	var margin := float(_config.window_margin_px)
	assert_true(window.size.y > 400.0)
	assert_almost_eq(window.get_rect().end.y, 600.0 - margin, 1.0)
	assert_true(window.position.y >= margin)
