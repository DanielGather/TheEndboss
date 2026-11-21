extends GutTest

# Neu, ohne TS-Vorlage (die Referenz läuft im Browser): Der `DisplayAdapter` kapselt `DisplayServer`
# (Regel 3). Die Entscheidungen darin sind reine Funktionen und hier getestet: welcher Fenstermodus
# als Nächstes kommt und wie groß und wo das Fenster beim Zurückschalten ist. `DisplayServer` selbst
# ist im Test-Lauf ohne Fenster (headless) wirkungslos; das Umschalten im echten Fenster ist von
# Hand geprüft (siehe NOTES.md).

const FULLSCREEN: DisplayServer.WindowMode = DisplayServer.WINDOW_MODE_FULLSCREEN
const EXCLUSIVE: DisplayServer.WindowMode = DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
const WINDOWED: DisplayServer.WindowMode = DisplayServer.WINDOW_MODE_WINDOWED


func test_apply_content_scale_sets_the_scale_of_the_window() -> void:
	var window: Window = autofree(Window.new())

	DisplayAdapter.new().apply_content_scale(window, 0.8)

	assert_almost_eq(window.content_scale_factor, 0.8, 0.0001)


func test_a_window_goes_to_exclusive_fullscreen() -> void:
	# Exklusiv, nicht der rahmenlose Modus 3: Der macht das Fenster unter Windows 2 px größer als den
	# Bildschirm, und mit dem OpenGL-Renderer flackerten die obersten Pixelzeilen (Daniel,
	# 21.11.2026).
	assert_eq(DisplayAdapter.next_window_mode(WINDOWED), EXCLUSIVE)


func test_a_maximized_or_minimized_window_goes_to_exclusive_fullscreen() -> void:
	assert_eq(DisplayAdapter.next_window_mode(DisplayServer.WINDOW_MODE_MAXIMIZED), EXCLUSIVE)
	assert_eq(DisplayAdapter.next_window_mode(DisplayServer.WINDOW_MODE_MINIMIZED), EXCLUSIVE)


func test_fullscreen_goes_back_to_a_window() -> void:
	assert_eq(DisplayAdapter.next_window_mode(FULLSCREEN), WINDOWED)


func test_exclusive_fullscreen_goes_back_to_a_window() -> void:
	assert_eq(DisplayAdapter.next_window_mode(EXCLUSIVE), WINDOWED)


func test_is_fullscreen_knows_both_fullscreen_modes() -> void:
	assert_true(DisplayAdapter.is_fullscreen_mode(FULLSCREEN))
	assert_true(DisplayAdapter.is_fullscreen_mode(EXCLUSIVE))
	assert_false(DisplayAdapter.is_fullscreen_mode(WINDOWED))
	assert_false(DisplayAdapter.is_fullscreen_mode(DisplayServer.WINDOW_MODE_MAXIMIZED))


func test_the_window_size_is_the_fraction_of_the_usable_screen() -> void:
	assert_eq(DisplayAdapter.compute_windowed_size(Vector2i(1920, 1080), 0.8), Vector2i(1536, 864))
	assert_eq(DisplayAdapter.compute_windowed_size(Vector2i(3840, 1080), 0.5), Vector2i(1920, 540))


func test_the_window_size_is_rounded_to_whole_pixels() -> void:
	assert_eq(DisplayAdapter.compute_windowed_size(Vector2i(1366, 728), 0.8), Vector2i(1093, 582))


func test_the_window_is_never_smaller_than_one_pixel() -> void:
	assert_eq(DisplayAdapter.compute_windowed_size(Vector2i(1, 1), 0.1), Vector2i(1, 1))


func test_the_window_is_centered_on_the_usable_screen() -> void:
	var usable_screen := Rect2i(Vector2i(0, 0), Vector2i(1920, 1080))

	assert_eq(
		DisplayAdapter.compute_windowed_position(usable_screen, Vector2i(1536, 864)),
		Vector2i(192, 108)
	)


func test_the_window_is_centered_on_a_screen_that_does_not_start_at_zero() -> void:
	# Der zweite Bildschirm (3840x1080) beginnt bei x = 1920.
	var usable_screen := Rect2i(Vector2i(1920, 0), Vector2i(3840, 1080))

	assert_eq(
		DisplayAdapter.compute_windowed_position(usable_screen, Vector2i(3072, 864)),
		Vector2i(2304, 108)
	)
