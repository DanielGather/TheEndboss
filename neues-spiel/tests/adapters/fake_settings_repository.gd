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
