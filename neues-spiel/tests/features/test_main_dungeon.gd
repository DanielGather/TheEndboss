extends MainTestCase

# Neu (Wunsch von Daniel): Der Navigationseintrag "Dungeon" zeigt das Dungeon-Fenster mit einer
# Leiste je Dungeon (die Navigation bleibt, test_dungeon_panel.gd). "Dungeon betreten" öffnet die
# Dungeon-Welt im ganzen Fenster, und der Lauf beginnt sofort (`opened_as_restart`, wie nach
# "Wiederholen"). Esc und "Zurück" bringen das Spiel-Layout mit dem Dungeon-Fenster zurück.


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


func _dungeon_panel(main: MainScreen) -> DungeonPanel:
	return main.get_panel(FeatureFlags.Feature.DUNGEON) as DungeonPanel


## Zeigt das Dungeon-Fenster und betritt den ersten Dungeon.
## Öffnet das Detailfenster der Krypta und gibt "Dungeon betreten" zurück.
func _enter_button(main: MainScreen) -> Button:
	_dungeon_panel(main).get_tiles()[0].activated.emit()
	return _dungeon_panel(main).get_detail_window().get_bar().get_enter_button()


func _enter_dungeon(main: MainScreen) -> DungeonWorld:
	_dungeon_button(main).pressed.emit()
	_enter_button(main).pressed.emit()
	var worlds := _worlds(main)
	if worlds.is_empty():
		return null
	var world := worlds[0] as DungeonWorld
	world.set_process(false)
	return world


func _game_layout(main: MainScreen) -> Control:
	return main.get_node("%GameLayout") as Control


func test_the_dungeon_button_shows_the_panel_and_keeps_the_navigation() -> void:
	var main := build_main()

	_dungeon_button(main).pressed.emit()

	assert_true(_dungeon_panel(main).visible)
	assert_true(_game_layout(main).visible)
	assert_true(main.get_node("%Navigation").is_visible_in_tree())
	assert_eq(_worlds(main).size(), 0, "die Welt öffnet erst mit dem Knopf der Leiste")


func test_entering_opens_the_world_and_the_run_starts_at_once() -> void:
	var main := build_main()

	var world := _enter_dungeon(main)

	assert_not_null(world, "keine Dungeon-Welt in der Hauptszene")
	assert_false(_game_layout(main).visible)
	assert_true(world.opened_as_restart)
	assert_eq(world.get_run().get_phase(), DungeonRun.Phase.RUNNING)


func test_leaving_the_world_shows_the_dungeon_panel_again() -> void:
	var main := build_main()
	var world := _enter_dungeon(main)

	world.exit_requested.emit()

	assert_true(_game_layout(main).visible)
	assert_true(_dungeon_panel(main).visible, "das Dungeon-Fenster war gewählt und bleibt es")
	assert_eq(_worlds(main).size(), 0)


func test_retry_after_a_run_opens_a_new_world_that_runs_at_once() -> void:
	var main := build_main()
	var first_world := _enter_dungeon(main)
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
	assert_false(_game_layout(main).visible)


func test_a_second_request_does_not_open_a_second_world() -> void:
	var main := build_main()
	_enter_dungeon(main)

	_enter_button(main).pressed.emit()

	assert_eq(_worlds(main).size(), 1)
