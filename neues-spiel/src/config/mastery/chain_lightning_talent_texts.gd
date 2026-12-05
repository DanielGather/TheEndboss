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

@export_group("Ränge 4 bis 8")
## Wanderfunke. Platzhalter: {seconds}, {loss}, {end}.
@export
var wandering_spark_format: String = "Alle {seconds} s ein Sprung, je −{loss} %, Ende unter {end} %"
## Donnerkeil. Platzhalter: {percent}.
@export var thunderbolt_format: String = "Statt Sprüngen: Einschläge im Ziel mit je {percent} %"
## Gewitterwand. Platzhalter: {percent}.
@export var thunder_wall_format: String = "Statt Sprüngen: Linie hinter dem Ziel, je {percent} %"
## Dauerläufer. Platzhalter: {percent}.
@export var endurance_format: String = "Der Wanderfunke endet erst unter {percent} %"
## Hammerschlag. Platzhalter: {points}.
@export var hammer_blow_format: String = "Jeder weitere Einschlag: +{points} Punkte Krit-Chance"
## Hammerschlag mit genau einem Punkt. Platzhalter: {points}.
@export var hammer_blow_one_format: String = "Jeder weitere Einschlag: +{points} Punkt Krit-Chance"
## Breite Front. Platzhalter: {width}, {duration}.
@export var broad_front_format: String = "Linie {width}× so breit, Schock {duration}× so lang"
## Kettenreaktion. Platzhalter: {count}.
@export var chain_reaction_format: String = "Je Kill ein Sprung mehr, höchstens +{count} je Wurf"
## Überlast. Platzhalter: {percent}, {count}.
@export
var overload_format: String = "+{percent} % Schaden, wenn ein Wurf höchstens {count} Gegner trifft"
## Restladung. Platzhalter: {percent}.
@export var residual_charge_format: String = "Wurf ohne Krit: Abklingzeit −{percent} %"
## Sturmlauf (ohne Zahl).
@export var storm_run_text: String = "Nach einem Blink ist der nächste Wurf sofort bereit"
## Auge des Sturms. Platzhalter: {count}.
@export var eye_of_storm_format: String = "Im Stand: +{count} Sprünge"
## Auge des Sturms mit genau einem Sprung. Platzhalter: {count}.
@export var eye_of_storm_one_format: String = "Im Stand: +{count} Sprung"

@export_group("Meisterkarten")
## Endlosfunke. Platzhalter: {loss}.
@export var endless_spark_format: String = "Springt auch auf getroffene Gegner, je Sprung −{loss} %"
## Weltendonner ohne Zuschlag. Platzhalter: {radius}.
@export var world_thunder_format: String = "Jeder Einschlag trifft auch im Umkreis {radius}"
## Weltendonner mit Zuschlag. Platzhalter: {radius}, {bonus}.
@export
var world_thunder_bonus_format: String = "Einschläge treffen im Umkreis {radius}, dort +{bonus} %"
## Sturmwand. Platzhalter: {percent}.
@export var storm_wall_format: String = "Linie in beide Richtungen, je {percent} %"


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


func describe_wandering_spark(step_ms: float, loss_percent: float, end_percent: float) -> String:
	return (
		wandering_spark_format
		. format(
			{
				"seconds": _number(step_ms / 1000.0),
				"loss": _number(loss_percent),
				"end": _number(end_percent),
			}
		)
	)


func describe_thunderbolt(percent: float) -> String:
	return thunderbolt_format.format({"percent": _number(percent)})


func describe_thunder_wall(percent: float) -> String:
	return thunder_wall_format.format({"percent": _number(percent)})


func describe_endurance(percent: float) -> String:
	return endurance_format.format({"percent": _number(percent)})


func describe_hammer_blow(points: float) -> String:
	var template := CountText.pick(points, hammer_blow_one_format, hammer_blow_format)
	return template.format({"points": _number(points)})


func describe_broad_front(width_factor: float, duration_factor: float) -> String:
	return broad_front_format.format(
		{"width": _number(width_factor), "duration": _number(duration_factor)}
	)


func describe_chain_reaction(count: int) -> String:
	return chain_reaction_format.format({"count": count})


func describe_overload(percent: float, count: int) -> String:
	return overload_format.format({"percent": _number(percent), "count": count})


func describe_residual_charge(percent: float) -> String:
	return residual_charge_format.format({"percent": _number(percent)})


func describe_eye_of_storm(count: int) -> String:
	var template := CountText.pick(count, eye_of_storm_one_format, eye_of_storm_format)
	return template.format({"count": count})


func describe_endless_spark(loss_percent: float) -> String:
	return endless_spark_format.format({"loss": _number(loss_percent)})


func describe_world_thunder(radius_px: float, bonus_percent: float) -> String:
	if bonus_percent <= 0.0:
		return world_thunder_format.format({"radius": _number(radius_px)})
	return world_thunder_bonus_format.format(
		{"radius": _number(radius_px), "bonus": _number(bonus_percent)}
	)


func describe_storm_wall(percent: float) -> String:
	return storm_wall_format.format({"percent": _number(percent)})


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
		"wandering_spark_format": PackedStringArray(["seconds", "loss", "end"]),
		"thunderbolt_format": PackedStringArray(["percent"]),
		"thunder_wall_format": PackedStringArray(["percent"]),
		"endurance_format": PackedStringArray(["percent"]),
		"hammer_blow_format": PackedStringArray(["points"]),
		"hammer_blow_one_format": PackedStringArray(["points"]),
		"broad_front_format": PackedStringArray(["width", "duration"]),
		"chain_reaction_format": PackedStringArray(["count"]),
		"overload_format": PackedStringArray(["percent", "count"]),
		"residual_charge_format": PackedStringArray(["percent"]),
		"eye_of_storm_format": PackedStringArray(["count"]),
		"eye_of_storm_one_format": PackedStringArray(["count"]),
		"endless_spark_format": PackedStringArray(["loss"]),
		"world_thunder_format": PackedStringArray(["radius"]),
		"world_thunder_bonus_format": PackedStringArray(["radius", "bonus"]),
		"storm_wall_format": PackedStringArray(["percent"]),
	}
	for property_name in required_placeholders:
		problems.append_array(
			ConfigChecks.find_template_problems(
				property_name, str(get(property_name)), required_placeholders[property_name]
			)
		)
	if discharge_text.strip_edges().is_empty():
		problems.append("discharge_text fehlt.")
	if storm_run_text.strip_edges().is_empty():
		problems.append("storm_run_text fehlt.")
	return problems


static func _number(value: float) -> String:
	return UpgradeStrengthTexts.format_number(value)
