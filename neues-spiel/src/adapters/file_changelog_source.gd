class_name FileChangelogSource
extends ChangelogSource
## Die Patchnotes aus der Datei `CHANGELOG.md` im Projekt. Im Spiel liegt sie im Paket (`res://`),
## aber nur, weil das Export-Preset sie ausdrücklich einschließt (`include_filter`): Godot
## exportiert `.md`-Dateien nicht von selbst. Der Pfad ist ein Parameter, damit Tests eine eigene
## Datei lesen.

## Der Pfad im Projekt bzw. im Spielpaket.
const DEFAULT_CHANGELOG_PATH: String = "res://CHANGELOG.md"

var _changelog_path: String


func _init(changelog_path: String = DEFAULT_CHANGELOG_PATH) -> void:
	_changelog_path = changelog_path


func load_text() -> String:
	if not FileAccess.file_exists(_changelog_path):
		return ""
	return FileAccess.get_file_as_string(_changelog_path)
