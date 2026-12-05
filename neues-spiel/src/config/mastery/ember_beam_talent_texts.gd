class_name EmberBeamTalentTexts
extends Resource
## Die Stärke der Glutstrahl-Talente als Text (Talente-Screen, PRD Talentbäume der Zauber 7.2), ein
## Teil der `UpgradeStrengthTexts` (eigene Resource, damit jener Katalog nicht über seine Grenze
## wächst). Die Zahlen kommen aus dem Effekt (`AbilityUpgradeEffect.describe_strength`); die
## Vorlagen haben benannte Platzhalter, `validate()` prüft sie.

@export_group("Ränge 1 bis 3")
## Fernglut. Platzhalter: {percent}.
@export var range_format: String = "+{percent} % Reichweite"
## Überhitzen. Platzhalter: {percent}, {seconds}.
@export
var overheat_format: String = "Volle Hitze steigt weiter: +{percent} %, eine Stufe je {seconds} s"
## Übersprung. Platzhalter: {percent}.
@export var heat_carry_format: String = "Neues Ziel behält {percent} % der Hitze"
## Verankert. Platzhalter: {seconds}, {percent}.
@export var anchored_format: String = "Nach {seconds} s Stand: Takt {percent} % schneller"
## Glutausbruch. Platzhalter: {radius}, {count}.
@export var outburst_format: String = "Volle Hitze bricht aus: Umkreis {radius}, {count} Takte"
## Glutausbruch mit genau einem Takt. Platzhalter: {radius}, {count}.
@export var outburst_one_format: String = "Volle Hitze bricht aus: Umkreis {radius}, {count} Takt"
## Streifglut. Platzhalter: {width}, {percent}, {count}.
@export var grazing_format: String = "Linie {width} px: {percent} % je Takt, bis {count} Gegner"
## Festbrennen. Platzhalter: {percent}.
@export var burn_in_format: String = "Im Stand: Ziel {percent} % langsamer"

@export_group("Ab Rang 4")
## Die Texte der Formen, der Ränge 6 und 8 und der Meisterkarten.
@export var forms: EmberBeamFormTexts = EmberBeamFormTexts.new()


func describe_range(percent: float) -> String:
	return range_format.format({"percent": _number(percent)})


func describe_overheat(percent: float, step_ms: float) -> String:
	return overheat_format.format(
		{"percent": _number(percent), "seconds": _number(step_ms / 1000.0)}
	)


func describe_heat_carry(percent: float) -> String:
	return heat_carry_format.format({"percent": _number(percent)})


func describe_anchored(standing_ms: float, percent: float) -> String:
	return anchored_format.format(
		{"seconds": _number(standing_ms / 1000.0), "percent": _number(percent)}
	)


func describe_outburst(radius_px: float, tick_count: int) -> String:
	var template := CountText.pick(tick_count, outburst_one_format, outburst_format)
	return template.format({"radius": _number(radius_px), "count": tick_count})


func describe_grazing(width_px: float, percent: float, max_targets: int) -> String:
	return grazing_format.format(
		{"width": _number(width_px), "percent": _number(percent), "count": max_targets}
	)


func describe_burn_in(percent: float) -> String:
	return burn_in_format.format({"percent": _number(percent)})


## Prüft sich selbst (Regel 8): jeder Platzhalter da, kein Text leer. Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var required_placeholders: Dictionary[String, PackedStringArray] = {
		"range_format": PackedStringArray(["percent"]),
		"overheat_format": PackedStringArray(["percent", "seconds"]),
		"heat_carry_format": PackedStringArray(["percent"]),
		"anchored_format": PackedStringArray(["seconds", "percent"]),
		"outburst_format": PackedStringArray(["radius", "count"]),
		"outburst_one_format": PackedStringArray(["radius", "count"]),
		"grazing_format": PackedStringArray(["width", "percent", "count"]),
		"burn_in_format": PackedStringArray(["percent"]),
	}
	for property_name in required_placeholders:
		problems.append_array(
			ConfigChecks.find_template_problems(
				property_name, str(get(property_name)), required_placeholders[property_name]
			)
		)
	if forms == null:
		problems.append("forms fehlt.")
		return problems
	for form_problem in forms.validate():
		problems.append("forms: %s" % form_problem)
	return problems


static func _number(value: float) -> String:
	return UpgradeStrengthTexts.format_number(value)
