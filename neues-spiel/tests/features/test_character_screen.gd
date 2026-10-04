extends UiStateTestCase

# Portiert aus CharacterScreen.tsx (TheIdle), ohne TS-Test (die Referenz hat keinen dafür): der
# Charakter-Screen ist eine Spalte aus der Werteübersicht (`StatList`) und darunter dem
# Ausrüstungsraster (`InventoryGrids`). Das Raster kommt erst in Phase 6b; der Screen hat dafür
# schon seinen Platz (`GridHost`), aber noch keinen Inhalt. Laden und Ladefehler zeigt die
# Werteübersicht selbst ("noch nicht geladen"), der Screen hat keinen eigenen Zustand.

const CharacterScreenScene = preload("res://src/features/character/character_screen.tscn")


func _build_screen() -> Control:
	return add_child_autofree(CharacterScreenScene.instantiate()) as Control


func test_the_screen_shows_the_stat_list_first() -> void:
	var screen := _build_screen()

	var stat_list := screen.get_node("%StatList")
	assert_true(stat_list is StatList)
	assert_eq(stat_list.get_index(), 0)


func test_the_screen_has_an_empty_place_for_the_grid_below_the_stats() -> void:
	var screen := _build_screen()

	var grid_host := screen.get_node("%GridHost") as Control
	assert_eq(grid_host.get_child_count(), 0, "das Raster kommt in Phase 6b")
	assert_gt(grid_host.get_index(), screen.get_node("%StatList").get_index())
	assert_ne(grid_host.size_flags_vertical & Control.SIZE_EXPAND, 0, "der Platz füllt den Rest")


func test_the_stats_follow_the_game_through_the_screen() -> void:
	var screen := _build_screen()

	start_game_with(new_character_with_inventory({}))

	var first_row := screen.get_node("%StatList").get_node("%Rows").get_child(0)
	assert_eq((first_row.get_node("%ValueLabel") as Label).text, "100")


func test_before_the_game_is_loaded_the_stat_list_says_so() -> void:
	var screen := _build_screen()

	assert_true((screen.get_node("%StatList").get_node("%NotLoadedLabel") as Label).visible)
