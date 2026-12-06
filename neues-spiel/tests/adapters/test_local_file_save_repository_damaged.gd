extends SaveFileTestCase

# Neu, ohne TS-Vorlage: Beschädigte Dateien und Fehler beim Schreiben von
# `LocalFileSaveRepository`. Nichts davon darf abstürzen; jeder Fall ist ein `Outcome.failure()`
# mit stabilem Code (SAVE_FILE_CORRUPT, SAVE_READ_FAILED, SAVE_WRITE_FAILED oder der Code von
# `SaveData.from_dict`). Eine beschädigte Datei wird beim Laden nie verändert; was der Aufrufer
# damit macht (sichern, neu anfangen), entscheidet Phase 5.

# Beschädigte Datei


func test_a_file_with_garbage_gives_a_corrupt_file_code_and_no_crash() -> void:
	write_text(save_path(), "das ist kein json {{{")

	var outcome := repository().load_game(game_content)

	assert_false(outcome.is_ok)
	assert_false(outcome is LoadedSave)
	assert_eq(outcome.code, ErrorCodes.SAVE_FILE_CORRUPT)
	assert_string_contains(outcome.message, "savegame.json")


func test_an_empty_file_is_a_corrupt_file() -> void:
	write_text(save_path(), "")

	assert_eq(repository().load_game(game_content).code, ErrorCodes.SAVE_FILE_CORRUPT)


func test_a_truncated_file_is_a_corrupt_file() -> void:
	repository().save_game(SaveFixture.rich_save())
	var full_text := read_text(save_path())
	write_text(save_path(), full_text.substr(0, int(full_text.length() / 2.0)))

	assert_eq(repository().load_game(game_content).code, ErrorCodes.SAVE_FILE_CORRUPT)


func test_loading_a_corrupt_file_does_not_overwrite_it() -> void:
	write_text(save_path(), "kaputt")

	repository().load_game(game_content)

	assert_eq(read_text(save_path()), "kaputt")


func test_valid_json_with_a_wrong_structure_gives_the_code_of_the_check() -> void:
	write_text(save_path(), '{"schema_version": %d, "account_stats": 5}' % SaveData.SCHEMA_VERSION)

	var outcome := repository().load_game(game_content)

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.SAVE_INVALID_STRUCTURE)


func test_json_that_is_not_an_object_gives_the_structure_code() -> void:
	write_text(save_path(), "[1, 2, 3]")

	assert_eq(repository().load_game(game_content).code, ErrorCodes.SAVE_INVALID_STRUCTURE)


func test_a_save_of_another_schema_version_gives_the_version_code() -> void:
	write_text(save_path(), '{"schema_version": 99}')

	assert_eq(repository().load_game(game_content).code, ErrorCodes.UNKNOWN_SAVE_SCHEMA_VERSION)


func test_a_valid_document_with_an_unknown_item_gives_the_code_of_the_content_check() -> void:
	var document := SaveFixture.rich_document()
	document["bag_contents"]["starter-bag-0-bag_ore"][0]["item_id"] = "does_not_exist"
	write_text(save_path(), JSON.stringify(document))

	assert_eq(repository().load_game(game_content).code, ErrorCodes.SAVE_UNKNOWN_ITEM)


func test_a_path_that_is_a_directory_gives_a_read_failed_code() -> void:
	DirAccess.make_dir_recursive_absolute(save_path())

	var outcome := repository().load_game(game_content)

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.SAVE_READ_FAILED)


# Fehler beim Schreiben


func test_a_stale_temporary_file_from_a_crashed_save_is_replaced_and_ignored_by_loading() -> void:
	write_text(save_path() + ".tmp", "halb geschrieben {")
	var save_repository := repository()

	var before_saving := save_repository.load_game(game_content)
	var saved := save_repository.save_game(SaveFixture.rich_save())

	assert_true(
		(before_saving as LoadedSave).is_new_character, "die .tmp-Datei ist kein Spielstand"
	)
	assert_true(saved.is_ok, "%s: %s" % [saved.code, saved.message])
	assert_false(FileAccess.file_exists(save_path() + ".tmp"))


func test_a_failed_save_leaves_the_existing_save_untouched() -> void:
	var save_repository := repository()
	save_repository.save_game(SaveFixture.rich_save())
	var text_before := read_text(save_path())
	# Ein Ordner an der Stelle der .tmp-Datei: Sie lässt sich nicht schreiben.
	DirAccess.make_dir_recursive_absolute(save_path() + ".tmp")

	var saved := save_repository.save_game(SaveData.create_new(game_content))

	assert_false(saved.is_ok)
	assert_eq(saved.code, ErrorCodes.SAVE_WRITE_FAILED)
	assert_eq(read_text(save_path()), text_before)


func test_saving_into_a_directory_that_does_not_exist_fails_with_a_code() -> void:
	var missing_directory_repository := LocalFileSaveRepository.new(
		test_directory.path_join("no_such_directory").path_join("savegame.json")
	)

	var saved := missing_directory_repository.save_game(SaveFixture.rich_save())

	assert_false(saved.is_ok)
	assert_eq(saved.code, ErrorCodes.SAVE_WRITE_FAILED)
	assert_string_contains(saved.message, "savegame.json")
