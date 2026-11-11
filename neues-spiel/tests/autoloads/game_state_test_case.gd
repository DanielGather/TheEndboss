class_name GameStateTestCase
extends GutTest
## Gemeinsame Hilfen der `GameState`-Tests: eine eigene Instanz des Autoload-Skripts (ohne
## Szenenbaum, der echte Autoload und der echte Spielstandpfad bleiben unberührt) mit einem eigenen
## `SaveService` und einer `FakeSaveRepository`. Beide Autoload-Skripte haben keinen `class_name`
## (er würde den Autoload-Namen verdecken) und werden deshalb als Skript geladen.

const GameStateScript = preload("res://src/autoloads/game_state.gd")
const SaveServiceScript = preload("res://src/autoloads/save_service.gd")
const HAT: String = "hat-1"

var game_content: GameContent
var repository: FakeSaveRepository
var save_service: SaveServiceScript
var game_state: GameStateScript


func before_all() -> void:
	game_content = SaveFixture.load_content()


func before_each() -> void:
	repository = FakeSaveRepository.new()
	save_service = autofree(SaveServiceScript.new())
	save_service.setup(repository)
	game_state = autofree(GameStateScript.new())
	game_state.setup(game_content, save_service)


## Lädt diesen Spielstand (er kommt aus der Fälschung) und beginnt danach erst, die Signale zu
## beobachten und die Schreibvorgänge zu zählen: Die Tests sehen nur, was eine Aktion auslöst.
func start_with(save_data: SaveData) -> void:
	repository.load_outcome = LoadedSave.create(save_data)
	game_state.load_game()
	repository.saved_documents.clear()
	watch_signals(game_state)


## Ein neuer Charakter (Starter-Items im Lager) mit diesen Materialien als Stapel im Lager.
func character_with_inventory(materials: Dictionary[String, int]) -> SaveData:
	return SaveFixture.with_materials(SaveData.create_new(game_content), materials, game_content)


## Ein Charakter mit einem Kupferhut im Lager (Instanz "hat-1" bei Spalte 6, Zeile 0, hinter den
## Starter-Items) und diesem Inventar.
func character_with_hat_in_the_storage(inventory: Dictionary[String, int] = {}) -> SaveData:
	var base := character_with_inventory(inventory)
	var storage: Array[GridItemEntry] = []
	storage.append_array(base.storage_grid)
	storage.append(GridItemEntry.create(HAT, "iron_hat", 6, 0, 0))
	return base.with_storage_grid(storage)


## Ein Charakter mit einem Kupferhut im aktiven Raster (Spalte 0, Zeile 0) und diesem Inventar.
func character_with_hat_in_the_active_grid(inventory: Dictionary[String, int] = {}) -> SaveData:
	var active: Array[GridItemEntry] = [GridItemEntry.create(HAT, "iron_hat", 0, 0, 0)]
	return character_with_inventory(inventory).with_active_grid(active)


## Der Zustand wurde gespeichert, genau einmal, und der gespeicherte Stand ist der des Spiels.
func assert_saved_once() -> void:
	assert_eq(repository.saved_documents.size(), 1, "genau einmal gespeichert")
	if repository.saved_documents.size() == 1:
		assert_eq(repository.saved_documents[0], game_state.save_data.to_dict())


func assert_not_saved() -> void:
	assert_eq(repository.saved_documents.size(), 0, "nichts gespeichert")


## Die Aktion scheiterte mit diesem Code: Zustand unverändert, nichts gespeichert, kein Signal.
func assert_rejected_without_effect(
	outcome: Outcome, expected_code: String, state_before: SaveData
) -> void:
	assert_false(outcome.is_ok, "erwartet eine Ablehnung (%s)" % expected_code)
	assert_eq(outcome.code, expected_code, outcome.message)
	assert_same(game_state.save_data, state_before, "der Zustand bleibt dasselbe Objekt")
	assert_not_saved()
	for signal_name: String in [
		"stats_changed",
		"skill_changed",
		"inventory_changed",
		"grid_changed",
		"item_upgrades_changed",
		"account_stats_changed",
		"boss_records_changed",
		"events_added"
	]:
		assert_signal_not_emitted(game_state, signal_name)
