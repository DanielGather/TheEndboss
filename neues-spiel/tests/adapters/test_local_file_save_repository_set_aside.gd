extends SaveFileTestCase

# Neu, ohne TS-Vorlage (Beschluss 29): Nach einem Ladefehler kann der Spieler "Neu anfangen".
# Vorher wird die beschädigte Datei in `savegame.corrupt-<Zeit>.json` umbenannt, nie gelöscht und
# nie über eine frühere Sicherung geschrieben. Das Umbenennen ist eine Funktion des Repositorys
# (Regel 3), die Zeit kommt als Parameter (Unix-Zeit in Sekunden, UTC), damit der Name testbar ist.
# 1000000000 s ist 2001-09-09 01:46:40 UTC; Doppelpunkte sind in Dateinamen unter Windows nicht
# erlaubt und werden zu Bindestrichen.

const TIME: int = 1000000000
const EXPECTED_NAME: String = "savegame.corrupt-2001-09-09T01-46-40.json"


func _set_aside_path(file_name: String = EXPECTED_NAME) -> String:
	return test_directory.path_join(file_name)


func test_the_corrupt_file_is_renamed_to_a_name_with_the_time() -> void:
	write_text(save_path(), "kaputt {")

	var outcome := repository().set_aside_corrupt_save(TIME)

	assert_true(outcome.is_ok, "%s: %s" % [outcome.code, outcome.message])
	assert_true(FileAccess.file_exists(_set_aside_path()))
	assert_false(FileAccess.file_exists(save_path()), "die Hauptdatei ist weg")


func test_the_set_aside_file_keeps_its_content_byte_for_byte() -> void:
	write_text(save_path(), 'halber Inhalt {"a": 1, ')

	repository().set_aside_corrupt_save(TIME)

	assert_eq(read_text(_set_aside_path()), 'halber Inhalt {"a": 1, ')


func test_the_time_is_a_parameter_so_another_time_gives_another_name() -> void:
	write_text(save_path(), "kaputt")

	repository().set_aside_corrupt_save(TIME + 86400 + 61)

	assert_true(
		FileAccess.file_exists(_set_aside_path("savegame.corrupt-2001-09-10T01-47-41.json"))
	)


func test_an_earlier_set_aside_file_with_the_same_time_is_never_overwritten() -> void:
	write_text(save_path(), "erste")
	repository().set_aside_corrupt_save(TIME)
	write_text(save_path(), "zweite")

	var outcome := repository().set_aside_corrupt_save(TIME)

	assert_true(outcome.is_ok, "%s: %s" % [outcome.code, outcome.message])
	assert_eq(read_text(_set_aside_path()), "erste")
	assert_eq(read_text(_set_aside_path("savegame.corrupt-2001-09-09T01-46-40-2.json")), "zweite")


func test_a_third_set_aside_with_the_same_time_gets_the_next_number() -> void:
	for attempt in 3:
		write_text(save_path(), "Versuch %d" % attempt)
		repository().set_aside_corrupt_save(TIME)

	assert_eq(read_text(_set_aside_path()), "Versuch 0")
	assert_eq(
		read_text(_set_aside_path("savegame.corrupt-2001-09-09T01-46-40-2.json")), "Versuch 1"
	)
	assert_eq(
		read_text(_set_aside_path("savegame.corrupt-2001-09-09T01-46-40-3.json")), "Versuch 2"
	)


func test_without_a_main_file_there_is_nothing_to_set_aside_and_nothing_is_created() -> void:
	var outcome := repository().set_aside_corrupt_save(TIME)

	assert_true(outcome.is_ok, "%s: %s" % [outcome.code, outcome.message])
	assert_eq(DirAccess.get_files_at(test_directory).size(), 0)


func test_a_directory_in_place_of_the_main_file_is_set_aside_too() -> void:
	# Der Fall SAVE_READ_FAILED: Sonst käme "Neu anfangen" nie über den Ordner hinweg.
	DirAccess.make_dir_recursive_absolute(save_path())

	var outcome := repository().set_aside_corrupt_save(TIME)

	assert_true(outcome.is_ok, "%s: %s" % [outcome.code, outcome.message])
	assert_true(DirAccess.dir_exists_absolute(_set_aside_path()))
	assert_false(DirAccess.dir_exists_absolute(save_path()))


func test_the_temporary_file_is_left_alone() -> void:
	write_text(save_path(), "kaputt")
	write_text(save_path() + ".tmp", "tmp")

	repository().set_aside_corrupt_save(TIME)

	assert_eq(read_text(save_path() + ".tmp"), "tmp")


func test_after_setting_aside_the_next_load_is_a_new_character_and_saving_works() -> void:
	write_text(save_path(), "kaputt")
	var save_repository := repository()
	save_repository.set_aside_corrupt_save(TIME)

	var outcome := save_repository.load_game(game_content)
	var saved := save_repository.save_game(SaveData.create_new(game_content))

	assert_true((outcome as LoadedSave).is_new_character)
	assert_true(saved.is_ok, "%s: %s" % [saved.code, saved.message])
	assert_eq(read_text(_set_aside_path()), "kaputt", "die Sicherung bleibt unberührt")
