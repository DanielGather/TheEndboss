class_name MainRealFileTestCase
extends UiStateTestCase
## Gemeinsame Hilfen der Tests der Hauptszene mit dem echten `LocalFileSaveRepository` in einem
## Temp-Verzeichnis (nie `user://`): Jeder "Start" richtet `SaveService` und `GameState` wie ein
## neuer Prozess ein und baut die Hauptszene neu (siehe `test_main_with_real_file.gd` und
## `test_main_screens_with_real_file.gd`). Das Verzeichnis wird nach dem Test aufgeräumt.

const MainScene = preload("res://src/features/main/main.tscn")
const DAMAGED_TEXT: String = "{ das ist kein gültiges JSON"

var test_directory: String
var save_path: String


func before_each() -> void:
	super.before_each()
	test_directory = OS.get_temp_dir().path_join(
		"theendboss_main_test_%d_%d" % [Time.get_ticks_usec(), randi()]
	)
	DirAccess.make_dir_recursive_absolute(test_directory)
	save_path = test_directory.path_join("savegame.json")


func after_each() -> void:
	super.after_each()
	for file_name in DirAccess.get_files_at(test_directory):
		DirAccess.remove_absolute(test_directory.path_join(file_name))
	DirAccess.remove_absolute(test_directory)


## Beginnt ein neues "Spiel": die Hauptszene mit dem echten Repository auf dieser Datei.
func start_game() -> MainScreen:
	SaveService.setup(LocalFileSaveRepository.new(save_path))
	GameState.setup(game_content, SaveService)
	return add_child_autofree(MainScene.instantiate()) as MainScreen


func find_button(root_node: Node, button_text: String) -> Button:
	for found_node in root_node.find_children("*", "Button", true, false):
		if (found_node as Button).text == button_text:
			return found_node as Button
	fail_test('Kein Knopf "%s"' % button_text)
	return null


func smelt_copper(main: MainScreen) -> void:
	find_button(main, "+10 Kupfererz").pressed.emit()
	var smelting_panel := main.find_child("SmeltingPanel", true, false)
	(
		(smelting_panel.get_node("%RecipeList").get_child(0).get_node("%Frame") as Button)
		. pressed
		. emit()
	)
	(smelting_panel.get_node("%Detail").get_node("%CraftButton") as Button).pressed.emit()


func write_text(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
