extends GutTest

# Neu (PRD_Dungeon_Skalierung 13.3, Schritt 14 und Akzeptanzkriterium 28): Der Supabase-Adapter des
# Dungeon-Fortschritts ist ein Platzhalter, der die Schnittstelle erfüllt; die Umwandlung zwischen
# Tabellenzeile und Eintrag ist fertig. Die Migration liegt im Repository und wird nicht ausgeführt.

const MIGRATION_PATH: String = "res://supabase/migrations/20261102000000_dungeon_progress.sql"


func test_it_fulfils_the_interface() -> void:
	var repository := SupabaseDungeonProgressRepository.new()

	assert_true(repository is DungeonProgressRepository)
	assert_true(repository.has_method("load_progress"))
	assert_true(repository.has_method("save_entry"))


func test_loading_and_saving_report_that_the_server_is_not_connected() -> void:
	var repository := SupabaseDungeonProgressRepository.new()

	var load_outcome := repository.load_progress()
	assert_push_error(ErrorCodes.SUPABASE_NOT_CONNECTED)
	var save_outcome := repository.save_entry("crypt", DungeonProgressEntry.create(1, 1))
	assert_push_error(ErrorCodes.SUPABASE_NOT_CONNECTED)

	assert_false(load_outcome.is_ok)
	assert_eq(load_outcome.code, ErrorCodes.SUPABASE_NOT_CONNECTED)
	assert_false(save_outcome.is_ok)
	assert_eq(save_outcome.code, ErrorCodes.SUPABASE_NOT_CONNECTED)


func test_a_row_becomes_an_entry() -> void:
	var entry := SupabaseDungeonProgressRepository.entry_from_row(
		{"dungeon_id": "crypt", "highest_cleared_tier": 7, "last_selected_tier": 8}
	)

	assert_eq(entry.highest_cleared_tier, 7)
	assert_eq(entry.last_selected_tier, 8)


func test_numbers_from_json_as_floats_count_as_whole_numbers() -> void:
	var entry := SupabaseDungeonProgressRepository.entry_from_row(
		{"highest_cleared_tier": 3.0, "last_selected_tier": 4.0}
	)

	assert_eq(entry.highest_cleared_tier, 3)
	assert_eq(entry.last_selected_tier, 4)


func test_a_broken_row_gives_no_entry() -> void:
	for broken_row: Dictionary in [
		{},
		{"highest_cleared_tier": 1},
		{"highest_cleared_tier": "1", "last_selected_tier": 1},
		{"highest_cleared_tier": 1.5, "last_selected_tier": 1},
		{"highest_cleared_tier": -1, "last_selected_tier": 1},
		{"highest_cleared_tier": 0, "last_selected_tier": 0},
	]:
		assert_null(SupabaseDungeonProgressRepository.entry_from_row(broken_row), str(broken_row))


func test_an_entry_becomes_a_row_and_back() -> void:
	var original := DungeonProgressEntry.create(5, 6)

	var row := SupabaseDungeonProgressRepository.entry_to_row("crypt", original)
	var restored := SupabaseDungeonProgressRepository.entry_from_row(row)

	assert_eq(row["dungeon_id"], "crypt")
	assert_eq(row["highest_cleared_tier"], 5)
	assert_eq(restored.highest_cleared_tier, 5)
	assert_eq(restored.last_selected_tier, 6)


func test_the_migration_is_in_the_repository_and_describes_the_table_with_row_level_security(
) -> void:
	var sql := FileAccess.get_file_as_string(MIGRATION_PATH)

	assert_string_contains(sql, "create table public.dungeon_progress")
	assert_string_contains(sql, "highest_cleared_tier int  not null default 0")
	assert_string_contains(sql, "last_selected_tier   int  not null default 1")
	assert_string_contains(sql, "primary key (user_id, dungeon_id)")
	assert_string_contains(sql, "enable row level security")
	assert_string_contains(sql, "auth.uid() = user_id")


func test_the_columns_match_the_save_document_keys() -> void:
	var document := (
		SaveData
		. create_new(SaveFixture.load_content())
		. with_dungeon_progress(
			{"crypt": DungeonProgressEntry.create(1, 2)} as Dictionary[String, DungeonProgressEntry]
		)
		. to_dict()
	)

	var entry_document: Dictionary = document["dungeon_progress"]["crypt"]

	assert_true(entry_document.has(SupabaseDungeonProgressRepository.COLUMN_HIGHEST_CLEARED_TIER))
	assert_true(entry_document.has(SupabaseDungeonProgressRepository.COLUMN_LAST_SELECTED_TIER))
