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

## Die Seiten des Regeln-Fensters: was für diesen Dungeon und den Lauf gilt. Alles Übrige (Shop,
## Schmieden, Talente …) steht in der Enzyklopädie (Wunsch von Daniel vom 24.11.2026).
const RULES_CATEGORIES: Array[InfoSection.Category] = [
	InfoSection.Category.OVERVIEW,
	InfoSection.Category.ABILITIES,
	InfoSection.Category.UPGRADES,
	# Wie Karten, Zauberrang und Entwicklungen im Lauf funktionieren (PRD Karten, Builds 16).
	InfoSection.Category.SPELL_BUILDS,
	# Die Wegmarken dieses Laufs.
	InfoSection.Category.WAYPOINTS,
	InfoSection.Category.TRANSFORMATIONS,
	# Stab und Runen legen fest, wie die Fertigkeit im Lauf wirkt.
	InfoSection.Category.RUNES,
	# Der gebundene Zauber eines Boss-Stabs und seine Auslöser wirken in diesem Lauf.
	InfoSection.Category.TRIGGERS,
	# Runenwörter im Stab wirken in diesem Lauf (unbekannte nur als „???“).
	InfoSection.Category.RUNE_WORDS,
	InfoSection.Category.TERMS,
	InfoSection.Category.ENEMIES,
	InfoSection.Category.ELITES,
	InfoSection.Category.AFFIXES,
	InfoSection.Category.DROPS,
	# Was die gefundene Ausrüstung trägt: Grundwert, Affixe, Tiers, Qualität, Sockel.
	InfoSection.Category.ITEM_AFFIXES,
	# Unikate: was ein getragenes Unikat in diesem Lauf tut und was es kostet (Selbstbrand).
	InfoSection.Category.UNIQUES,
	# Was die Werkbank der Schmiede mit gefundener Ausrüstung macht (Umschmieden, Verderben).
	InfoSection.Category.SMITHING,
	InfoSection.Category.LADDER,
	# Elemente und Zustände bestimmen, wie die Treffer dieses Laufs wirken.
	InfoSection.Category.ELEMENTS,
	# Verderbte Runen im Stab wirken in diesem Lauf (Zusatzboni, Stufen über 3, Gold-Kugeln).
	InfoSection.Category.CORRUPTION,
	# Das Damage-Meter zählt diesen Lauf (Taste T, „Schaden anzeigen“ im Pausenmenü).
	InfoSection.Category.DAMAGE_METER,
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


## Derselbe Inhalt, nur mit den Seiten des Regeln-Fensters (`RULES_CATEGORIES`).
func for_rules_window() -> DungeonInfoData:
	var rules := DungeonInfoData.new()
	rules.title = title
	rules.sections = get_sections(RULES_CATEGORIES)
	return rules


## Die Abschnitte dieser Seiten (leer = alle) in der Reihenfolge des Bauens.
func get_sections(categories: Array[InfoSection.Category] = []) -> Array[InfoSection]:
	if categories.is_empty():
		return sections
	var found: Array[InfoSection] = []
	for section in sections:
		if categories.has(section.category):
			found.append(section)
	return found
