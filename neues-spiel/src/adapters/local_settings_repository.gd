class_name LocalSettingsRepository
extends SettingsRepository
## Die Einstellungen als Godot-`ConfigFile` (Textdatei im INI-Stil) unter `user://settings.cfg`.
## Der Pfad ist ein Parameter, damit Tests in ein Temp-Verzeichnis schreiben. Beim Speichern bleiben
## fremde Schlüssel der Datei erhalten.

## Der echte Pfad (unter Windows `%APPDATA%\Godot\app_userdata\TheEndboss`).
const DEFAULT_SETTINGS_PATH: String = "user://settings.cfg"

const _SECTION: String = "general"
const _LAST_SEEN_VERSION_KEY: String = "last_seen_version"

var _settings_path: String


func _init(settings_path: String = DEFAULT_SETTINGS_PATH) -> void:
	_settings_path = settings_path


func load_last_seen_version() -> String:
	var config_file := ConfigFile.new()
	if config_file.load(_settings_path) != OK:
		return ""
	return str(config_file.get_value(_SECTION, _LAST_SEEN_VERSION_KEY, ""))


func save_last_seen_version(version: String) -> Outcome:
	var config_file := ConfigFile.new()
	# Eine fehlende oder kaputte Datei ist kein Hindernis: Dann entsteht eine neue.
	config_file.load(_settings_path)
	config_file.set_value(_SECTION, _LAST_SEEN_VERSION_KEY, version)
	var save_error := config_file.save(_settings_path)
	if save_error != OK:
		return Outcome.failure(
			ErrorCodes.SETTINGS_WRITE_FAILED,
			(
				'Die Einstellungen "%s" ließen sich nicht schreiben: %s'
				% [_settings_path, error_string(save_error)]
			)
		)
	return Outcome.success()
