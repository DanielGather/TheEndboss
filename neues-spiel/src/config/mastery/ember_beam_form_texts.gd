class_name EmberBeamFormTexts
extends Resource
## Die Stärke der Glutstrahl-Talente ab Rang 4 als Text (Formen, Vertiefungen, Ränge 6 und 8,
## Meisterkarten; PRD Talentbäume der Zauber 7.2), ein Teil der `EmberBeamTalentTexts`. Die Zahlen
## kommen aus dem Effekt; die Vorlagen haben benannte Platzhalter, `validate()` prüft sie.

@export_group("Formen und Vertiefungen")
## Prisma. Platzhalter: {count}, {percent}, {max}.
@export var prism_format: String = "{count} Nebenstrahlen je {percent} %, eigene Hitze (bis {max})"
## Prisma mit genau einem Nebenstrahl. Platzhalter: {count}, {percent}, {max}.
@export var prism_one_format := "{count} Nebenstrahl je {percent} %, eigene Hitze (bis {max})"
## Brechung. Platzhalter: {count}, {max}.
@export var refraction_format: String = "{count} Nebenstrahlen (mit Streulicht bis {max})"
## Brechung mit genau einem Nebenstrahl. Platzhalter: {count}, {max}.
@export var refraction_one_format: String = "{count} Nebenstrahl (mit Streulicht bis {max})"
## Schweißbrenner. Platzhalter: {range}, {cone}, {factor}, {count}.
@export var torch_format: String = "Kegel {cone}°, {range} % Weite, Hitze ×{factor}, {count} Ziele"
## Schweißbrenner mit genau einem Ziel. Platzhalter: {range}, {cone}, {factor}, {count}.
@export
var torch_one_format: String = "Kegel {cone}°, {range} % Weite, Hitze ×{factor}, {count} Ziel"
## Vorgewärmt. Platzhalter: {percent}.
@export var preheat_format: String = "Ziel aus dem Kegel behält {percent} % der Hitze"
## Leuchtfeuer. Platzhalter: {seconds}, {count}.
@export var beacon_format: String = "Kreist: Runde in {seconds} s, {count} Takte je Gegner"
## Leuchtfeuer mit genau einem Takt. Platzhalter: {seconds}, {count}.
@export var beacon_one_format: String = "Kreist: Runde in {seconds} s, {count} Takt je Gegner"
## Gegenlicht. Platzhalter: {count}.
@export var counter_light_format: String = "{count} Strahlen kreisen"
## Gegenlicht mit genau einem Strahl. Platzhalter: {count}.
@export var counter_light_one_format: String = "{count} Strahl kreist"

@export_group("Ränge 6 und 8")
## Hitzeschild. Platzhalter: {percent}.
@export var shield_format: String = "Volle Hitze: {percent} % weniger Schaden"
## Kühler Kopf. Platzhalter: {percent}.
@export var cool_head_format: String = "Beim Strahlen nur {percent} % langsamer"
## Funkenhitze. Platzhalter: {count}.
@export var spark_heat_format: String = "Krit am Ziel: +1 Stufe Hitze, bis {count} je s"
## Funkenschritt (ohne Platzhalter).
@export var spark_step_text: String = "Nach einem Blink volle Hitze"
## Wärmequelle. Platzhalter: {percent}, {full}.
@export var heat_source_format: String = "{percent} % Leben je Sekunde am Ziel, voll heiß {full} %"

@export_group("Meisterkarten")
## Spektrum, Stufe 1 (ohne Platzhalter).
@export var spectrum_text: String = "Nebenstrahlen in den übrigen Elementen"
## Spektrum, Stufe 2. Platzhalter: {percent}.
@export var spectrum_damage_format: String = "Nebenstrahlen in übrigen Elementen, je {percent} %"
## Plasmaflamme, Stufe 1. Platzhalter: {percent}.
@export var plasma_format: String = "Brenner bis +{percent} % Hitze"
## Plasmaflamme, Stufe 2. Platzhalter: {percent}.
@export var plasma_without_slow_format: String = "Brenner bis +{percent} % Hitze, nicht langsamer"
## Feuermühle, Stufe 1. Platzhalter: {distance}.
@export var mill_format: String = "Stößt {distance} px in Drehrichtung"
## Feuermühle, Stufe 2. Platzhalter: {distance}, {seconds}.
@export var mill_round_format: String = "Stößt {distance} px, Runde in {seconds} s"


