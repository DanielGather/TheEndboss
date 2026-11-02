class_name InfoSection
extends RefCounted
## Ein Abschnitt der Dungeon-Info-Box: Überschrift und Zeilen. Ein einklappbarer Abschnitt
## (`is_collapsible`) startet eingeklappt (die Liste der möglichen Upgrades). Nach dem Bauen nie
## verändert.

## Die Überschrift.
var heading: String
## Die Zeilen von oben nach unten.
var lines: Array[InfoLine] = []
## Lässt sich der Abschnitt einklappen? Dann startet er eingeklappt.
var is_collapsible: bool = false


static func create(section_heading: String, collapsible: bool = false) -> InfoSection:
	var section := InfoSection.new()
	section.heading = section_heading
	section.is_collapsible = collapsible
	return section


func add(line: InfoLine) -> void:
	lines.append(line)
