class_name BuildInfoAdapter
extends RefCounted
## Die Spielversion (Regel 3: `ProjectSettings` kommt nur in `adapters/` vor). Sie steht in
## `project.godot` unter `application/config/version` und erscheint im Hauptmenü, in Bestzeiten
## und damit in Fehlermeldungen von Testern.

## Der Wert, falls `project.godot` keine Version nennt.
const UNKNOWN_VERSION: String = "unbekannt"


## Die Version aus `project.godot`, z. B. "0.1.0".
static func get_version() -> String:
	var version: String = ProjectSettings.get_setting("application/config/version", "")
	return version if not version.is_empty() else UNKNOWN_VERSION
