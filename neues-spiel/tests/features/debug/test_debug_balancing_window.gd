extends UiStateTestCase

# Neu (PRD_Dungeon_Skalierung 14.5): Das Fenster der Balancing-Vorschau zeigt die Tabelle für die
# Auswahl, rechnet bei jeder Änderung neu, exportiert die CSV und gibt es nur im Debug-Build.

var _window: DebugBalancingWindow


func before_each() -> void:
	super.before_each()
	start_game_with(SaveData.create_new(game_content))
	_window = DebugBalancingWindow.new()
	add_child_autofree(_window)
	_window.exporter.directory_path = "user://"
	_window.setup(
		game_content.dungeon,
		load("res://src/config/dungeon/dungeon_ui_config.tres") as DungeonUiConfig
	)


func after_each() -> void:
	DirAccess.remove_absolute("user://" + game_content.dungeon.balancing_ui.csv_file_name)
	super.after_each()


func test_the_window_is_only_available_in_the_debug_build() -> void:
	assert_true(DebugBalancingWindow.is_available(true))
	assert_false(DebugBalancingWindow.is_available(false))


func test_the_table_shows_the_default_range_with_the_headers_of_the_config() -> void:
	var ui := game_content.dungeon.balancing_ui
	var tree := _window.get_tree_control()

	# Die Krypta hat keine höchste Stufe mehr (Wunsch von Daniel vom 21.11.2026): der ganze Bereich.
	assert_eq(_window.get_rows().size(), ui.default_to_tier - ui.default_from_tier + 1)
	assert_eq(tree.columns, BalancingRow.get_headers(ui).size())
	assert_eq(tree.get_column_title(0), ui.column_tier)
	assert_eq(tree.get_root().get_child_count(), _window.get_rows().size())
	assert_eq(tree.get_root().get_child(0).get_text(0), "1")


func test_the_tooltip_of_the_hp_cell_names_the_origin() -> void:
	var item := _window.get_tree_control().get_root().get_child(0)

	assert_string_contains(item.get_tooltip_text(1), "Stufe: x")


func test_changing_the_range_rebuilds_the_table() -> void:
	(_window._to_tier_box as SpinBox).value = 3.0

	assert_eq(_window.get_rows().size(), 3)
	assert_eq(_window.get_tree_control().get_root().get_child_count(), 3)


func test_a_different_enemy_changes_the_values() -> void:
	var first_hp := _window.get_rows()[0].hp

	_window._enemy_select.select(1)
	_window._on_input_changed(1)

	assert_ne(_window.get_rows()[0].hp, first_hp)


func test_the_export_writes_the_csv_and_reports_the_path() -> void:
	var outcome := _window.export_csv()

	assert_true(outcome.is_ok)
	var ui := game_content.dungeon.balancing_ui
	var written := FileAccess.get_file_as_string("user://" + ui.csv_file_name)
	assert_eq(written, BalancingCsv.build(_window.get_rows(), ui, _window._dungeon_ui))
	assert_string_contains(_window.get_message(), ui.csv_file_name)
