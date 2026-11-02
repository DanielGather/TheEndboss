class_name DungeonInfoData
extends RefCounted
## Der Inhalt der Dungeon-Info-Box für einen Dungeon und eine Stufe (`DungeonInfoBuilder`): ein
## Titel und die Abschnitte von oben nach unten. Die Box zeigt ihn nur an. Nach dem Bauen nie
## verändert.

## Der Titel ("Krypta · Stufe 3").
var title: String
## Die Abschnitte; ein leerer Abschnitt wird nicht angelegt.
var sections: Array[InfoSection] = []


## Der Abschnitt mit dieser Überschrift, oder `null`.
func find_section(heading: String) -> InfoSection:
	for section in sections:
		if section.heading == heading:
			return section
	return null


## Hängt den Abschnitt an, wenn er Zeilen hat.
func add_section(section: InfoSection) -> void:
	if not section.lines.is_empty():
		sections.append(section)
