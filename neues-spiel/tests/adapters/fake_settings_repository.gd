class_name FakeSettingsRepository
extends SettingsRepository
## Test-Fälschung eines `SettingsRepository`: schreibt nichts auf die Platte, merkt sich nur die
## Version und lässt das Speichern gelingen oder scheitern. Für die Tests der Hauptszene.

## Was `load_last_seen_version` liefert (leer = erster Start).
var last_seen_version: String = ""
## Was `save_last_seen_version` liefert. null = Erfolg.
var save_outcome: Outcome = null
## Die Versionen, die gespeichert wurden, in der Reihenfolge.
var saved_versions: Array[String] = []
## Was `load_audio_settings` liefert (null = noch keine gespeichert).
var audio_settings: AudioSettings = null
## Was `save_audio_settings` liefert. null = Erfolg.
var save_audio_outcome: Outcome = null
## Wie oft `save_audio_settings` aufgerufen wurde.
var audio_save_count: int = 0
## Was `load_window_open_mode` liefert.
var window_open_mode: WindowOpenMode.Mode = WindowOpenMode.Mode.FLOATING
## Was `save_window_open_mode` liefert. null = Erfolg.
var save_window_open_mode_outcome: Outcome = null
## Was `load_ui_settings` liefert (null = noch keine gespeichert).
var ui_settings: UiSettings = null
## Was `save_ui_settings` liefert. null = Erfolg.
var save_ui_outcome: Outcome = null
## Wie oft `save_ui_settings` aufgerufen wurde.
var ui_save_count: int = 0
## Was `load_damage_meter_settings` liefert (null = noch keine gespeichert).
var damage_meter_settings: DamageMeterSettings = null
## Was `save_damage_meter_settings` liefert. null = Erfolg.
var save_damage_meter_outcome: Outcome = null


func load_last_seen_version() -> String:
	return last_seen_version


func save_last_seen_version(version: String) -> Outcome:
	saved_versions.append(version)
	if save_outcome != null:
		return save_outcome
	last_seen_version = version
	return Outcome.success()


func load_audio_settings(_fallback: AudioSettings) -> AudioSettings:
	return audio_settings


func save_audio_settings(settings: AudioSettings) -> Outcome:
	audio_save_count += 1
	if save_audio_outcome != null:
		return save_audio_outcome
	audio_settings = settings
	return Outcome.success()


func load_window_open_mode(_fallback: WindowOpenMode.Mode) -> WindowOpenMode.Mode:
	return window_open_mode


func save_window_open_mode(mode: WindowOpenMode.Mode) -> Outcome:
	if save_window_open_mode_outcome != null:
		return save_window_open_mode_outcome
	window_open_mode = mode
	return Outcome.success()


func load_ui_settings(_config: InterfaceConfig) -> UiSettings:
	return ui_settings


func save_ui_settings(settings: UiSettings) -> Outcome:
	ui_save_count += 1
	if save_ui_outcome != null:
		return save_ui_outcome
	ui_settings = settings
	return Outcome.success()


func load_damage_meter_settings(_config: DamageMeterConfig) -> DamageMeterSettings:
	return damage_meter_settings


func save_damage_meter_settings(settings: DamageMeterSettings) -> Outcome:
	if save_damage_meter_outcome != null:
		return save_damage_meter_outcome
	damage_meter_settings = settings
	return Outcome.success()
