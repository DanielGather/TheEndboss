class_name ChangelogEntry
extends RefCounted
## Ein Abschnitt der Patchnotes: die Version, das Datum als Text (so, wie es in `CHANGELOG.md`
## steht) und die Stichpunkte ohne das führende "- ". Nach `create` wird das Objekt nie verändert.

## Die Version dieses Abschnitts, z. B. "0.1.1".
var version: String
## Das Datum, wie es in der Überschrift steht, z. B. "02.11.2026".
var date_text: String
## Die Stichpunkte in der Reihenfolge der Datei.
var lines: Array[String]


static func create(
	entry_version: String, entry_date_text: String, entry_lines: Array[String]
) -> ChangelogEntry:
	var entry := ChangelogEntry.new()
	entry.version = entry_version
	entry.date_text = entry_date_text
	entry.lines = entry_lines
	return entry
