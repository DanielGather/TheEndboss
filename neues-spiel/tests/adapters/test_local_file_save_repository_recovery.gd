extends SaveFileTestCase

# Neu, ohne TS-Vorlage (Beschluss 30): Unter Windows entfernt Godots `rename` die Zieldatei und
# verschiebt dann; ein Absturz genau dazwischen lässt nur die vollständig geschriebene `.tmp`
# zurück.
# `LocalFileSaveRepository.load_game` stellt daraus wieder her, aber nur unter diesen Bedingungen:
#   - Die Hauptdatei fehlt UND die `.tmp` besteht die volle Prüfung von `SaveData.from_dict`:
#     sie wird geladen (kein neuer Charakter).
#   - Die Hauptdatei existiert: die `.tmp` wird ignoriert, auch wenn die Hauptdatei beschädigt ist.
#   - Die Hauptdatei fehlt und die `.tmp` ist ungültig (Absturz beim allerersten Speichern, halb
#     geschrieben, oder ein Dokument, das die Prüfung nicht besteht): ein neuer Charakter.
# Das Laden schreibt nie: Die `.tmp` bleibt liegen, bis das nächste Speichern sie ersetzt.
# Alle Dateien liegen im Temp-Verzeichnis (SaveFileTestCase).


func _temporary_path() -> String:
	return save_path() + ".tmp"


func _write_document(path: String, save_data: SaveData) -> void:
	write_text(path, JSON.stringify(save_data.to_dict(), "\t", true, true))


func test_a_missing_main_file_with_a_valid_temporary_file_loads_the_temporary_file() -> void:
	_write_document(_temporary_path(), SaveFixture.rich_save())

	var outcome := repository().load_game(game_content)

	var save_data := loaded(outcome)
	assert_false((outcome as LoadedSave).is_new_character, "kein neuer Charakter")
	assert_eq(save_data.to_dict(), SaveFixture.rich_save().to_dict())


func test_an_existing_main_file_wins_over_the_temporary_file() -> void:
	_write_document(save_path(), SaveFixture.rich_save())
	_write_document(_temporary_path(), SaveData.create_new(game_content))

	var save_data := loaded(repository().load_game(game_content))

	assert_eq(save_data.to_dict(), SaveFixture.rich_save().to_dict())


func test_a_corrupt_main_file_is_not_replaced_by_a_valid_temporary_file() -> void:
	write_text(save_path(), "kaputt {")
	_write_document(_temporary_path(), SaveFixture.rich_save())

	var outcome := repository().load_game(game_content)

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.SAVE_FILE_CORRUPT)
	assert_eq(read_text(save_path()), "kaputt {", "die Hauptdatei bleibt, wie sie ist")


func test_a_missing_main_file_with_garbage_in_the_temporary_file_is_a_new_character() -> void:
	write_text(_temporary_path(), "das ist kein json {{{")

	var outcome := repository().load_game(game_content)

	loaded(outcome)
	assert_true((outcome as LoadedSave).is_new_character)


func test_a_missing_main_file_with_a_half_written_temporary_file_is_a_new_character() -> void:
	var full_text := JSON.stringify(SaveFixture.rich_save().to_dict(), "\t", true, true)
	write_text(_temporary_path(), full_text.substr(0, int(full_text.length() / 2.0)))

	var outcome := repository().load_game(game_content)

	loaded(outcome)
	assert_true((outcome as LoadedSave).is_new_character)


func test_a_missing_main_file_with_an_empty_temporary_file_is_a_new_character() -> void:
	write_text(_temporary_path(), "")

	assert_true((repository().load_game(game_content) as LoadedSave).is_new_character)


func test_a_temporary_file_that_fails_the_full_check_is_a_new_character() -> void:
	# Gültiges JSON, aber ein unbekanntes Item in einer Tasche: from_dict lehnt es ab.
	var document := SaveFixture.rich_document()
	document["bag_contents"]["starter-bag-0-bag_ore"][0]["item_id"] = "does_not_exist"
	write_text(_temporary_path(), JSON.stringify(document))

	var outcome := repository().load_game(game_content)

	loaded(outcome)
	assert_true((outcome as LoadedSave).is_new_character)
	assert_eq(
		(outcome as LoadedSave).save_data.to_dict(), SaveData.create_new(game_content).to_dict()
	)


func test_loading_from_the_temporary_file_does_not_write_anything() -> void:
	_write_document(_temporary_path(), SaveFixture.rich_save())

	repository().load_game(game_content)

	assert_false(FileAccess.file_exists(save_path()), "die Hauptdatei wird nicht angelegt")
	assert_true(FileAccess.file_exists(_temporary_path()), "die .tmp bleibt liegen")


func test_the_next_save_after_a_recovery_writes_the_main_file_and_removes_the_temporary_file(
) -> void:
	_write_document(_temporary_path(), SaveFixture.rich_save())
	var save_repository := repository()
	var recovered := loaded(save_repository.load_game(game_content))

	var saved := save_repository.save_game(recovered)

	assert_true(saved.is_ok, "%s: %s" % [saved.code, saved.message])
	assert_true(FileAccess.file_exists(save_path()))
	assert_false(FileAccess.file_exists(_temporary_path()))
	assert_eq(
		loaded(save_repository.load_game(game_content)).to_dict(), SaveFixture.rich_save().to_dict()
	)
