class_name SaveFileTestCase
extends GutTest
## Gemeinsame Hilfen der Tests von `LocalFileSaveRepository`: Jeder Test bekommt ein eigenes
## Verzeichnis unter `OS.get_temp_dir()`, das danach samt Inhalt gelöscht wird. Die Tests schreiben
## nie in den echten Spielstandpfad (`user://`).

var game_content: GameContent
var test_directory: String


func before_all() -> void:
	game_content = SaveFixture.load_content()


func before_each() -> void:
	test_directory = OS.get_temp_dir().path_join(
		"theendboss_save_test_%d_%d" % [Time.get_ticks_usec(), randi()]
	)
	DirAccess.make_dir_recursive_absolute(test_directory)


func after_each() -> void:
	_remove_directory(test_directory)


func save_path() -> String:
	return test_directory.path_join("savegame.json")


func repository() -> LocalFileSaveRepository:
	return LocalFileSaveRepository.new(save_path())


func write_text(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func read_text(path: String) -> String:
	return FileAccess.get_file_as_string(path)


## Der Spielstand eines erfolgreichen Ladens.
func loaded(outcome: Outcome) -> SaveData:
	assert_true(outcome.is_ok, "erwartet Erfolg, bekam %s: %s" % [outcome.code, outcome.message])
	if not outcome is LoadedSave:
		return SaveData.create_new(game_content)
	return (outcome as LoadedSave).save_data


func _remove_directory(directory_path: String) -> void:
	for sub_directory in DirAccess.get_directories_at(directory_path):
		_remove_directory(directory_path.path_join(sub_directory))
	for file_name in DirAccess.get_files_at(directory_path):
		DirAccess.remove_absolute(directory_path.path_join(file_name))
	DirAccess.remove_absolute(directory_path)
