extends UiStateTestCase

# Neu (Wunsch von Daniel vom 15.11.2026): Das Charakter-Fenster zeigt oben das Charakter-Level mit
# EP und freien Punkten und einen zweistufigen Knopf, der das Level zurücksetzt (Level 1, 0 EP, alle
# Knoten des Passivbaums frei; Ausrüstung und Inventar bleiben). Echter Inhalt: 1 EP je Kill,
# Level 2 ab 20 EP, Level 3 ab 50.

const CharacterScreenScene = preload("res://src/features/character/character_screen.tscn")

var _screen: Control = null


func _with_kills(kills: int, nodes: PackedStringArray = PackedStringArray()) -> SaveData:
	return SaveFixture.rich_save().with_meta_progression(MetaProgressionState.create(kills, nodes))


func _panel() -> CharacterLevelPanel:
	_screen = add_child_autofree(CharacterScreenScene.instantiate()) as Control
	return _screen.get_node("%CharacterLevelPanel") as CharacterLevelPanel


## Der Reset steht seit PRD GUI-Untermenüs P1 nicht mehr im Level-Feld, sondern im Abschnitt
## "Zurücksetzen" am Ende der linken Spalte der Charakter-Seite.
func _press(_panel_of_screen: CharacterLevelPanel, node_name: String) -> void:
	var reset := _screen.get_node("%CharacterLevelResetButton")
	(reset.get_node("%" + node_name) as Button).pressed.emit()


func test_the_character_screen_shows_the_level_first() -> void:
	start_game_with(_with_kills(55, PackedStringArray(["way:start:glut:0"])))

	var panel := _panel()

	assert_eq(panel.get_index(), 0, "ganz oben")
	assert_eq(panel.title, "Charakter-Level")
	assert_eq((panel.get_node("%CharacterLevelLabel") as Label).text, "Level 3 · 5 / 45 EP")
	assert_eq((panel.get_node("%CharacterPointsLabel") as Label).text, "1 / 2 Passivpunkte frei")


func test_the_panel_follows_new_kills() -> void:
	start_game_with(_with_kills(0))
	var panel := _panel()

	GameState.debug_add_total_kills(20)

	assert_eq((panel.get_node("%CharacterLevelLabel") as Label).text, "Level 2 · 0 / 30 EP")


func test_the_reset_asks_first_and_then_starts_again_at_level_1() -> void:
	start_game_with(_with_kills(55, PackedStringArray(["way:start:glut:0"])))
	var grid_before := GameState.save_data.active_grid.size()
	var panel := _panel()

	_press(panel, "ResetButton")
	assert_eq(GameState.get_character_level().level, 3, "erst die Frage")
	_press(panel, "ConfirmButton")

	assert_eq(GameState.get_character_level().level, 1)
	assert_eq(GameState.get_allocated_passive_nodes(), PackedStringArray())
	assert_eq(GameState.save_data.active_grid.size(), grid_before, "Ausrüstung bleibt")
	assert_eq((panel.get_node("%CharacterLevelLabel") as Label).text, "Level 1 · 0 / 20 EP")


func test_cancel_keeps_the_level() -> void:
	start_game_with(_with_kills(55))
	var panel := _panel()

	_press(panel, "ResetButton")
	_press(panel, "CancelButton")

	assert_eq(GameState.get_character_level().level, 3)


func test_without_a_game_the_panel_is_hidden() -> void:
	assert_false(_panel().visible)


func test_the_panel_names_what_the_points_are_for_and_offers_the_passive_tree() -> void:
	# PRD GUI-Untermenüs P1: "Punkte frei" sagt, wofür (Passivbaum), und führt dorthin.
	start_game_with(_with_kills(55))
	var panel := _panel()
	watch_signals(panel)

	var button := panel.get_node("%PassiveTreeButton") as Button
	assert_eq(button.text, "Passivbaum ›")
	button.pressed.emit()

	assert_signal_emitted(panel, "passive_tree_requested")
