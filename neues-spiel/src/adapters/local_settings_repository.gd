class_name LocalSettingsRepository
extends SettingsRepository
## Die Einstellungen als Godot-`ConfigFile` (Textdatei im INI-Stil) unter `user://settings.cfg`.
## Der Pfad ist ein Parameter, damit Tests in ein Temp-Verzeichnis schreiben. Beim Speichern bleiben
## fremde Schlüssel der Datei erhalten.

## Der echte Pfad (unter Windows `%APPDATA%\Godot\app_userdata\TheEndboss`).
const DEFAULT_SETTINGS_PATH: String = "user://settings.cfg"

const _SECTION: String = "general"
const _LAST_SEEN_VERSION_KEY: String = "last_seen_version"
## Die Lautstärken stehen in einer eigenen Sektion (Schlüssel wie `AudioSettings.to_dict`).
const _AUDIO_SECTION: String = "audio"
## Die Öffnen-Art der Inventar-Fenster steht in der Sektion "inventory".
const _INVENTORY_SECTION: String = "inventory"
const _WINDOW_OPEN_MODE_KEY: String = "window_open_mode"
## Die UI-Größe steht in der Sektion "interface" (Schlüssel wie `UiSettings.to_dict`).
const _INTERFACE_SECTION: String = "interface"
## Sichtbarkeit und Lage des Damage-Meters (Schlüssel wie `DamageMeterSettings.to_dict`).
const _DAMAGE_METER_SECTION: String = "damage_meter"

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
	return _write(config_file)


func load_audio_settings(fallback: AudioSettings) -> AudioSettings:
	var config_file := ConfigFile.new()
	if config_file.load(_settings_path) != OK or not config_file.has_section(_AUDIO_SECTION):
		return null
	var stored_settings: Dictionary = {}
	for key: String in fallback.to_dict():
		if config_file.has_section_key(_AUDIO_SECTION, key):
			stored_settings[key] = config_file.get_value(_AUDIO_SECTION, key)
	if stored_settings.is_empty():
		return null
	return AudioSettings.from_dict(stored_settings, fallback)


func save_audio_settings(settings: AudioSettings) -> Outcome:
	var config_file := ConfigFile.new()
	config_file.load(_settings_path)
	var settings_to_store := settings.to_dict()
	for key: String in settings_to_store:
		config_file.set_value(_AUDIO_SECTION, key, settings_to_store[key])
	return _write(config_file)


func load_window_open_mode(fallback: WindowOpenMode.Mode) -> WindowOpenMode.Mode:
	var config_file := ConfigFile.new()
	if config_file.load(_settings_path) != OK:
		return fallback
	var stored_key := str(config_file.get_value(_INVENTORY_SECTION, _WINDOW_OPEN_MODE_KEY, ""))
	return WindowOpenMode.from_key(stored_key, fallback)


func save_window_open_mode(mode: WindowOpenMode.Mode) -> Outcome:
	var config_file := ConfigFile.new()
	config_file.load(_settings_path)
	config_file.set_value(_INVENTORY_SECTION, _WINDOW_OPEN_MODE_KEY, WindowOpenMode.to_key(mode))
	return _write(config_file)


func load_ui_settings(config: InterfaceConfig) -> UiSettings:
	var config_file := ConfigFile.new()
	if config_file.load(_settings_path) != OK or not config_file.has_section(_INTERFACE_SECTION):
		return null
	var stored_settings: Dictionary = {}
	for key: String in config_file.get_section_keys(_INTERFACE_SECTION):
		stored_settings[key] = config_file.get_value(_INTERFACE_SECTION, key)
	return UiSettings.from_dict(stored_settings, config)


func save_ui_settings(settings: UiSettings) -> Outcome:
	var config_file := ConfigFile.new()
	config_file.load(_settings_path)
	var settings_to_store := settings.to_dict()
	for key: String in settings_to_store:
		config_file.set_value(_INTERFACE_SECTION, key, settings_to_store[key])
	return _write(config_file)


func load_damage_meter_settings(config: DamageMeterConfig) -> DamageMeterSettings:
	var config_file := ConfigFile.new()
	if config_file.load(_settings_path) != OK or not config_file.has_section(_DAMAGE_METER_SECTION):
		return null
	var stored_settings: Dictionary = {}
	for key: String in config_file.get_section_keys(_DAMAGE_METER_SECTION):
		stored_settings[key] = config_file.get_value(_DAMAGE_METER_SECTION, key)
	return DamageMeterSettings.from_dict(stored_settings, config)


func save_damage_meter_settings(settings: DamageMeterSettings) -> Outcome:
	var config_file := ConfigFile.new()
	config_file.load(_settings_path)
	var settings_to_store := settings.to_dict()
	for key: String in settings_to_store:
		config_file.set_value(_DAMAGE_METER_SECTION, key, settings_to_store[key])
	return _write(config_file)


func _write(config_file: ConfigFile) -> Outcome:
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
