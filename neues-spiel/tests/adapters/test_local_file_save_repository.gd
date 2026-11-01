extends SaveFileTestCase

# Neu, ohne TS-Vorlage: In TheIdle liegt der Spielstand in der Supabase-Tabelle `character_saves`
# (Beschluss 18: lokal bleiben). Hier schreibt `LocalFileSaveRepository` das Dokument von
# `SaveData.to_dict` als JSON in eine Datei, atomar (erst `.tmp`, dann umbenennen), und liest es mit
# `SaveData.from_dict` zurück. Diese Datei: der Normalfall (fehlende Datei, Speichern, Laden).
# Beschädigte Dateien und Fehler beim Schreiben: test_local_file_save_repository_damaged.gd.
#
# Der Pfad ist ein Parameter. Die Tests schreiben in ein eigenes Verzeichnis unter
# `OS.get_temp_dir()` und räumen es danach auf (SaveFileTestCase), nie in den echten
# Spielstandpfad (`user://`).


func test_the_tests_write_into_a_temp_directory_and_never_into_the_real_save_path() -> void:
	assert_false(test_directory.begins_with(ProjectSettings.globalize_path("user://")))
	assert_true(LocalFileSaveRepository.DEFAULT_SAVE_PATH.begins_with("user://"))
	assert_ne(save_path(), LocalFileSaveRepository.DEFAULT_SAVE_PATH)
	assert_true(DirAccess.dir_exists_absolute(test_directory))


func test_it_is_a_save_repository() -> void:
	assert_true(repository() is SaveRepository)


# Fehlende Datei


func test_a_missing_file_gives_a_new_character() -> void:
	var outcome := repository().load_game(game_content)

	var save_data := loaded(outcome)
	assert_true((outcome as LoadedSave).is_new_character)
	assert_eq(save_data.to_dict(), SaveData.create_new(game_content).to_dict())
	assert_eq(save_data.storage_grid.size(), 3, "die Starter-Items")


func test_loading_a_missing_file_does_not_create_it() -> void:
	repository().load_game(game_content)

	assert_false(FileAccess.file_exists(save_path()))


# Speichern und Laden


func test_saving_and_loading_gives_an_identical_save() -> void:
	var save_repository := repository()
	var original := SaveFixture.rich_save()

	var saved := save_repository.save_game(original)
	var outcome := save_repository.load_game(game_content)

	assert_true(saved.is_ok, "%s: %s" % [saved.code, saved.message])
	var loaded_save_data := loaded(outcome)
	assert_false((outcome as LoadedSave).is_new_character)
	assert_eq(loaded_save_data.to_dict(), original.to_dict())


func test_a_second_repository_on_the_same_path_reads_what_the_first_wrote() -> void:
	repository().save_game(SaveFixture.rich_save())

	var loaded_save_data := loaded(repository().load_game(game_content))

	assert_eq(loaded_save_data.to_dict(), SaveFixture.rich_save().to_dict())


func test_saving_again_replaces_the_old_save() -> void:
	var save_repository := repository()
	save_repository.save_game(SaveFixture.rich_save())
	var newer := SaveData.create_new(game_content)

	var saved := save_repository.save_game(newer)

	assert_true(saved.is_ok, "%s: %s" % [saved.code, saved.message])
	assert_eq(loaded(save_repository.load_game(game_content)).to_dict(), newer.to_dict())


func test_saving_leaves_no_temporary_file_behind() -> void:
	repository().save_game(SaveFixture.rich_save())

	assert_true(FileAccess.file_exists(save_path()))
	assert_false(FileAccess.file_exists(save_path() + ".tmp"))


func test_the_file_is_readable_json_with_the_schema_version() -> void:
	repository().save_game(SaveFixture.rich_save())

	var document: Variant = JSON.parse_string(read_text(save_path()))

	assert_eq(typeof(document), TYPE_DICTIONARY)
	assert_eq(int(document["schema_version"]), SaveData.SCHEMA_VERSION)
	assert_string_contains(read_text(save_path()), "\n", "mit Einrückung, lesbar für Menschen")


func test_a_damage_total_keeps_its_precision_in_the_file() -> void:
	var save_data := SaveFixture.rich_save()
	save_data.account_stats = AccountStats.create(2, 0.1 + 0.2, 17, 0, 0, 0)
	var save_repository := repository()

	save_repository.save_game(save_data)

	var loaded_save_data := loaded(save_repository.load_game(game_content))
	assert_eq(loaded_save_data.account_stats.total_damage_dealt, 0.1 + 0.2)
