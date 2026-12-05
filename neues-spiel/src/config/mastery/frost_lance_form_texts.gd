class_name FrostLanceFormTexts
extends Resource
## Die Stärke der Frostlanzen-Talente der Ränge 4 bis 8 und ihrer Meisterkarten als Text
## (Talente-Screen, Karten, PRD Talentbäume der Zauber 7.1), ein Teil der `FrostLanceTalentTexts`
## (eigene Resource wegen der Grenze von 20 öffentlichen Funktionen je Klasse). Die Zahlen kommen
## aus dem Effekt; die Vorlagen haben benannte Platzhalter, `validate()` prüft sie.

@export_group("Ränge 4 bis 8")
## Eisspeer-Fächer. Platzhalter: {count}, {percent}, {seconds}.
@export var fan_format: String = "{count} Lanzen im Abstand von {seconds} s, je {percent} %"
## Eisspeer-Fächer mit genau einer Lanze. Platzhalter: {count}, {percent}, {seconds}.
@export var fan_one_format: String = "{count} Lanze im Abstand von {seconds} s, je {percent} %"
## Gletscher. Platzhalter: {seconds}, {length}, {percent}, {count}.
@export
var glacier_format: String = "Eiswand {length} px, {seconds} s, Takt {percent} %, bis {count}"
## Frostkern. Platzhalter: {radius}.
@export var frost_core_format: String = "Kälte ohne Schaden im Umkreis {radius}"
## Sternfächer. Platzhalter: {count}, {max}.
@export var star_fan_format: String = "{count} Lanzen je Fächer, bis {max} je Wurf"
## Sternfächer mit genau einer Lanze. Platzhalter: {count}, {max}.
@export var star_fan_one_format: String = "{count} Lanze je Fächer, bis {max} je Wurf"
## Bruchkante. Ohne Platzhalter.
@export var breaking_edge_format: String = "Schmelzende Wand zersplittert Festgehaltene"
## Kernsplitter. Platzhalter: {count}.
@export var core_splinter_format: String = "Eingefrorene im Frostkern zersplittern, bis {count}"
## Ewiges Eis. Platzhalter: {seconds}.
@export var eternal_ice_format: String = "Schutz nach dem Auftauen {seconds} s"
## Dampfstoß. Platzhalter: {percent}.
@export var steam_blast_format: String = "Löscht Brand: Restschaden sofort +{percent} %"
## Frostsaat. Platzhalter: {seconds}, {count}.
@export var frost_seed_format: String = "Eiskristall {seconds} s friert ein, bis {count}"
## Eisgeburt. Platzhalter: {percent}, {count}.
@export var ice_birth_format: String = "Eingefrorene Tote: Lanze {percent} %, {count} je s"
## Notfrost. Platzhalter: {percent}.
@export var last_frost_format: String = "Unter {percent} % Leben friert das erste Ziel ein"

@export_group("Meisterkarten")
## Polarwind Stufe 1. Ohne Platzhalter.
@export var polar_wind_format: String = "Übrige Lanzen lenken nach dem Zersplittern um"
## Polarwind Stufe 2. Platzhalter: {percent}.
@export var polar_wind_damage_format: String = "Übrige Lanzen lenken um, je {percent} %"
## Eiskerker Stufe 1. Platzhalter: {radius}.
@export var ice_prison_format: String = "Eisring im Umkreis {radius} statt Wand"
## Eiskerker Stufe 2. Platzhalter: {radius}, {percent}.
@export var ice_prison_tick_format: String = "Eisring im Umkreis {radius}, Takt {percent} %"
## Frostkaskade. Platzhalter: {radius}, {count}.
@export var frost_cascade_format: String = "Eingefrorene platzen im Umkreis {radius}, bis {count}"


func describe_fan(count: int, percent: float, delay_ms: float) -> String:
	var template := CountText.pick(count, fan_one_format, fan_format)
	return template.format(
		{"count": count, "percent": _number(percent), "seconds": _number(delay_ms / 1000.0)}
	)


