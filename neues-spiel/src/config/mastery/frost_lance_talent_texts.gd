class_name FrostLanceTalentTexts
extends Resource
## Die Stärke der Frostlanzen-Talente als Text (Talente-Screen, PRD Talentbäume der Zauber 7.1), ein
## Teil der `UpgradeStrengthTexts` (eigene Resource, damit jener Katalog nicht über seine Grenze
## wächst). Die Zahlen kommen aus dem Effekt (`AbilityUpgradeEffect.describe_strength`); die
## Vorlagen haben benannte Platzhalter, `validate()` prüft sie.

@export_group("Ränge 1 bis 3")
## Klirrkälte. Platzhalter: {percent}.
@export var chill_format: String = "+{percent} % Kälte der Lanze"
## Reifbahn. Platzhalter: {distance}, {percent}.
@export
var frost_path_format: String = "Gegner bis {distance} px neben der Bahn: {percent} % der Kälte"
## Glaseis. Platzhalter: {percent}.
@export
var glass_ice_format: String = "Eingefrorene zersplittern am nächsten fremden Treffer: {percent} %"
## Eisnagel. Platzhalter: {seconds}, {elite_seconds}, {lockout}.
@export
var ice_nail_format: String = "1. Ziel {seconds} s fest (Elite {elite_seconds} s), alle {lockout} s"
## Schockfrost. Platzhalter: {radius}, {percent}.
@export
var flash_freeze_format: String = "Einfrieren friert im Umkreis {radius} ab {percent} % Kälte mit"
## Splitterkette. Platzhalter: {count}.
@export
var shatter_chain_format: String = "Scherben zersplittern bis zu {count} weitere Eingefrorene"
## Splitterkette mit genau einem. Platzhalter: {count}.
@export
var shatter_chain_one_format: String = "Scherben zersplittern bis zu {count} weiteren Eingefrorenen"
## Nachsetzen. Platzhalter: {seconds}, {percent}.
@export
var follow_up_format: String = "Erstes Ziel stirbt binnen {seconds} s: Abklingzeit −{percent} %"
## Die Texte der Ränge 4 bis 8 und der Meisterkarten (eigene Resource wegen der Grenze von 20
## öffentlichen Funktionen je Klasse).
@export var forms: FrostLanceFormTexts = FrostLanceFormTexts.new()


func describe_chill(percent: float) -> String:
	return chill_format.format({"percent": _number(percent)})


func describe_frost_path(distance_px: float, percent: float) -> String:
	return frost_path_format.format({"distance": _number(distance_px), "percent": _number(percent)})


func describe_glass_ice(percent: float) -> String:
	return glass_ice_format.format({"percent": _number(percent)})


func describe_ice_nail(hold_ms: float, elite_hold_ms: float, lockout_ms: float) -> String:
	return (
		ice_nail_format
		. format(
			{
				"seconds": _number(hold_ms / 1000.0),
				"elite_seconds": _number(elite_hold_ms / 1000.0),
				"lockout": _number(lockout_ms / 1000.0),
			}
		)
	)


func describe_flash_freeze(radius_px: float, percent: float) -> String:
	return flash_freeze_format.format({"radius": _number(radius_px), "percent": _number(percent)})


func describe_shatter_chain(count: int) -> String:
	var template := CountText.pick(count, shatter_chain_one_format, shatter_chain_format)
	return template.format({"count": count})


func describe_follow_up(window_ms: float, percent: float) -> String:
	return follow_up_format.format(
		{"seconds": _number(window_ms / 1000.0), "percent": _number(percent)}
	)


## Prüft sich selbst (Regel 8): jeder Platzhalter da, kein Text leer. Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var required_placeholders: Dictionary[String, PackedStringArray] = {
		"chill_format": PackedStringArray(["percent"]),
		"frost_path_format": PackedStringArray(["distance", "percent"]),
		"glass_ice_format": PackedStringArray(["percent"]),
		"ice_nail_format": PackedStringArray(["seconds", "elite_seconds", "lockout"]),
		"flash_freeze_format": PackedStringArray(["radius", "percent"]),
		"shatter_chain_format": PackedStringArray(["count"]),
		"shatter_chain_one_format": PackedStringArray(["count"]),
		"follow_up_format": PackedStringArray(["seconds", "percent"]),
	}
	for property_name in required_placeholders:
		problems.append_array(
			ConfigChecks.find_template_problems(
				property_name, str(get(property_name)), required_placeholders[property_name]
			)
		)
	for form_problem in forms.validate():
		problems.append("forms: %s" % form_problem)
	return problems


static func _number(value: float) -> String:
	return UpgradeStrengthTexts.format_number(value)
