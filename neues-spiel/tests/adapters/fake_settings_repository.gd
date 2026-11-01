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


func load_last_seen_version() -> String:
	return last_seen_version


func save_last_seen_version(version: String) -> Outcome:
	saved_versions.append(version)
	if save_outcome != null:
		return save_outcome
	last_seen_version = version
	return Outcome.success()
