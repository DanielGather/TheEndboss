extends Node
## SaveService (Autoload): dünner Wrapper über ein `SaveRepository`, das per `setup` hereinkommt
## (Regel 3: der Rest des Spiels kennt nur die Schnittstelle; Tests nehmen eine Fälschung). Er
## ersetzt `persist` im `gameStore.ts` von TheIdle (Netzwerk, Autosave-Timer, `beforeunload`).
##
## Gespeichert wird:
##   - nach jeder Anforderung (`request_save`): `GameState` fordert nach jeder Spieleraktion und bei
##     Lauf- oder Kampfende an,
##   - bei `NOTIFICATION_WM_CLOSE_REQUEST` (ersetzt `beforeunload`),
##   - bei `NOTIFICATION_APPLICATION_FOCUS_OUT` (ersetzt `visibilitychange`).
## Es gibt keinen Autosave-Timer und keine `_process`-Schleife (Beschluss 22): Der Spielstand ändert
## sich nur durch Aktionen, und jede löst ein Speichern aus.
##
## Anforderungen während eines laufenden Speicherns werden zusammengefasst: Danach wird einmal der
## neueste Stand geschrieben, nicht jeder dazwischen.
##
## Nach einem Ladefehler speichert der Service nicht, bis der Spieler entschieden hat (Beschluss
## 29), auch nicht bei Fokusverlust oder Schließen. "Neu anfangen" (`start_new_character`) sichert
## die beschädigte Datei vorher; "Beenden" fasst nichts an. Schlägt ein Speichern fehl, meldet er es
## mit `save_failed` (Code und Meldung, nie Spielstandinhalte); das Spiel bleibt spielbar, geloggt
## wird in `GameState`.
##
## Der Service hat bewusst keinen `class_name`: Ein Autoload-Skript mit `class_name` verdeckt den
## Autoload-Namen. Tests laden das Skript und erzeugen eine eigene Instanz.

## Das letzte Speichern ist gescheitert. `code` ist ein `SAVE_*`-Code (siehe `ErrorCodes`).
signal save_failed(code: String, message: String)

var _repository: SaveRepository = null
## Nach einem Ladefehler: nichts schreiben, bis der Spieler entschieden hat.
var _is_blocked: bool = false
var _is_saving: bool = false
## Der Stand, der als Nächstes geschrieben werden soll (zusammengefasste Anforderungen).
var _pending_save_data: SaveData = null
## Der zuletzt übergebene oder geladene Stand: Den schreiben Schließen und Fokusverlust.
var _current_save_data: SaveData = null


## Setzt das Repository (in der Produktion `LocalFileSaveRepository`, in Tests eine Fälschung) und
## vergisst Zustand, Blockade und Stand des vorigen.
func setup(repository: SaveRepository) -> void:
	_repository = repository
	_is_blocked = false
	_is_saving = false
	_pending_save_data = null
	_current_save_data = null


func has_repository() -> bool:
	return _repository != null


## Wo der Spielstand liegt (Pfad des Betriebssystems, für die Anzeige im Ladefehler-Dialog); ohne
## Repository ein leerer Text.
func get_save_location() -> String:
	if _repository == null:
		return ""
	return _repository.get_location()


## Wartet der Service nach einem Ladefehler auf die Entscheidung des Spielers?
func is_blocked() -> bool:
	return _is_blocked


## Lädt den Spielstand. Erfolg ist ein `LoadedSave` (auch ein neuer Charakter). Bei einem Fehlschlag
## ist der Service blockiert, bis `start_new_character` gelingt oder das Spiel beendet wird.
func load_game(game_content: GameContent) -> Outcome:
	assert(_repository != null, "Der SaveService braucht erst setup(repository).")
	var outcome := _repository.load_game(game_content)
	_is_blocked = not outcome.is_ok
	_current_save_data = (outcome as LoadedSave).save_data if outcome.is_ok else null
	return outcome


## "Neu anfangen" nach einem Ladefehler: sichert die beschädigte Datei als
## `savegame.corrupt-<Zeit>.json` (nie löschen) und beginnt einen neuen Charakter, den der Service
## sofort schreibt. Scheitert das Sichern, bleibt der Service blockiert und schreibt nichts.
## Ohne Ladefehler tut er nichts: SAVE_NO_LOAD_FAILURE. `unix_time` ist die Zeit in Sekunden (UTC),
## sie kommt vom Aufrufer (`GameState`).
func start_new_character(game_content: GameContent, unix_time: int) -> Outcome:
	assert(_repository != null, "Der SaveService braucht erst setup(repository).")
	if not _is_blocked:
		return Outcome.failure(
			ErrorCodes.SAVE_NO_LOAD_FAILURE,
			"Es gibt keinen Ladefehler, der Spielstand wird nicht angefasst."
		)

	var set_aside_outcome := _repository.set_aside_corrupt_save(unix_time)
	if not set_aside_outcome.is_ok:
		return set_aside_outcome

	var new_save_data := SaveData.create_new(game_content)
	_is_blocked = false
	request_save(new_save_data)
	return LoadedSave.create(new_save_data, true)


## Fordert das Speichern dieses Stands an. Läuft gerade ein Speichern, wird der Stand vorgemerkt
## und danach einmal geschrieben (die neueste von mehreren Anforderungen gewinnt). Blockiert: tut
## nichts.
func request_save(save_data: SaveData) -> void:
	assert(_repository != null, "Der SaveService braucht erst setup(repository).")
	_current_save_data = save_data
	if _is_blocked:
		return

	_pending_save_data = save_data
	if _is_saving:
		return

	_is_saving = true
	var last_outcome := Outcome.success()
	while _pending_save_data != null:
		var data_to_write := _pending_save_data
		_pending_save_data = null
		last_outcome = _repository.save_game(data_to_write)
	_is_saving = false

	# Gemeldet wird erst, wenn nichts mehr läuft, und nur das letzte Ergebnis: Hat ein späteres
	# Schreiben den Stand gesichert, ist nichts mehr zu melden.
	if not last_outcome.is_ok:
		save_failed.emit(last_outcome.code, last_outcome.message)


func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_CLOSE_REQUEST and what != NOTIFICATION_APPLICATION_FOCUS_OUT:
		return
	if _repository != null and _current_save_data != null:
		request_save(_current_save_data)
