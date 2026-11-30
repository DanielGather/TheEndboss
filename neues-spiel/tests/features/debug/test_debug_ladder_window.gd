extends UiStateTestCase

# Neu (PRD Balancing-Leiter 10): Das Fenster der Balancing-Leiter zeigt je Referenzfigur Stärke,
# Zuwachs, Aufteilung und eine farbige Zelle je Inhalt, darunter die Budget-Prüfung. Den Knopf gibt
# es neben der Balancing-Vorschau, nur im Debug-Build.

var _window: DebugLadderWindow


func before_each() -> void:
	super.before_each()
	start_game_with(SaveData.create_new(game_content))
	_window = DebugLadderWindow.new()
	add_child_autofree(_window)
	_window.setup(
		game_content, load("res://src/config/dungeon/dungeon_ui_config.tres") as DungeonUiConfig
	)


func test_the_table_has_a_row_per_figure_and_a_column_per_content() -> void:
	var tree := _window.get_tree_control()

	assert_eq(tree.get_root().get_child_count(), 6)
	assert_eq(tree.columns, 8 + 20, "Krypta und Friedhof je 4 Stufen, drei Bosse mit je 4")
	assert_eq(tree.get_column_title(0), "Figur")
	assert_eq(tree.get_column_title(3), "Ausrüstung %")
	assert_eq(tree.get_column_title(6), "Grundwerte %")
	assert_eq(tree.get_column_title(7), "Stab und Runen %")
	assert_eq(tree.get_column_title(12), "Friedhof 1")
	assert_eq(tree.get_column_title(16), "Warlock 1")
	var fresh := tree.get_root().get_child(0)
	assert_eq(fresh.get_text(0), "Kein Gear")
	assert_eq(fresh.get_text(6), "100,00")
	assert_eq(fresh.get_text(16), "Sehr schwer (0,67)")
	assert_eq(fresh.get_tooltip_text(16), "Zielstärke: 150")


func test_the_budget_line_says_that_every_source_keeps_its_share() -> void:
	assert_eq(_window.get_budget_text(), "Budget: alle Quellen im Rahmen.")
