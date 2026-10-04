class_name FakeSaveRepository
extends SaveRepository
## Test-Fälschung eines `SaveRepository`: schreibt nichts auf die Platte, merkt sich nur, was
## geschrieben wurde, und lässt die Tests Laden, Speichern und Sichern gelingen oder scheitern.
## Für die Tests von `SaveService` und `GameState` (und später den Smoke-Test der Hauptszene).

## Ein Schnappschuss (`to_dict`) jedes gespeicherten Spielstands, in der Reihenfolge des Speicherns.
## Ein Schnappschuss, weil `SaveData` zwar nie verändert wird, ein Test aber den Stand zum Zeitpunkt
## des Speicherns sehen will.
var saved_documents: Array[Dictionary] = []
## Was `get_location` liefert.
var location: String = "fake://savegame.json"
## Was `load_game` liefert. null = Datei fehlt (ein neuer Charakter).
var load_outcome: Outcome = null
## Was `save_game` liefert. null = Erfolg.
var save_outcome: Outcome = null
## Was `set_aside_corrupt_save` liefert. null = Erfolg.
var set_aside_outcome: Outcome = null
## Die Zeiten der Aufrufe von `set_aside_corrupt_save`.
var set_aside_times: Array[int] = []
## Wie oft `load_game` aufgerufen wurde.
var load_count: int = 0
## Wird in `save_game` aufgerufen, bevor es zurückkehrt (zum Nachstellen von Anforderungen,
## die während eines laufenden Speicherns eintreffen).
var during_save: Callable = Callable()
## Die höchste Zahl gleichzeitig laufender Speichern (soll 1 bleiben).
var max_saves_in_progress: int = 0

var _saves_in_progress: int = 0


func save_game(save_data: SaveData) -> Outcome:
	_saves_in_progress += 1
	max_saves_in_progress = maxi(max_saves_in_progress, _saves_in_progress)
	saved_documents.append(save_data.to_dict())
	if during_save.is_valid():
		during_save.call()
	_saves_in_progress -= 1
	return Outcome.success() if save_outcome == null else save_outcome


func get_location() -> String:
	return location


func load_game(game_content: GameContent) -> Outcome:
	load_count += 1
	if load_outcome == null:
		return LoadedSave.create(SaveData.create_new(game_content), true)
	return load_outcome


func set_aside_corrupt_save(unix_time: int) -> Outcome:
	set_aside_times.append(unix_time)
	return Outcome.success() if set_aside_outcome == null else set_aside_outcome
