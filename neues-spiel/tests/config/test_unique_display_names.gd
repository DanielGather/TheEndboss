extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen 12.1, Etappe A0): Jeder Name, den der Spieler liest, ist
# eindeutig: Karten, Talente, Runen, Runenwörter, Zusatzboni, Berufungen, Passivbaum,
# Stab-Eigenschaften, Rahmen, Kunstwerke und Relikte. Erlaubt sind nur
# - dieselbe Karte in mehreren Seltenheiten (gleiche `stat_family`),
# - der Name eines Zaubers an seiner Fähigkeit, seiner Fertigkeits-Rune und seinem Talentbaum,
# - der Name einer Form im anderen Element an ihrer Karte und ihrer Fähigkeit (PRD 11),
# - dieselbe Resource an zwei Stellen (z. B. ein Runenwort im Runen- und im Wortkatalog),
# - die Altfälle in `KNOWN_DUPLICATES`, die es vor dem PRD schon gab (Bericht Etappe A0).
# Werte-Beschriftungen (kleine Knoten des Passivbaums, Würfe der Relikte) sind keine Namen.

const NAME_FIELDS: Array[String] = ["display_name", "label", "notable_name"]

## Klassen, deren Namen Wertbeschriftungen sind („Radius“, „Schaden“), keine Eigennamen.
const VALUE_LABEL_CLASSES: Array[String] = ["PassiveNodeBonus", "RelicRollDef"]

## Doppelte Namen aus der Zeit vor dem PRD (geprüft am 08.12.2026). Neue Namen kommen nie hierher.
const KNOWN_DUPLICATES: Array[String] = [
	"Schnellzauber",
	"Scharfes Auge",
	"Glutherz",
	"Nachhall",
	"Raureif",
	"Ruhige Hand",
	"Glutkern",
	"Erneuerung",
	"Blutdurst",
	"Blutrausch",
	"Wucht",
	"Krit",
	"Leben",
	"Tempo",
	"Brennpunkt",
	"Meisterkarte",
]

const FILES: Array[String] = [
	"res://src/config/dungeon/dungeon_abilities.tres",
	"res://src/config/dungeon/waypoint_config.tres",
	"res://src/config/runes/rune_catalog.tres",
	"res://src/config/runes/words/rune_word_catalog.tres",
	"res://src/config/runes/corruption/rune_corruption_config.tres",
	"res://src/config/meta/vocations/vocation_catalog.tres",
	"res://src/config/meta/passive_tree.tres",
	"res://src/config/frames/frame_types.tres",
]

const DIRECTORIES: Array[String] = [
	"res://src/config/mastery/",
	"res://src/config/runes/traits/",
	"res://src/config/relics/defs/",
	"res://src/config/crafting/artwork_effects/",
	"res://src/config/crafting/forge_artwork_effects/",
]

## Name -> Herkunft (Schlüssel der Bedeutung) -> Beschreibung der Fundstelle.
var _owners_by_name: Dictionary[String, Dictionary] = {}
var _seen: Dictionary[Object, bool] = {}


func before_all() -> void:
	var paths: Array[String] = FILES.duplicate()
	for directory in DIRECTORIES:
		for file_name in DirAccess.get_files_at(directory):
			if file_name.ends_with(".tres"):
				paths.append(directory + file_name)
	for path in paths:
		_collect(load(path), path.get_file())


func test_names_are_collected() -> void:
	assert_true(
		_owners_by_name.size() > 300, "zu wenige Namen gefunden: %d" % _owners_by_name.size()
	)
	assert_true(_owners_by_name.has("Glühende Macht"))
	assert_true(_owners_by_name.has("Sonnenfeuer"))
	assert_true(_owners_by_name.has("Geladene Macht"), "Namen je Element zählen mit")
	assert_true(_owners_by_name.has("Weites Feld"))
	for lightning_name: String in ["Statikfeld", "Donnerwelle", "Gewitterwolke", "Weltengewitter"]:
		assert_true(_owners_by_name.has(lightning_name), "Formen je Element zählen mit")


func test_every_player_visible_name_is_unique() -> void:
	var problems: Array[String] = []
	for player_name in _owners_by_name:
		var owners: Dictionary = _owners_by_name[player_name]
		if owners.size() > 1 and not KNOWN_DUPLICATES.has(player_name):
			problems.append("%s: %s" % [player_name, ", ".join(PackedStringArray(owners.values()))])
	assert_eq(problems, [] as Array[String])


func test_known_duplicates_are_still_duplicates() -> void:
	# Ist ein Altfall behoben, fliegt er aus der Liste (sonst schützt sie einen neuen Namen).
	for player_name in KNOWN_DUPLICATES:
		var owners: Dictionary = _owners_by_name.get(player_name, {})
		assert_gt(owners.size(), 1, "%s ist nicht mehr doppelt" % player_name)


func _collect(resource: Object, file_name: String) -> void:
	if resource == null or _seen.has(resource):
		return
	_seen[resource] = true
	for property: Dictionary in resource.get_property_list():
		if not (int(property.usage) & PROPERTY_USAGE_STORAGE):
			continue
		var property_name: String = property.name
		var value: Variant = resource.get(property_name)
		if value is String and NAME_FIELDS.has(property_name):
			_note(value as String, resource, file_name)
			if property_name == "label":
				_note_element_names(resource, file_name)
		elif value is Resource and property_name != "script":
			_collect(value as Resource, file_name)
		elif value is Array:
			for element: Variant in value:
				if element is Resource:
					_collect(element as Resource, file_name)


## Eine Karte mit Namensvorlage heißt je Element anders (PRD 4.4); jeder dieser Namen zählt mit.
func _note_element_names(resource: Object, file_name: String) -> void:
	var option := resource as AbilityUpgradeOption
	if option == null or option.label_template.is_empty():
		return
	var abilities := load(FILES[0]) as DungeonAbilitiesConfig
	for element: Element.Kind in [Element.Kind.FIRE, Element.Kind.FROST, Element.Kind.LIGHTNING]:
		_note(abilities.get_card_label(option, element), option, file_name)


func _note(player_name: String, owner: Object, file_name: String) -> void:
	var class_label := _class_of(owner)
	if player_name.is_empty() or VALUE_LABEL_CLASSES.has(class_label):
		return
	if not _owners_by_name.has(player_name):
		_owners_by_name[player_name] = {}
	_owners_by_name[player_name][_meaning_of(owner, player_name)] = (
		"%s (%s)" % [class_label, file_name]
	)


## Was ein Name bedeutet: dieselbe Karte in mehreren Seltenheiten oder derselbe Zauber zählt einmal.
func _meaning_of(owner: Object, player_name: String) -> String:
	if owner is AbilityUpgradeOption:
		return "card:" + (owner as AbilityUpgradeOption).get_family_id()
	if owner is AbilityDef or owner is SkillRuneDef or owner is AbilityMasteryTreeDef:
		return "spell:" + player_name
	# Eine Form im anderen Element: Karte und Fähigkeit heißen gleich (PRD Karten 11).
	if owner is FormOptionText or owner is AbilityDisplay:
		return "form:" + player_name
	return "object:%d" % owner.get_instance_id()


func _class_of(owner: Object) -> String:
	var script := owner.get_script() as Script
	if script == null:
		return owner.get_class()
	return String(script.get_global_name())
