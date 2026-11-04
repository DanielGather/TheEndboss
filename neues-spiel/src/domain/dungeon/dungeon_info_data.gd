class_name DungeonInfoData
extends RefCounted
## Der Inhalt der Dungeon-Info-Box für einen Dungeon und eine Stufe (`DungeonInfoBuilder`): ein
## Titel und die Abschnitte von oben nach unten. Die Box zeigt ihn nur an. Nach dem Bauen nie
## verändert.

## Die Seiten, die der kleine Tooltip am "i" zeigt: was für diesen Lauf gilt. Das Nachschlagewerk
## (Fähigkeiten, Upgrades, Werte) gibt es nur im großen Fenster.
const TOOLTIP_CATEGORIES: Array[InfoSection.Category] = [
	InfoSection.Category.OVERVIEW,
	InfoSection.Category.ENEMIES,
	InfoSection.Category.ELITES,
	InfoSection.Category.AFFIXES,
	InfoSection.Category.DROPS,
]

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


## Die Seiten mit mindestens einem Abschnitt, in der Reihenfolge von `InfoSection.Category`.
func get_categories() -> Array[InfoSection.Category]:
	var found: Array[InfoSection.Category] = []
	for category: InfoSection.Category in InfoSection.Category.values():
		for section in sections:
			if section.category == category:
				found.append(category)
				break
	return found


## Die Abschnitte dieser Seiten (leer = alle) in der Reihenfolge des Bauens.
func get_sections(categories: Array[InfoSection.Category] = []) -> Array[InfoSection]:
	if categories.is_empty():
		return sections
	var found: Array[InfoSection] = []
	for section in sections:
		if categories.has(section.category):
			found.append(section)
	return found
