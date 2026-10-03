class_name StatDefinition
extends RefCounted
## Beschreibung eines Charakterwerts für die Anzeige: Name, Erklärung, Icon und Zahlenformat.
## Die Instanzen stehen unveränderlich in `Stats` (STAT_DEFS in TheIdle).

var key: Stats.StatKey
var label: String
var description: String
var icon: String
var format: Stats.StatFormat


static func create(
	stat_key: Stats.StatKey,
	stat_label: String,
	stat_description: String,
	stat_icon: String,
	stat_format: Stats.StatFormat
) -> StatDefinition:
	var definition := StatDefinition.new()
	definition.key = stat_key
	definition.label = stat_label
	definition.description = stat_description
	definition.icon = stat_icon
	definition.format = stat_format
	return definition