func describe_glacier(duration_ms: float, length_px: float, percent: float, count: int) -> String:
	return (
		glacier_format
		. format(
			{
				"seconds": _number(duration_ms / 1000.0),
				"length": _number(length_px),
				"percent": _number(percent),
				"count": count,
			}
		)
	)


func describe_frost_core(radius_px: float) -> String:
	return frost_core_format.format({"radius": _number(radius_px)})


func describe_star_fan(count: int, max_lances: int) -> String:
	var template := CountText.pick(count, star_fan_one_format, star_fan_format)
	return template.format({"count": count, "max": max_lances})


func describe_breaking_edge() -> String:
	return breaking_edge_format


func describe_core_splinter(count: int) -> String:
	return core_splinter_format.format({"count": count})


func describe_eternal_ice(immunity_ms: float) -> String:
	return eternal_ice_format.format({"seconds": _number(immunity_ms / 1000.0)})


func describe_steam_blast(percent: float) -> String:
	return steam_blast_format.format({"percent": _number(percent)})


func describe_frost_seed(duration_ms: float, count: int) -> String:
	return frost_seed_format.format({"seconds": _number(duration_ms / 1000.0), "count": count})


func describe_ice_birth(percent: float, count: int) -> String:
	return ice_birth_format.format({"percent": _number(percent), "count": count})


func describe_last_frost(percent: float) -> String:
	return last_frost_format.format({"percent": _number(percent)})


## Polarwind: ohne eigenen Schaden (Stufe 1) nur das Umlenken.
func describe_polar_wind(percent: float) -> String:
	if percent <= 0.0:
		return polar_wind_format
	return polar_wind_damage_format.format({"percent": _number(percent)})


## Eiskerker: ohne eigenen Takt (Stufe 1) nur der Ring.
func describe_ice_prison(radius_px: float, percent: float) -> String:
	if percent <= 0.0:
		return ice_prison_format.format({"radius": _number(radius_px)})
	return ice_prison_tick_format.format(
		{"radius": _number(radius_px), "percent": _number(percent)}
	)


func describe_frost_cascade(radius_px: float, count: int) -> String:
	return frost_cascade_format.format({"radius": _number(radius_px), "count": count})


## Prüft sich selbst (Regel 8): jeder Platzhalter da, kein Text leer. Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var required_placeholders: Dictionary[String, PackedStringArray] = {
		"fan_format": PackedStringArray(["count", "percent", "seconds"]),
		"fan_one_format": PackedStringArray(["count", "percent", "seconds"]),
		"glacier_format": PackedStringArray(["seconds", "length", "percent", "count"]),
		"frost_core_format": PackedStringArray(["radius"]),
		"star_fan_format": PackedStringArray(["count", "max"]),
		"star_fan_one_format": PackedStringArray(["count", "max"]),
		"breaking_edge_format": PackedStringArray([]),
		"core_splinter_format": PackedStringArray(["count"]),
		"eternal_ice_format": PackedStringArray(["seconds"]),
		"steam_blast_format": PackedStringArray(["percent"]),
		"frost_seed_format": PackedStringArray(["seconds", "count"]),
		"ice_birth_format": PackedStringArray(["percent", "count"]),
		"last_frost_format": PackedStringArray(["percent"]),
		"polar_wind_format": PackedStringArray([]),
		"polar_wind_damage_format": PackedStringArray(["percent"]),
		"ice_prison_format": PackedStringArray(["radius"]),
		"ice_prison_tick_format": PackedStringArray(["radius", "percent"]),
		"frost_cascade_format": PackedStringArray(["radius", "count"]),
	}
	for property_name in required_placeholders:
		problems.append_array(
			ConfigChecks.find_template_problems(
				property_name, str(get(property_name)), required_placeholders[property_name]
			)
		)
	return problems


static func _number(value: float) -> String:
	return UpgradeStrengthTexts.format_number(value)
