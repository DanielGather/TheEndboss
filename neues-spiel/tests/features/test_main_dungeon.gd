extends MainTestCase

# Neu (Phase 8c): Der Navigationseintrag "Dungeon" öffnet die Dungeon-Welt im ganzen Fenster mit
# dem Start-Bildschirm (wie der Boss die Arena, test_main_fullscreen.gd). "Zurück" bringt das
# Spiel-Layout zurück; "Wiederholen" nach einem Lauf öffnet eine neue Welt, die sofort läuft
# (`opened_as_restart`), ohne den Start-Bildschirm noch einmal zu zeigen.


func after_each() -> void:
	get_tree().paused = false
	super.after_each()


func _dungeon_button(main: MainScreen) -> Button:
	for button in nav_buttons(main):
		if button.text == "Dungeon":
			return button
	fail_test("Kein Navigationsknopf Dungeon")
	return null


func _worlds(main: MainScreen) -> Array[Node]:
	return main.find_children("*", "DungeonWorld", true, false)


func _open_dungeon(main: MainScreen) -> DungeonWorld:
	_dungeon_button(main).pressed.emit()
	var worlds := _worlds(main)
	if worlds.is_empty():
		return null
	var world := worlds[0] as DungeonWorld
	world.set_process(false)
	return world


func _game_layout(main: MainScreen) -> Control:
	return main.get_node("%GameLayout") as Control


func test_the_dungeon_button_opens_the_world_on_its_start_screen() -> void:
	var main := build_main()

	var world := _open_dungeon(main)

	assert_not_null(world, "keine Dungeon-Welt in der Hauptszene")
	assert_false(_game_layout(main).visible)
	assert_eq(world.get_run().get_phase(), DungeonRun.Phase.READY)
	assert_true((world.get_node("%StartScreen") as DungeonStartScreen).visible)


func test_the_dungeon_button_is_no_toggle() -> void:
	var main := build_main()
	nav_buttons(main)[1].pressed.emit()

	var world := _open_dungeon(main)
	world.exit_requested.emit()

	assert_false(_dungeon_button(main).toggle_mode)
	assert_true(panels(main)[1].visible, "die Schmiede war gewählt und bleibt es")


func test_back_on_the_start_screen_shows_the_menu_again() -> void:
	var main := build_main()
	var world := _open_dungeon(main)

	(world.get_node("%StartScreen").get_node("%BackButton") as Button).pressed.emit()

	assert_true(_game_layout(main).visible)
	assert_eq(_worlds(main).size(), 0)


func test_retry_after_a_run_opens_a_new_world_that_runs_at_once() -> void:
	var main := build_main()
	var first_world := _open_dungeon(main)
	first_world.start_run()
	first_world.pause()
	first_world.forfeit()

	(first_world.get_node("%ResultScreen").get_node("%RetryButton") as Button).pressed.emit()

	var worlds := _worlds(main)
	assert_eq(worlds.size(), 1)
	var new_world := worlds[0] as DungeonWorld
	new_world.set_process(false)
	assert_ne(new_world, first_world)
	assert_true(new_world.opened_as_restart)
	assert_eq(new_world.get_run().get_phase(), DungeonRun.Phase.RUNNING)
	assert_false((new_world.get_node("%StartScreen") as DungeonStartScreen).visible)
	assert_false(_game_layout(main).visible)


func test_the_first_opening_is_no_restart() -> void:
	var main := build_main()

	var world := _open_dungeon(main)

	assert_false(world.opened_as_restart)


func test_a_second_press_does_not_open_a_second_world() -> void:
	var main := build_main()
	_open_dungeon(main)

	_dungeon_button(main).pressed.emit()

	assert_eq(_worlds(main).size(), 1)
