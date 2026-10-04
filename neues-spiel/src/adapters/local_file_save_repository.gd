class_name LocalFileSaveRepository
extends SaveRepository
## Der Spielstand als JSON-Datei (Beschluss 18: lokal statt Supabase). Das Dokument kommt von
## `SaveData.to_dict` und geht durch `SaveData.from_dict` zurück; hier stehen nur Datei und JSON.
##
## Atomar schreiben (Regel 10): erst vollständig in `<Pfad>.tmp`, dann über die Datei umbenennen.
## Bricht das Schreiben ab, bleibt der alte Spielstand unversehrt; eine liegengebliebene `.tmp`
## überschreibt das nächste Speichern, und das Laden liest sie nie. Unter Windows entfernt Godots
## `rename` die Zieldatei vor dem Verschieben (auf Linux und macOS ersetzt es sie atomar).
##
## Der Pfad ist ein Parameter, damit Tests in ein Temp-Verzeichnis schreiben.

## Der echte Spielstandpfad (unter Windows `%APPDATA%\Godot\app_userdata\TheEndboss`).
const DEFAULT_SAVE_PATH: String = "user://savegame.json"

const _TEMPORARY_SUFFIX: String = ".tmp"

var _save_path: String


func _init(save_path: String = DEFAULT_SAVE_PATH) -> void:
	_save_path = save_path


func save_game(save_data: SaveData) -> Outcome:
	var json_text := JSON.stringify(save_data.to_dict(), "\t", true, true)
	var temporary_path := _save_path + _TEMPORARY_SUFFIX

	var write_outcome := _write_text(temporary_path, json_text)
	if not write_outcome.is_ok:
		return write_outcome

	var rename_error := DirAccess.rename_absolute(temporary_path, _save_path)
	if rename_error != OK:
		DirAccess.remove_absolute(temporary_path)
		return Outcome.failure(
			ErrorCodes.SAVE_WRITE_FAILED,
			(
				'Der Spielstand "%s" ließ sich nicht ersetzen: %s'
				% [_save_path, error_string(rename_error)]
			)
		)
	return Outcome.success()


func load_game(game_content: GameContent) -> Outcome:
	var save_file := FileAccess.open(_save_path, FileAccess.READ)
	if save_file == null:
		var open_error := FileAccess.get_open_error()
		if open_error == ERR_FILE_NOT_FOUND:
			return LoadedSave.create(SaveData.create_new(game_content), true)
		return Outcome.failure(
			ErrorCodes.SAVE_READ_FAILED,
			(
				'Der Spielstand "%s" lässt sich nicht lesen: %s'
				% [_save_path, error_string(open_error)]
			)
		)

	var json_text := save_file.get_as_text()
	save_file.close()

	var json := JSON.new()
	var parse_error := json.parse(json_text)
	if parse_error != OK:
		return Outcome.failure(
			ErrorCodes.SAVE_FILE_CORRUPT,
			(
				'Der Spielstand "%s" ist kein gültiges JSON (Zeile %d: %s).'
				% [_save_path, json.get_error_line(), json.get_error_message()]
			)
		)
	return SaveData.from_dict(json.data, game_content)


## Schreibt den Text vollständig in die Datei; bei einem Fehler wird die halbe Datei entfernt.
func _write_text(path: String, text: String) -> Outcome:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return Outcome.failure(
			ErrorCodes.SAVE_WRITE_FAILED,
			(
				'Die Datei "%s" lässt sich nicht schreiben: %s'
				% [path, error_string(FileAccess.get_open_error())]
			)
		)

	file.store_string(text)
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		DirAccess.remove_absolute(path)
		return Outcome.failure(
			ErrorCodes.SAVE_WRITE_FAILED,
			(
				'Die Datei "%s" wurde nicht vollständig geschrieben: %s'
				% [path, error_string(write_error)]
			)
		)
	return Outcome.success()
