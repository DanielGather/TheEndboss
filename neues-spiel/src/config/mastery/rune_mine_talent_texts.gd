class_name RuneMineTalentTexts
extends Resource
## Die Stärke der Runenminen-Talente als Text (Talente-Screen, PRD Talentbäume der Zauber 7.4), ein
## Teil der `UpgradeStrengthTexts` (eigene Resource, damit jener Katalog nicht über seine Grenze
## wächst). Die Zahlen kommen aus dem Effekt (`AbilityUpgradeEffect.describe_strength`); die
## Vorlagen haben benannte Platzhalter, `validate()` prüft sie.

@export_group("Ränge 1 bis 3")
## Platzhalter: {percent}.
@export var trigger_format: String = "Kontaktkreis +{percent} %"
## Platzhalter: {percent}.
@export var shaped_charge_format: String = "Wer sie berührt, nimmt {percent} %"
## Platzhalter: {range}.
@export var throw_format: String = "Landet bis {range} px zum nächsten Gegner hin"
## Platzhalter: {radius}.
@export var lure_format: String = "Lockt Gegner im Umkreis {radius} an"
## Platzhalter: {seconds}, {factor}, {percent}.
@export var aftershock_format: String = "Nach {seconds} s bebt ×{factor} Umkreis mit {percent} %"
## Platzhalter: {seconds}.
@export var resupply_format: String = "Berührt: nächste Mine sofort, alle {seconds} s"
## Platzhalter: {seconds}, {elite_seconds}.
@export var binding_format: String = "Überlebende stehen {seconds} s, Elite {elite_seconds} s"

@export_group("Ab Rang 4")
## Die Texte der Formen, der Ränge 5, 6 und 8 und der Meisterkarten.
@export var forms: RuneMineFormTexts = RuneMineFormTexts.new()


func describe_trigger(percent: float) -> String:
	return trigger_format.format({"percent": _number(percent)})


func describe_shaped_charge(percent: float) -> String:
	return shaped_charge_format.format({"percent": _number(percent)})


func describe_throw(range_px: float) -> String:
	return throw_format.format({"range": _number(range_px)})


func describe_lure(radius_px: float) -> String:
	return lure_format.format({"radius": _number(radius_px)})


func describe_aftershock(delay_ms: float, radius_factor: float, percent: float) -> String:
	return aftershock_format.format(
		{
			"seconds": _number(delay_ms / 1000.0),
			"factor": _number(radius_factor),
			"percent": _number(percent)
		}
	)


func describe_resupply(lockout_ms: float) -> String:
	return resupply_format.format({"seconds": _number(lockout_ms / 1000.0)})


func describe_binding(hold_ms: float, elite_hold_ms: float) -> String:
	return binding_format.format(
		{"seconds": _number(hold_ms / 1000.0), "elite_seconds": _number(elite_hold_ms / 1000.0)}
	)


## Prüft sich selbst (Regel 8): jeder Platzhalter da, kein Text leer. Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var required_placeholders: Dictionary[String, PackedStringArray] = {
		"trigger_format": PackedStringArray(["percent"]),
		"shaped_charge_format": PackedStringArray(["percent"]),
		"throw_format": PackedStringArray(["range"]),
		"lure_format": PackedStringArray(["radius"]),
		"aftershock_format": PackedStringArray(["seconds", "factor", "percent"]),
		"resupply_format": PackedStringArray(["seconds"]),
		"binding_format": PackedStringArray(["seconds", "elite_seconds"]),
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
