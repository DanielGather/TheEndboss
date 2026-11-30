extends GutTest

# Neu (PRD Balancing-Simulation, Etappe 7): Das Fenster „Balancing-Simulation“ zeigt je
# Referenzfigur und je Dungeon- und Boss-Stufe eine Zelle, rechnet eine gewählte Zelle oder alles
# im Hintergrund, zeigt den Fortschritt und lässt sich abbrechen. Wenige Läufe je Zelle, damit der
# Test schnell bleibt.

const DUNGEON_UI: DungeonUiConfig = preload("res://src/config/dungeon/dungeon_ui_config.tres")
const SIMULATION_UI: SimulationUiConfig = preload(
	"res://src/config/balancing/simulation_ui_config.tres"
)

var _content: GameContent
var _window: DebugSimulationWindow


func before_each() -> void:
	_content = SaveFixture.load_content()
	_content.simulation = _content.simulation.duplicate() as SimulationAssumptionsConfig
	_content.simulation.runs_per_cell = 2
	_content.simulation.dungeon_runs_per_cell = 1
	_window = DebugSimulationWindow.new()
	add_child_autofree(_window)
	_window.setup(_content, SIMULATION_UI, DUNGEON_UI)


## Die Spalte (ohne die Figur) mit diesem Namen.
func _column(column_name: String) -> int:
	var columns := _window.get_columns()
	for column_index in columns.size():
		if columns[column_index].display_name == column_name:
			return column_index
	return -1


func test_the_table_has_a_row_per_figure_and_a_column_per_tier() -> void:
	var tree := _window.get_tree_control()
	var figure_count := _content.balancing.reference_characters.size()

	assert_eq(tree.get_root().get_child_count(), figure_count)
	assert_eq(
		tree.columns, 1 + 4 + 4 + 3 * 4, "Figur, Krypta 1-4, Friedhof 1-4, drei Bosse mit je 4"
	)
	assert_eq(tree.get_column_title(0), SIMULATION_UI.column_figure)
	assert_eq(tree.get_column_title(1), "Krypta 1")
	assert_eq(tree.get_column_title(5), "Friedhof 1")
	assert_eq(tree.get_column_title(9), "Warlock 1")
	var first_row := tree.get_root().get_child(0)
	assert_eq(first_row.get_text(0), "Kein Gear")
	assert_eq(first_row.get_text(1), SIMULATION_UI.empty_cell, "noch nicht gerechnet")
	assert_string_contains(_window.get_status_text(), "Bosse: 2 Läufe je Zelle, Dungeons: 1")


func test_a_selected_cell_is_computed_in_the_background_and_shows_its_rate() -> void:
	var column_index := _column("Deathknight 1")
	var item := _window.get_tree_control().get_root().get_child(0)
	item.select(1 + column_index)

	_window.run_selected_cell()

	assert_true(_window.is_running())
	assert_eq(item.get_text(1 + column_index), SIMULATION_UI.running_cell)
	_window.wait_for_batch()
	_window.poll()
	assert_false(_window.is_running())
	var summary := _window.get_summary(Vector2i(0, column_index))
	assert_eq(summary.run_count, 2)
	var expected_rate := "%d %%" % roundi(summary.success_rate * 100.0)
	assert_string_starts_with(item.get_text(1 + column_index), expected_rate)
	assert_ne(item.get_tooltip_text(1 + column_index), "")
	assert_string_starts_with(_window.get_status_text(), "Fertig: 2 Läufe")
	assert_eq(item.get_text(1), SIMULATION_UI.empty_cell, "andere Zellen bleiben, wie sie waren")


func test_a_cancelled_run_leaves_no_cell_running() -> void:
	_window.run_all()
	_window.cancel()
	_window.wait_for_batch()
	_window.poll()

	assert_false(_window.is_running())
	assert_eq(_window.get_status_text(), SIMULATION_UI.cancelled_text)
	var tree := _window.get_tree_control()
	for item in tree.get_root().get_children():
		for tree_column in range(1, tree.columns):
			assert_ne(item.get_text(tree_column), SIMULATION_UI.running_cell)