func describe_prism(count: int, percent: float, max_beams: int) -> String:
	var template := CountText.pick(count, prism_one_format, prism_format)
	return template.format({"count": count, "percent": _number(percent), "max": max_beams})


func describe_refraction(count: int, max_beams: int) -> String:
	var template := CountText.pick(count, refraction_one_format, refraction_format)
	return template.format({"count": count, "max": max_beams})


func describe_torch(range_percent: float, cone_deg: float, factor: float, count: int) -> String:
	var template := CountText.pick(count, torch_one_format, torch_format)
	return (
		template
		. format(
			{
				"range": _number(range_percent),
				"cone": _number(cone_deg),
				"factor": _number(factor),
				"count": count,
			}
		)
	)


func describe_preheat(percent: float) -> String:
	return preheat_format.format({"percent": _number(percent)})


func describe_beacon(round_ms: float, count: int) -> String:
	var template := CountText.pick(count, beacon_one_format, beacon_format)
	return template.format({"seconds": _number(round_ms / 1000.0), "count": count})


func describe_counter_light(count: int) -> String:
	var template := CountText.pick(count, counter_light_one_format, counter_light_format)
	return template.format({"count": count})


func describe_shield(percent: float) -> String:
	return shield_format.format({"percent": _number(percent)})


func describe_cool_head(percent: float) -> String:
	return cool_head_format.format({"percent": _number(percent)})


func describe_spark_heat(count: int) -> String:
	return spark_heat_format.format({"count": count})


func describe_heat_source(percent: float, full_percent: float) -> String:
	return heat_source_format.format({"percent": _number(percent), "full": _number(full_percent)})


func describe_spectrum(percent: float) -> String:
	if percent <= 0.0:
		return spectrum_text
	return spectrum_damage_format.format({"percent": _number(percent)})


func describe_plasma(percent: float, without_slow: bool) -> String:
	var template := plasma_without_slow_format if without_slow else plasma_format
	return template.format({"percent": _number(percent)})


func describe_mill(push_px: float, round_ms: float) -> String:
	if round_ms <= 0.0:
		return mill_format.format({"distance": _number(push_px)})
	return mill_round_format.format(
		{"distance": _number(push_px), "seconds": _number(round_ms / 1000.0)}
	)


## Prüft sich selbst (Regel 8): jeder Platzhalter da, kein Text leer. Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var required_placeholders: Dictionary[String, PackedStringArray] = {
		"prism_format": PackedStringArray(["count", "percent", "max"]),
		"prism_one_format": PackedStringArray(["count", "percent", "max"]),
		"refraction_format": PackedStringArray(["count", "max"]),
		"refraction_one_format": PackedStringArray(["count", "max"]),
		"torch_format": PackedStringArray(["range", "cone", "factor", "count"]),
		"torch_one_format": PackedStringArray(["range", "cone", "factor", "count"]),
		"preheat_format": PackedStringArray(["percent"]),
		"beacon_format": PackedStringArray(["seconds", "count"]),
		"beacon_one_format": PackedStringArray(["seconds", "count"]),
		"counter_light_format": PackedStringArray(["count"]),
		"counter_light_one_format": PackedStringArray(["count"]),
		"shield_format": PackedStringArray(["percent"]),
		"cool_head_format": PackedStringArray(["percent"]),
		"spark_heat_format": PackedStringArray(["count"]),
		"spark_step_text": PackedStringArray(),
		"heat_source_format": PackedStringArray(["percent", "full"]),
		"spectrum_text": PackedStringArray(),
		"spectrum_damage_format": PackedStringArray(["percent"]),
		"plasma_format": PackedStringArray(["percent"]),
		"plasma_without_slow_format": PackedStringArray(["percent"]),
		"mill_format": PackedStringArray(["distance"]),
		"mill_round_format": PackedStringArray(["distance", "seconds"]),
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
