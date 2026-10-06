extends UiStateTestCase

# Portiert aus BossArenaScreen.tsx und BossGame.ts (TheIdle), soweit 7a sie braucht (Hintergrund,
# Spielfigur, Bildeinpassung); ohne TS-Test, alle Tests sind neu. Die Arena rechnet in den festen
# Einheiten der `ArenaConfig` (1800 x 1013), eine `Camera2D` passt sie ins Fenster ein
# (Beschluss 12, Ersatz für `computeArenaViewport`); der Rand füllt die Randfarbe der Config. Esc
# (Action `ui_cancel`) pausiert den Kampf (test_boss_arena_pause.gd). Das Debug-Overlay
# schaltet `debug_toggle` um, nur im Debug-Build. Bewegung, Geschwindigkeit und Delta:
# test_boss_arena_movement.gd. Öffnen und Schließen durch die Hauptszene: test_main_fullscreen.gd.

const BossArenaScene = preload("res://src/features/boss_arena/boss_arena.tscn")
const REAL_ARENA: Vector2 = Vector2(1800.0, 1013.0)


func _build_arena() -> BossArena:
	return add_child_autofree(BossArenaScene.instantiate()) as BossArena


func _action_event(action: StringName) -> InputEventAction:
	var action_event := InputEventAction.new()
	action_event.action = action
	action_event.pressed = true
	return action_event


func test_the_player_starts_in_the_middle_above_the_bottom_edge() -> void:
	var arena := _build_arena()

	assert_eq((arena.get_node("%Player") as PlayerCharacter).position, Vector2(900.0, 893.0))


func test_the_camera_sits_in_the_middle_of_the_arena() -> void:
	var arena := _build_arena()

	var camera := arena.get_node("%Camera") as Camera2D
	assert_eq(camera.position, Vector2(900.0, 506.5))
	assert_true(camera.is_current())


func test_the_camera_zoom_fits_the_whole_arena_into_the_view() -> void:
	var arena := _build_arena()
	var camera := arena.get_node("%Camera") as Camera2D

	# Das Grundfenster 1920 x 1080: 1080 / 1013 = 1,06614 (die Höhe begrenzt, kaum Rand).
	arena.fit_camera_to(Vector2(1920.0, 1080.0))
	assert_almost_eq(camera.zoom.x, 1.06614, 0.00001)
	assert_eq(camera.zoom.x, camera.zoom.y)

	# Breiter (3840 x 1080): Die Höhe begrenzt weiter, links und rechts bleibt Rand.
	arena.fit_camera_to(Vector2(3840.0, 1080.0))
	assert_almost_eq(camera.zoom.x, 1.06614, 0.00001)

	# Höher (1280 x 1024): Die Breite begrenzt, 1280 / 1800 = 0,71111.
	arena.fit_camera_to(Vector2(1280.0, 1024.0))
	assert_almost_eq(camera.zoom.x, 0.71111, 0.00001)


func test_the_camera_is_fitted_when_the_arena_opens() -> void:
	var arena := _build_arena()

	var expected_zoom := ArenaGeometry.compute_fit_zoom(
		get_viewport().get_visible_rect().size, REAL_ARENA
	)
	assert_almost_eq((arena.get_node("%Camera") as Camera2D).zoom.x, expected_zoom, 0.00001)


func test_a_change_of_the_window_size_fits_the_camera_again() -> void:
	var arena := _build_arena()
	var camera := arena.get_node("%Camera") as Camera2D
	camera.zoom = Vector2.ONE * 5.0

	get_viewport().size_changed.emit()

	var expected_zoom := ArenaGeometry.compute_fit_zoom(
		get_viewport().get_visible_rect().size, REAL_ARENA
	)
	assert_almost_eq(camera.zoom.x, expected_zoom, 0.00001)


func test_the_floor_fills_the_arena_in_the_floor_color_of_the_config() -> void:
	var arena := _build_arena()

	var floor_rect := arena.get_node("%Floor") as ColorRect
	assert_eq(floor_rect.position, Vector2.ZERO)
	assert_eq(floor_rect.size, REAL_ARENA)
	assert_eq(floor_rect.color, Color8(0x14, 0x16, 0x1c))


