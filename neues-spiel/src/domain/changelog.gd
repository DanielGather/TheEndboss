class_name Changelog
extends RefCounted
## Die Patchnotes als Liste von Abschnitten (neu; Quelle ist `CHANGELOG.md`). Reine Logik ohne
## Dateizugriff (Regel 5): Den Text liest ein Adapter (`ChangelogSource`).
##
## Format: Pro Version eine Überschrift `## <Version> – <Datum>`, darunter Stichpunkte mit `- `.
## Alle anderen Zeilen (die Zeile `# Patchnotes`, Leerzeilen, Fließtext, Überschriften mit
## ungültiger Version) werden ignoriert; Stichpunkte vor der ersten gültigen Überschrift auch.
## Eine leere oder kaputte Datei ergibt einen leeren Changelog, nie einen Fehler.

const _HEADING_PREFIX: String = "## "
const _BULLET_PREFIX: String = "- "

var _entries: Array[ChangelogEntry] = []


## Liest den Text. Die Reihenfolge der Abschnitte bleibt die der Datei (neueste oben).
static func parse(changelog_text: String) -> Changelog:
	var changelog := Changelog.new()
	var open_heading: Dictionary[String, String] = {}
	var open_lines: Array[String] = []

	for raw_line in changelog_text.split("\n"):
		var line := raw_line.strip_edges()
		if line.begins_with(_HEADING_PREFIX):
			changelog._close_entry(open_heading, open_lines)
			open_heading = _parse_heading(line.trim_prefix(_HEADING_PREFIX))
			open_lines = []
		elif not open_heading.is_empty() and line.begins_with(_BULLET_PREFIX):
			var bullet_text := line.trim_prefix(_BULLET_PREFIX).strip_edges()
			if not bullet_text.is_empty():
				open_lines.append(bullet_text)
	changelog._close_entry(open_heading, open_lines)
	return changelog


## Alle Abschnitte in der Reihenfolge der Datei.
func get_entries() -> Array[ChangelogEntry]:
	return _entries.duplicate()


## Alle Abschnitte, deren Version neuer ist als `version` (und höchstens `up_to_version`, wenn
## angegeben), neueste zuerst. Ist eine der Versionen ungültig, gibt es nichts.
func get_entries_newer_than(version: String, up_to_version: String = "") -> Array[ChangelogEntry]:
	var lower_bound := GameVersion.parse(version) as GameVersion
	if lower_bound == null:
		return []
	var upper_bound: GameVersion = null
	if not up_to_version.is_empty():
		upper_bound = GameVersion.parse(up_to_version) as GameVersion
		if upper_bound == null:
			return []

	var newer_entries: Array[ChangelogEntry] = []
	for entry in _entries:
		var entry_version := GameVersion.parse(entry.version) as GameVersion
		if GameVersion.compare(entry_version, lower_bound) <= 0:
			continue
		if upper_bound != null and GameVersion.compare(entry_version, upper_bound) > 0:
			continue
		newer_entries.append(entry)
	newer_entries.sort_custom(_is_newer)
	return newer_entries


## Der Abschnitt dieser Version (`null`, wenn es keinen gibt).
func find_entry(version: String) -> ChangelogEntry:
	for entry in _entries:
		if entry.version == version:
			return entry
	return null


func _close_entry(heading: Dictionary[String, String], entry_lines: Array[String]) -> void:
	if heading.is_empty():
		return
	_entries.append(ChangelogEntry.create(heading["version"], heading["date_text"], entry_lines))


## "0.1.1 – 02.11.2026" ergibt Version und Datum; ein Trennstrich (– oder -) ist Pflicht, die
## Version muss gültig sein. Sonst leer.
static func _parse_heading(heading_text: String) -> Dictionary[String, String]:
	var heading: Dictionary[String, String] = {}
	var separator := " – " if heading_text.contains(" – ") else " - "
	var parts := heading_text.split(separator, true, 1)
	if parts.size() != 2:
		return heading
	var version_text := parts[0].strip_edges()
	if not GameVersion.parse(version_text).is_ok:
		return heading
	heading["version"] = version_text
	heading["date_text"] = parts[1].strip_edges()
	return heading


static func _is_newer(first_entry: ChangelogEntry, second_entry: ChangelogEntry) -> bool:
	var first_version := GameVersion.parse(first_entry.version) as GameVersion
	var second_version := GameVersion.parse(second_entry.version) as GameVersion
	return GameVersion.compare(first_version, second_version) > 0
