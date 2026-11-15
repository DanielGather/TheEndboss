extends MainTestCase

# Neu (Wunsch von Daniel vom 15.11.2026): Der Passivbaum füllt das ganze Fenster. Sein
# Navigationsknopf öffnet ihn wie den Dungeon (`FeatureEntry.fullscreen_scene`), „Zurück“ oder Esc
# (`exit_requested`) bringt das Spiel-Layout zurück. Der Knopf „Zum Passivbaum“ nach einem Level-up
# (`feature_requested`) schließt Arena oder Dungeon und öffnet den Baum.


func _game_layout(main: MainScreen) -> Control:
	return main.get_node("%GameLayout") as Control


func _press_nav_button(main: MainScreen, label: String) -> void:
	for button in nav_buttons(main):
		if button.text == label:
			button.pressed.emit()
			return
	fail_test("Kein Navigationsknopf " + label)


func _passive_tree_screens(main: MainScreen) -> Array[Node]:
	return main.find_children("*", "PassiveTreeScreen", true, false)


func test_the_passive_tree_fills_the_window_and_closes_again() -> void:
	var main := build_main()

	_press_nav_button(main, "Passivbaum")

	assert_eq(_passive_tree_screens(main).size(), 1, "der Baum im Vollbild")
	assert_false(_game_layout(main).visible)
	var screen := _passive_tree_screens(main)[0] as PassiveTreeScreen
	screen.exit_requested.emit()
	assert_true(_game_layout(main).visible)
	assert_false(screen.is_inside_tree())


func test_the_button_after_a_level_up_opens_the_passive_tree_in_the_window() -> void:
	var main := build_main()
	_press_nav_button(main, "Boss")
	boss_fight_button(main).pressed.emit()
	var arena := main.find_children("*", "BossArena", true, false)[0] as BossArena

	arena.feature_requested.emit(FeatureFlags.Feature.PASSIVE_TREE)

	assert_false(arena.is_inside_tree())
	assert_eq(_passive_tree_screens(main).size(), 1)
	assert_false(_game_layout(main).visible)
