extends DungeonWorldTestCase

# Neu: Tab öffnet im Dungeon das Charakterfenster mit den Werten des Laufs und hält den Lauf an;
# Tab oder Esc schließt es. Es öffnet sich nicht, wenn schon etwas anderes den Baum anhält.


func _window_of(world: DungeonWorld) -> RunStatsWindow:
	return world.get_node("%RunStatsWindow") as RunStatsWindow


func _press(action: StringName, window: RunStatsWindow) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	window._input(event)


func test_tab_opens_the_window_with_the_values_of_the_run_and_pauses() -> void:
	without_waves()
	var world := build_world()
	var window := _window_of(world)

	_press(&"run_stats", window)

	assert_true(window.visible)
	assert_true(get_tree().paused)
	var texts := " | ".join(window.get_line_texts())
	var expected_parts: Array[String] = [
		"Leben: ", "Krit-Chance: ", "Krit-Schaden: ", "Bewegungsgeschwindigkeit: "
	]
	for expected in expected_parts:
		assert_string_contains(texts, expected)
	assert_string_contains(texts, "Plus-Schaden: +0 %")


func test_the_window_shows_the_stats_of_a_chosen_upgrade() -> void:
	without_waves()
	var world := build_world()
	world.gain_xp(10)
	world.choose_upgrade("sharp_eye_epic")
	var window := _window_of(world)

	_press(&"run_stats", window)

	var base_crit := GameState.get_final_stats().crit_chance.total * 100.0
	var expected := "Krit-Chance: %s %%" % UpgradeStrengthTexts.format_number(base_crit + 8.0)
	assert_true(window.get_line_texts().has(expected), str(window.get_line_texts()))


func test_tab_or_escape_closes_it_and_the_run_goes_on() -> void:
	without_waves()
	var world := build_world()
	var window := _window_of(world)
	_press(&"run_stats", window)

	_press(&"run_stats", window)

	assert_false(window.visible)
	assert_false(get_tree().paused)
	_press(&"run_stats", window)
	_press(&"ui_cancel", window)
	assert_false(window.visible)
	assert_false(get_tree().paused)


func test_it_does_not_open_while_a_level_up_waits() -> void:
	without_waves()
	var world := build_world()
	world.gain_xp(10)
	var window := _window_of(world)

	_press(&"run_stats", window)

	assert_false(window.visible)


func test_it_does_not_open_before_the_run_has_started() -> void:
	without_waves()
	var world := build_world(true, false)
	var window := _window_of(world)

	_press(&"run_stats", window)

	assert_false(window.visible)
	assert_false(get_tree().paused)
