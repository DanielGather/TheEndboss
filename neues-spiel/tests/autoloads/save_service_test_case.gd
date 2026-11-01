class_name SaveServiceTestCase
extends GutTest
## Gemeinsame Hilfen der `SaveService`-Tests: eine eigene Instanz des Autoload-Skripts (ohne
## Szenenbaum, der echte Autoload bleibt unberührt) mit einer `FakeSaveRepository`.

const SaveServiceScript = preload("res://src/autoloads/save_service.gd")
const NEW_CHARACTER_TIME: int = 1000000000

var game_content: GameContent
var repository: FakeSaveRepository
var service: SaveServiceScript


func before_all() -> void:
	game_content = SaveFixture.load_content()


func before_each() -> void:
	repository = FakeSaveRepository.new()
	service = autofree(SaveServiceScript.new())
	service.setup(repository)


## Ein neuer Charakter mit `kill_count` Kills: Zum Unterscheiden zweier Stände.
func save_data_with_kills(kill_count: int) -> SaveData:
	var save_data := SaveData.create_new(game_content)
	save_data.account_stats = AccountStats.create(0, 0.0, kill_count, 0, 0, 0)
	return save_data


func kills_of(document: Dictionary) -> int:
	return int(document["account_stats"]["dungeon_kill_count"])


func damaged_file_outcome() -> Outcome:
	return Outcome.failure(ErrorCodes.SAVE_FILE_CORRUPT, "kaputt")