func test_the_space_around_the_arena_has_the_letterbox_color_and_lies_behind_the_world() -> void:
	var arena := _build_arena()

	var letterbox_layer := arena.get_node("%LetterboxLayer") as CanvasLayer
	var letterbox_fill := arena.get_node("%LetterboxFill") as ColorRect
	assert_lt(letterbox_layer.layer, 0, "hinter der Ebene 0, in der die Arena gezeichnet wird")
	assert_eq(letterbox_fill.color, Color8(0x0a, 0x0a, 0x0d))
	assert_eq(letterbox_fill.anchor_right, 1.0)
	assert_eq(letterbox_fill.anchor_bottom, 1.0)


func test_the_pixel_art_is_not_smoothed_even_inside_the_linearly_filtered_main_scene() -> void:
	# Die Hauptszene filtert linear (Schrift); die Arena braucht Nearest für scharfe Pixel.
	var arena := _build_arena()

	assert_eq(arena.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST)


func test_escape_in_the_fight_pauses_instead_of_closing_the_arena() -> void:
	var arena := _build_arena()
	watch_signals(arena)

	arena._unhandled_input(_action_event(&"ui_cancel"))

	assert_true(arena.is_paused())
	assert_signal_not_emitted(arena, "exit_requested")
	arena.resume()


func test_another_input_does_not_close_the_arena() -> void:
	var arena := _build_arena()
	watch_signals(arena)

	arena._unhandled_input(_action_event(&"ui_accept"))
	arena._unhandled_input(_action_event(&"blink"))

	assert_signal_not_emitted(arena, "exit_requested")


func test_the_debug_markers_start_hidden() -> void:
	var arena := _build_arena()

	assert_false((arena.get_node("%Player") as PlayerCharacter).is_debug_visible())


func test_the_debug_toggle_shows_and_hides_the_markers_in_a_debug_build() -> void:
	var arena := _build_arena()
	var player := arena.get_node("%Player") as PlayerCharacter

	arena.toggle_debug(true)
	assert_true(player.is_debug_visible())

	arena.toggle_debug(true)
	assert_false(player.is_debug_visible())


func test_the_debug_toggle_does_nothing_in_a_release_build() -> void:
	var arena := _build_arena()
	var player := arena.get_node("%Player") as PlayerCharacter

	arena.toggle_debug(false)

	assert_false(player.is_debug_visible())


func test_a_release_build_hides_the_markers_even_if_something_switched_them_on() -> void:
	var arena := _build_arena()
	var player := arena.get_node("%Player") as PlayerCharacter
	player.set_debug_visible(true)

	arena.apply_debug_availability(false)

	assert_false(player.is_debug_visible())


func test_a_debug_build_leaves_the_markers_as_they_are() -> void:
	var arena := _build_arena()
	var player := arena.get_node("%Player") as PlayerCharacter
	player.set_debug_visible(true)

	arena.apply_debug_availability(true)

	assert_true(player.is_debug_visible())


func test_a_release_arena_ignores_the_debug_toggle_action() -> void:
	# Ein Flag für alles Debug (`is_debug_build`): Auch die Action tut dann nichts, obwohl der Test
	# selbst in einem Debug-Build läuft.
	var release_arena := BossArenaScene.instantiate() as BossArena
	release_arena.is_debug_build = false
	add_child_autofree(release_arena)

	release_arena._unhandled_input(_action_event(&"debug_toggle"))

	assert_false((release_arena.get_node("%Player") as PlayerCharacter).is_debug_visible())
	assert_false((release_arena.get_node("%Fireballs") as FireballWeapon).is_debug_visible())


func test_a_release_arena_starts_with_the_overlays_off_even_if_the_config_shows_them() -> void:
	var release_arena := BossArenaScene.instantiate() as BossArena
	release_arena.is_debug_build = false
	var player := release_arena.get_node("%Player") as PlayerCharacter
	var shown_config := player.config.duplicate() as WizardSpriteConfig
	shown_config.debug_show_hitboxes = true
	player.config = shown_config
	add_child_autofree(release_arena)

	assert_false(player.is_debug_visible())


func test_the_debug_toggle_action_switches_the_markers() -> void:
	if not OS.is_debug_build():
		pending("Der Schalter wirkt nur im Debug-Build.")
		return
	var arena := _build_arena()

	arena._unhandled_input(_action_event(&"debug_toggle"))

	assert_true((arena.get_node("%Player") as PlayerCharacter).is_debug_visible())
