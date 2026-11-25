class_name EncyclopediaSearch
extends RefCounted
## Die Suche der Enzyklopädie über die Abschnitte ihrer Seiten. Reine Funktion (Regel 5); Gesperrtes
## ist vorher verdeckt (`InfoMask`), die Suche findet es also nicht.


## Ein Abschnitt, in dem gesucht wird, und wo er steht.
class Entry:
	extends RefCounted
	var chapter_index: int
	## Der Dungeon oder Boss (-1 = das Kapitel hat keinen).
	var subject_index: int
	var section: InfoSection

	static func create(chapter: int, subject: int, info_section: InfoSection) -> Entry:
		var entry := Entry.new()
		entry.chapter_index = chapter
		entry.subject_index = subject
		entry.section = info_section
		return entry


## Ein Treffer: der Abschnitt und die Zeile, die passt (leer = die Überschrift passt).
class Hit:
	extends RefCounted
	var entry: Entry
	var line_text: String = ""


## Die Abschnitte, deren Überschrift oder Zeilen den Text enthalten (Groß- und Kleinschreibung
## egal), passende Überschriften zuerst, höchstens `max_hits`.
static func find(entries: Array[Entry], query: String, max_hits: int) -> Array[Hit]:
	var wanted := query.strip_edges().to_lower()
	var heading_hits: Array[Hit] = []
	var line_hits: Array[Hit] = []
	if wanted.is_empty():
		return heading_hits
	for entry in entries:
		var hit := Hit.new()
		hit.entry = entry
		if entry.section.heading.to_lower().contains(wanted):
			heading_hits.append(hit)
			continue
		for line in entry.section.lines:
			if line.text.to_lower().contains(wanted):
				hit.line_text = line.text
				line_hits.append(hit)
				break
	heading_hits.append_array(line_hits)
	return heading_hits.slice(0, max_hits)
