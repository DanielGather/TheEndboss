extends ArenaCombatTestCase

# Debug-Overlay des Boss in der Arena (`debug_toggle`, nur im Debug-Build, Regel 10): Die Taste der
# Arena schaltet die Hitboxen des Boss mit um. Die Referenz hat dazu keinen Test, alle Tests sind
# neu.


func test_the_debug_toggle_switches_the_boss_overlay_too() -> void:
	var arena := build_arena_with_boss()

	arena.toggle_debug(true)
	assert_true(arena.get_boss().is_debug_visible())

	arena.toggle_debug(true)
	assert_false(arena.get_boss().is_debug_visible())


func test_a_release_build_never_shows_the_boss_overlay() -> void:
	var arena := build_arena_with_boss(null, false)

	arena.toggle_debug(false)

	assert_false(arena.get_boss().is_debug_visible())


func test_the_debug_availability_hides_the_boss_overlay_in_a_release_build() -> void:
	var arena := build_arena_with_boss()
	arena.toggle_debug(true)
	assert_true(arena.get_boss().is_debug_visible())

	arena.apply_debug_availability(false)

	assert_false(arena.get_boss().is_debug_visible())
