extends SaveFileTestCase

# Neu, ohne TS-Vorlage (Beschluss 29): Der Weg einer beschädigten Datei durch `GameState`,
# `SaveService` und das echte `LocalFileSaveRepository` in einem Temp-Verzeichnis (nie der echte
# Spielstandpfad). Ladefehler -> kein Speichern, bis der Spieler entscheidet; "Neu anfangen" sichert
# die Datei und beginnt einen neuen Charakter; die beschädigte Datei wird nie überschrieben.

const GameStateScript = preload("res://src/autoloads/game_state.gd")
const SaveServiceScript = preload("res://src/autoloads/save_service.gd")
const DAMAGED_TEXT: String = '{"schema_version": 1, "inventory": {"ingot_copper": '

var _save_service: SaveServiceScript
var _game_state: GameStateScript


func _start_game() -> void:
	_save_service = autofree(SaveServiceScript.new())
	_save_service.setup(repository())
	_game_state = autofree(GameStateScript.new())
	_game_state.setup(game_content, _save_service)
	_game_state.load_game()


## Die gesicherten Kopien neben dem Spielstand (`savegame.corrupt-<Zeit>.json`).
func _set_aside_files() -> Array[String]:
	var set_aside_files: Array[String] = []
	for file_name in DirAccess.get_files_at(test_directory):
		if file_name.begins_with("savegame.corrupt-"):
			set_aside_files.append(test_directory.path_join(file_name))
	return set_aside_files


func test_a_damaged_file_stops_the_game_and_nothing_is_written_until_the_player_decides() -> void:
	write_text(save_path(), DAMAGED_TEXT)

	_start_game()
	assert_push_error("SAVE_FILE_CORRUPT")
	var refused := _game_state.collect_dungeon_loot({"raw_ore_copper": 3})
	_save_service._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	_save_service._notification(NOTIFICATION_WM_CLOSE_REQUEST)

	assert_eq(_game_state.load_state, GameStateScript.LoadState.LOAD_FAILED)
	assert_eq(refused.code, ErrorCodes.GAME_STATE_NOT_LOADED)
	assert_eq(read_text(save_path()), DAMAGED_TEXT, "die beschädigte Datei ist unberührt")
	assert_eq(_set_aside_files().size(), 0, "und nichts wurde umbenannt")


func test_starting_anew_keeps_the_damaged_file_and_writes_a_new_character() -> void:
	write_text(save_path(), DAMAGED_TEXT)
	_start_game()
	assert_push_error("SAVE_FILE_CORRUPT")

	var outcome := _game_state.start_new_character_after_load_failure()

	assert_true(outcome.is_ok, "%s: %s" % [outcome.code, outcome.message])
	var set_aside_files := _set_aside_files()
	assert_eq(set_aside_files.size(), 1)
	assert_eq(read_text(set_aside_files[0]), DAMAGED_TEXT, "die gesicherte Kopie ist identisch")
	var restarted := loaded(repository().load_game(game_content))
	assert_eq(restarted.to_dict(), SaveData.create_new(game_content).to_dict())


func test_after_starting_anew_the_game_saves_into_the_new_file_and_not_into_the_copy() -> void:
	write_text(save_path(), DAMAGED_TEXT)
	_start_game()
	assert_push_error("SAVE_FILE_CORRUPT")
	_game_state.start_new_character_after_load_failure()

	_game_state.collect_dungeon_loot({"raw_ore_copper": 3})

	var saved := loaded(repository().load_game(game_content))
	assert_eq(SaveFixture.material_quantities(saved.holdings, game_content), {"raw_ore_copper": 3})
	assert_eq(read_text(_set_aside_files()[0]), DAMAGED_TEXT, "die Kopie bleibt unverändert")


func test_a_played_game_is_found_again_after_a_restart() -> void:
	_start_game()
	_game_state.collect_dungeon_loot({"raw_ore_copper": 10})
	_game_state.craft_smelting_recipe("smelt_ingot_copper")
	var played_state := _game_state.save_data.to_dict()

	_start_game()

	assert_true(_game_state.has_game())
	assert_eq(_game_state.save_data.to_dict(), played_state)
	assert_eq(_set_aside_files().size(), 0)
