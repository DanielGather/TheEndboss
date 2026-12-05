class_name ChainLightningTalentTexts
extends Resource
## Die Stärke der Kettenblitz-Talente als Text (Talente-Screen, PRD Talentbäume der Zauber 5), ein
## Teil der `UpgradeStrengthTexts` (eigene Resource, damit jener Katalog nicht über seine Grenze
## wächst). Die Zahlen kommen aus dem Effekt (`AbilityUpgradeEffect.describe_strength`); die
## Vorlagen haben benannte Platzhalter, `validate()` prüft sie.

@export_group("Ränge 1 bis 3")
## Weitsprung. Platzhalter: {percent}.
@export var jump_radius_format: String = "+{percent} % Sprungradius"
## Leitfähig. Platzhalter: {percent}.
@export
var conductive_format: String = "Sprünge auf geschockte Gegner: {percent} % des vorigen Treffers"
## Erdung. Platzhalter: {bonus}, {loss}.
@export var grounding_format: String = "Erster Einschlag +{bonus} %, jeder Sprung −{loss} %"
## Statik. Platzhalter: {percent}, {step}, {max}.
@export var static_charge_format: String = "+{percent} % je {step} px gelaufen, höchstens +{max} %"
## Entladung (ohne Zahl).
@export var discharge_text: String = "Volle Ladung: erster Einschlag sicher kritisch"
## Rückschlag. Platzhalter: {percent}.
@export var return_strike_format: String = "Springt zum ersten Ziel zurück: {percent} % Schaden"
## Nachzucken. Platzhalter: {seconds}, {percent}.
@export var twitch_format: String = "Getroffene zucken nach {seconds} s: {percent} % des Treffers"


func describe_jump_radius(percent: float) -> String:
	return jump_radius_format.format({"percent": _number(percent)})


func describe_conductive(percent: float) -> String:
	return conductive_format.format({"percent": _number(percent)})


func describe_grounding(bonus_percent: float, loss_percent: float) -> String:
	return grounding_format.format({"bonus": _number(bonus_percent), "loss": _number(loss_percent)})


func describe_static_charge(step_px: float, percent_per_step: float, max_percent: float) -> String:
	return (
		static_charge_format
		. format(
			{
				"percent": _number(percent_per_step),
				"step": _number(step_px),
				"max": _number(max_percent),
			}
		)
	)


func describe_return_strike(percent: float) -> String:
	return return_strike_format.format({"percent": _number(percent)})


func describe_twitch(delay_ms: float, percent: float) -> String:
	return twitch_format.format(
		{"seconds": _number(delay_ms / 1000.0), "percent": _number(percent)}
	)


## Prüft sich selbst (Regel 8): jeder Platzhalter da, kein Text leer. Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var required_placeholders: Dictionary[String, PackedStringArray] = {
		"jump_radius_format": PackedStringArray(["percent"]),
		"conductive_format": PackedStringArray(["percent"]),
		"grounding_format": PackedStringArray(["bonus", "loss"]),
		"static_charge_format": PackedStringArray(["percent", "step", "max"]),
		"return_strike_format": PackedStringArray(["percent"]),
		"twitch_format": PackedStringArray(["seconds", "percent"]),
	}
	for property_name in required_placeholders:
		problems.append_array(
			ConfigChecks.find_template_problems(
				property_name, str(get(property_name)), required_placeholders[property_name]
			)
		)
	if discharge_text.strip_edges().is_empty():
		problems.append("discharge_text fehlt.")
	return problems


static func _number(value: float) -> String:
	return UpgradeStrengthTexts.format_number(value)
