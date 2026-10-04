class_name LocalFileSaveRepository
extends SaveRepository
## Der Spielstand als JSON-Datei (Beschluss 18: lokal statt Supabase). Das Dokument kommt von
## `SaveData.to_dict` und geht durch `SaveData.from_dict` zurück; hier stehen nur Datei und JSON.
##
## Atomar schreiben (Regel 10): erst vollständig in `<Pfad>.tmp`, dann über die Datei umbenennen.
## Bricht das Schreiben ab, bleibt der alte Spielstand unversehrt; eine liegengebliebene `.tmp`
## überschreibt das nächste Speichern. Unter Windows entfernt Godots `rename` die Zieldatei vor dem
## Verschieben (auf Linux und macOS ersetzt es sie atomar); ein Absturz genau dazwischen lässt nur
## die vollständige `.tmp` zurück. Deshalb stellt das Laden daraus wieder her (Beschluss 30), aber
## nur, wenn die Hauptdatei fehlt und die `.tmp` die volle Prüfung von `SaveData.from_dict`
## besteht. Existiert die Hauptdatei, wird die `.tmp` ignoriert, auch bei einer beschädigten.
##
## Der Pfad ist ein Parameter, damit Tests in ein Temp-Verzeichnis schreiben.

## Der echte Spielstandpfad (unter Windows `%APPDATA%\Godot\app_userdata\TheEndboss`).
const DEFAULT_SAVE_PATH: String = "user://savegame.json"

const _TEMPORARY_SUFFIX: String = ".tmp"

var _save_path: String


func _init(save_path: String = DEFAULT_SAVE_PATH) -> void:
	_save_path = save_path


func get_location() -> String:
	return ProjectSettings.globalize_path(_save_path)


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
	if _path_exists(_save_path):
		return _read_save_file(_save_path, game_content)

	# Keine Hauptdatei: Entweder ist es der allererste Start, oder ein Absturz beim Ersetzen hat nur
	# die vollständige .tmp zurückgelassen.
	var temporary_outcome := _read_save_file(_save_path + _TEMPORARY_SUFFIX, game_content)
	if temporary_outcome.is_ok:
		return temporary_outcome
	return LoadedSave.create(SaveData.create_new(game_content), true)


func set_aside_corrupt_save(unix_time: int) -> Outcome:
	if not _path_exists(_save_path):
		return Outcome.success()

	# Doppelpunkte sind in Dateinamen unter Windows nicht erlaubt.
	var time_text := Time.get_datetime_string_from_unix_time(unix_time).replace(":", "-")
	var base_path := _save_path.get_basename()
	var extension := _save_path.get_extension()
	var set_aside_path := "%s.corrupt-%s.%s" % [base_path, time_text, extension]
	# Godots rename ersetzt eine vorhandene Zieldatei: Eine frühere Sicherung darf nie überschrieben
	# werden, auch nicht bei zwei Sicherungen in derselben Sekunde.
	var attempt := 2
	while _path_exists(set_aside_path):
		set_aside_path = "%s.corrupt-%s-%d.%s" % [base_path, time_text, attempt, extension]
		attempt += 1

	var rename_error := DirAccess.rename_absolute(_save_path, set_aside_path)
	if rename_error != OK:
		return Outcome.failure(
			ErrorCodes.SAVE_WRITE_FAILED,
			(
				'Der Spielstand "%s" ließ sich nicht nach "%s" sichern: %s'
				% [_save_path, set_aside_path, error_string(rename_error)]
			)
		)
	return Outcome.success()


## Gibt es an diesem Pfad eine Datei oder einen Ordner? (Ein Ordner an der Stelle der Datei ist kein
## "fehlt", sondern ein Fehler beim Lesen.)
func _path_exists(path: String) -> bool:
	return FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(path)


## Liest und prüft eine Spielstand-Datei (Hauptdatei oder .tmp).
func _read_save_file(path: String, game_content: GameContent) -> Outcome:
	var save_file := FileAccess.open(path, FileAccess.READ)
	if save_file == null:
		var open_error := FileAccess.get_open_error()
		return Outcome.failure(
			ErrorCodes.SAVE_READ_FAILED,
			'Der Spielstand "%s" lässt sich nicht lesen: %s' % [path, error_string(open_error)]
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
				% [path, json.get_error_line(), json.get_error_message()]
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
