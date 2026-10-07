extends GutTest

# Neu, ohne Vorbild in TheIdle: Die Färbung der Arena während des Flächenzaubers. Gezeichnet wird in
# `_draw`; geprüft wird, was die Szene hält: der Fortschritt (begrenzt auf 0 bis 1) und die Farbe,
# in der gezeichnet wird (Alpha der Config mal Fortschritt).

const AreaTelegraphScene = preload("res://src/features/boss_arena/area_telegraph.tscn")
const ARENA_SIZE: Vector2 = Vector2(1800.0, 1013.0)
const COLOR: Color = Color(0.8, 0.2, 0.1, 0.5)


func _build_telegraph() -> AreaTelegraph:
	var telegraph := add_child_autofree(AreaTelegraphScene.instantiate()) as AreaTelegraph
	telegraph.setup(COLOR)
	return telegraph


func test_without_progress_nothing_is_tinted() -> void:
	var telegraph := _build_telegraph()

	assert_eq(telegraph.get_progress(), 0.0)
	assert_eq(telegraph.get_current_color().a, 0.0)


func test_the_opacity_grows_with_the_progress_up_to_the_alpha_of_the_config() -> void:
	var telegraph := _build_telegraph()

	telegraph.show_progress(0.5, ARENA_SIZE)
	assert_almost_eq(telegraph.get_current_color().a, 0.25, 0.0001)
	telegraph.show_progress(1.0, ARENA_SIZE)

	assert_almost_eq(telegraph.get_current_color().a, 0.5, 0.0001)
	assert_almost_eq(telegraph.get_current_color().r, 0.8, 0.0001)
	assert_almost_eq(telegraph.get_current_color().g, 0.2, 0.0001)


func test_the_progress_is_limited_to_zero_to_one() -> void:
	var telegraph := _build_telegraph()

	telegraph.show_progress(3.0, ARENA_SIZE)
	assert_eq(telegraph.get_progress(), 1.0)
	telegraph.show_progress(-1.0, ARENA_SIZE)

	assert_eq(telegraph.get_progress(), 0.0)


func test_drawing_without_setup_does_not_fail() -> void:
	var telegraph := add_child_autofree(AreaTelegraphScene.instantiate()) as AreaTelegraph

	telegraph.show_progress(1.0, ARENA_SIZE)
	await wait_process_frames(1)

	assert_true(is_instance_valid(telegraph))
	assert_eq(telegraph.get_current_color().a, 0.0, "ohne Farbe keine Deckkraft")
