extends GutTest

# Schmiede-Fenster überarbeitet (08.12.): Die Rollfläche ist so hoch wie ihr Inhalt, solange das
# Fenster um sie herum auf den Bildschirm passt; erst darüber rollt sie, nie unter ihre Mindesthöhe.

const MARGIN_PX: float = 16.0
const MIN_HEIGHT_PX: float = 60.0

var _host: Control
var _window: VBoxContainer
var _fixed: Control
var _scroll: FitScrollContainer
var _content: Control


## Ein schwebendes "Fenster" (ein VBox ohne Container darüber) mit 200 px festem Teil und der
## Rollfläche darunter.
func before_each() -> void:
	_host = add_child_autofree(Control.new()) as Control
	_window = VBoxContainer.new()
	_window.add_theme_constant_override(&"separation", 0)
	_host.add_child(_window)
	_fixed = Control.new()
	_fixed.custom_minimum_size = Vector2(100, 200)
	_window.add_child(_fixed)
	_scroll = FitScrollContainer.new()
	_scroll.screen_margin_px = MARGIN_PX
	_scroll.min_height_px = MIN_HEIGHT_PX
	_window.add_child(_scroll)
	_content = Control.new()
	_content.custom_minimum_size = Vector2(100, 150)
	_scroll.add_child(_content)


func _screen_height() -> float:
	return _host.get_viewport_rect().size.y


func test_a_short_content_is_shown_whole() -> void:
	await wait_process_frames(2)

	assert_almost_eq(_scroll.get_combined_minimum_size().y, 150.0, 0.5)


func test_a_tall_content_rolls_so_that_the_window_fits_on_the_screen() -> void:
	_content.custom_minimum_size.y = _screen_height() * 2.0
	await wait_process_frames(2)

	var window_height := _window.get_combined_minimum_size().y
	assert_almost_eq(window_height, _screen_height() - MARGIN_PX, 0.5)


func test_a_taller_fixed_part_leaves_less_room_for_the_content() -> void:
	_content.custom_minimum_size.y = _screen_height() * 2.0
	await wait_process_frames(2)
	var before := _scroll.get_combined_minimum_size().y

	_fixed.custom_minimum_size.y = 300.0
	await wait_process_frames(2)

	assert_almost_eq(_scroll.get_combined_minimum_size().y, before - 100.0, 0.5)


func test_the_area_never_gets_lower_than_its_minimum() -> void:
	_content.custom_minimum_size.y = _screen_height() * 2.0
	_fixed.custom_minimum_size.y = _screen_height() * 2.0
	await wait_process_frames(2)

	assert_almost_eq(_scroll.get_combined_minimum_size().y, MIN_HEIGHT_PX, 0.5)


func test_it_grows_back_when_the_content_gets_shorter() -> void:
	_content.custom_minimum_size.y = _screen_height() * 2.0
	await wait_process_frames(2)

	_content.custom_minimum_size.y = 120.0
	await wait_process_frames(2)

	assert_almost_eq(_scroll.get_combined_minimum_size().y, 120.0, 0.5)


func test_a_content_below_the_minimum_keeps_its_own_height() -> void:
	_content.custom_minimum_size.y = 20.0
	await wait_process_frames(2)

	assert_almost_eq(_scroll.get_combined_minimum_size().y, 20.0, 0.5)


## Neben einer höheren Spalte ändert sich die Höhe des Fensters nicht, wenn der Inhalt wächst; die
## Fläche folgt trotzdem.
func test_it_follows_its_content_next_to_a_taller_column() -> void:
	_window.remove_child(_scroll)
	var row := HBoxContainer.new()
	_window.add_child(row)
	var tall := Control.new()
	tall.custom_minimum_size = Vector2(50, 400)
	row.add_child(tall)
	row.add_child(_scroll)
	_content.custom_minimum_size.y = 100.0
	await wait_process_frames(2)

	_content.custom_minimum_size.y = 250.0
	await wait_process_frames(2)

	assert_almost_eq(_scroll.get_combined_minimum_size().y, 250.0, 0.5)
