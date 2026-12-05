class_name EmberSpiritsFormTexts
extends Resource
## Die Stärke der Glutgeister-Talente ab Rang 4 als Text (Formen, Vertiefungen, Ränge 6 und 8,
## Meisterkarten; PRD Talentbäume der Zauber 7.3), ein Teil der `EmberSpiritsTalentTexts`. Die
## Zahlen kommen aus dem Effekt; die Vorlagen haben benannte Platzhalter, `validate()` prüft sie.

@export_group("Formen und Vertiefungen")
## Geisterschwarm. Platzhalter: {percent}, {seconds}, {max}.
@export var swarm_format: String = "Geister {percent} %, Kill: Geist für {seconds} s, bis {max}"
## Koloss. Platzhalter: {radius}.
@export var colossus_format: String = "Ein Geist mit dem Schaden aller, Stoß im Umkreis {radius}"
## Irrlichter. Platzhalter: {speed}, {percent}.
@export var wisps_format: String = "Glutkugeln (Tempo {speed}) statt Stöße, Umkreis +{percent} %"
## Übermacht. Platzhalter: {percent}, {max}.
@export var overpower_format: String = "+{percent} % je Geist davor am Ziel, bis +{max} %"
## Stampfen. Platzhalter: {radius}, {distance}.
@export var stomp_format: String = "Koloss: Umkreis {radius}, stößt {distance} px weg"
## Zwielicht. Platzhalter: {percent}.
@export var twilight_format: String = "Kill einer Kugel: weiter zum nächsten, {percent} %"

@export_group("Ränge 6 und 8")
## Sammelgeister. Platzhalter: {radius}.
@export var collect_format: String = "Sammeln Kugeln im Umkreis {radius} um ihren Stoß"
## Feuertaufe. Platzhalter: {percent}.
@export var baptism_format: String = "Erster Stoß eines neuen Geists: {percent} %"
## Glutfährte. Platzhalter: {width}, {percent}, {count}.
@export var trail_format: String = "Linie {width} px: {percent} % eines Stoßes, bis {count} Gegner"
## Geistersprung (ohne Platzhalter).
@export var leap_text: String = "Nach einem Blink stoßen die Geister sofort zu"
## Letztes Geleit. Platzhalter: {life}, {percent}, {max}.
@export var escort_format: String = "Unter {life} % Leben: {percent} % Heilung je Stoß, bis {max} %"

@export_group("Meisterkarten")
## Funkenmeer, Stufe 1. Platzhalter: {count}, {percent}.
@export var sparks_format: String = "Erlischt ein Geist: {count} Funken je {percent} %"
## Funkenmeer, Stufe 2. Platzhalter: {count}, {percent}, {factor}, {max}.
@export
var sparks_swarm_format: String = "{count} Funken je {percent} %, Schwarm {factor}×, bis {max}"
## Titan, Stufe 1 (ohne Platzhalter).
@export var titan_text: String = "Der Koloss bildet sich sofort neu"
## Titan, Stufe 2. Platzhalter: {percent}.
@export var titan_damage_format: String = "Der Koloss bildet sich sofort neu, +{percent} % Schaden"
## Lichterbrut. Platzhalter: {seconds}, {percent}, {count}.
@export var brood_format: String = "Treffer: Irrlicht für {seconds} s, {percent} %, bis {count}"


func describe_swarm(percent: float, lifetime_ms: float, max_total: int) -> String:
	return swarm_format.format(
		{"percent": _number(percent), "seconds": _number(lifetime_ms / 1000.0), "max": max_total}
	)


func describe_colossus(radius_px: float) -> String:
	return colossus_format.format({"radius": _number(radius_px)})


func describe_wisps(speed_px: float, range_percent: float) -> String:
	return wisps_format.format({"speed": _number(speed_px), "percent": _number(range_percent)})


func describe_overpower(percent: float, max_percent: float) -> String:
	return overpower_format.format({"percent": _number(percent), "max": _number(max_percent)})


func describe_stomp(radius_px: float, push_px: float) -> String:
	return stomp_format.format({"radius": _number(radius_px), "distance": _number(push_px)})


func describe_twilight(percent: float) -> String:
	return twilight_format.format({"percent": _number(percent)})


func describe_collect(radius_px: float) -> String:
	return collect_format.format({"radius": _number(radius_px)})


func describe_baptism(percent: float) -> String:
	return baptism_format.format({"percent": _number(percent)})


func describe_trail(width_px: float, percent: float, max_targets: int) -> String:
	return trail_format.format(
		{"width": _number(width_px), "percent": _number(percent), "count": max_targets}
	)


func describe_escort(life_percent: float, percent: float, max_percent: float) -> String:
	return (
		escort_format
		. format(
			{
				"life": _number(life_percent),
				"percent": _number(percent),
				"max": _number(max_percent),
			}
		)
	)


func describe_sparks(count: int, percent: float, per_spirit: int, max_total: int) -> String:
	if per_spirit <= 0:
		return sparks_format.format({"count": count, "percent": _number(percent)})
	return sparks_swarm_format.format(
		{"count": count, "percent": _number(percent), "factor": per_spirit, "max": max_total}
	)


func describe_titan(percent: float) -> String:
	if percent <= 0.0:
		return titan_text
	return titan_damage_format.format({"percent": _number(percent)})


func describe_brood(lifetime_ms: float, percent: float, max_count: int) -> String:
	return brood_format.format(
		{"seconds": _number(lifetime_ms / 1000.0), "percent": _number(percent), "count": max_count}
	)


## Prüft sich selbst (Regel 8): jeder Platzhalter da, kein Text leer. Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var required_placeholders: Dictionary[String, PackedStringArray] = {
		"swarm_format": PackedStringArray(["percent", "seconds", "max"]),
		"colossus_format": PackedStringArray(["radius"]),
		"wisps_format": PackedStringArray(["speed", "percent"]),
		"overpower_format": PackedStringArray(["percent", "max"]),
		"stomp_format": PackedStringArray(["radius", "distance"]),
		"twilight_format": PackedStringArray(["percent"]),
		"collect_format": PackedStringArray(["radius"]),
		"baptism_format": PackedStringArray(["percent"]),
		"trail_format": PackedStringArray(["width", "percent", "count"]),
		"leap_text": PackedStringArray(),
		"escort_format": PackedStringArray(["life", "percent", "max"]),
		"sparks_format": PackedStringArray(["count", "percent"]),
		"sparks_swarm_format": PackedStringArray(["count", "percent", "factor", "max"]),
		"titan_text": PackedStringArray(),
		"titan_damage_format": PackedStringArray(["percent"]),
		"brood_format": PackedStringArray(["seconds", "percent", "count"]),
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
