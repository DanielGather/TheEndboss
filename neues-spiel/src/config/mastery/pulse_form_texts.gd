class_name PulseFormTexts
extends Resource
## Die Stärke der Pulsschlag-Talente der Ränge 4 bis 8 und seiner Meisterkarten als Text
## (Talente-Screen und Level-up, PRD Talentbäume der Zauber 6), ein Teil der `PulseTalentTexts`.
## Die Zahlen kommen aus dem Effekt (`AbilityUpgradeEffect.describe_strength`); die Vorlagen haben
## benannte Platzhalter, `validate()` prüft sie.

@export_group("Ränge 4 bis 8")
## Feuerwalze. Platzhalter: {percent}.
@export var fire_roller_format: String = "Halbkreis in Laufrichtung, +{percent} % Reichweite"
## Implosion. Platzhalter: {distance}, {percent}.
@export var implosion_format: String = "Zieht {distance} px zur Mitte, Mittelschlag {percent} %"
## Zwillingspuls. Platzhalter: {count}, {seconds}, {percent}.
@export var twin_pulse_format: String = "{count} Pulse im Abstand von {seconds} s, je {percent} %"
## Zwillingspuls mit genau einem Puls. Platzhalter: {count}, {seconds}, {percent}.
@export var twin_pulse_one_format := "{count} Puls im Abstand von {seconds} s, je {percent} %"
## Rollende Glut. Platzhalter: {seconds}, {percent}.
@export var rolling_ember_format: String = "Brennender Boden {seconds} s, {percent} % je Sekunde"
## Schwerpunkt. Platzhalter: {points}.
@export var center_crit_format: String = "Mittelschlag: +{points} Punkte Krit-Chance"
## Schwerpunkt mit genau einem Punkt. Platzhalter: {points}.
@export var center_crit_one_format: String = "Mittelschlag: +{points} Punkt Krit-Chance"
## Dreiklang. Platzhalter: {count}.
@export var triad_format: String = "Jeder {count}. Wurf: ein Puls mehr"
## Nachdruck. Platzhalter: {percent}, {seconds}.
@export var slow_format: String = "Getroffene {seconds} s lang {percent} % langsamer"
## Glutstau. Platzhalter: {percent}, {max}.
@export
var buildup_format: String = "Je leerem Puls +{percent} % für den nächsten, höchstens +{max} %"
## Zähes Feuer. Platzhalter: {percent}, {max}.
@export var tough_fire_format: String = "Heilt {percent} % je Getroffenem, bis {max} % je Puls"
## Standhaft. Platzhalter: {percent}, {max}.
@export
var steadfast_format: String = "Je Gegner im Radius −{percent} % Schaden an dir, höchstens −{max} %"
## Letzter Schlag. Platzhalter: {threshold}, {percent}.
@export var last_strike_format: String = "Unter {threshold} % Leben {percent} % schneller"

@export_group("Meisterkarten")
## Lawine Stufe 1. Platzhalter: {factor}.
@export var avalanche_format: String = "Walze ×{factor} Reichweite"
## Lawine Stufe 2. Platzhalter: {factor}.
@export var avalanche_push_format: String = "Walze ×{factor} Reichweite, stößt bis ans Ende"
## Schwarzes Loch Stufe 1. Platzhalter: {seconds}.
@export var black_hole_format: String = "Mittelschlag hält {seconds} s fest"
## Schwarzes Loch Stufe 2. Platzhalter: {seconds}, {percent}.
@export
var black_hole_bonus_format: String = "Hält {seconds} s fest, Festgehaltene nehmen +{percent} %"
## Vielklang Stufe 1. Platzhalter: {radius}.
@export var swell_format: String = "Jeder Puls +{radius} % Radius gegenüber dem vorigen"
## Vielklang Stufe 2. Platzhalter: {radius}, {damage}.
@export var swell_damage_format: String = "Je Puls +{radius} % Radius, +{damage} % Schaden mehr"


func describe_fire_roller(reach_percent: float) -> String:
	return fire_roller_format.format({"percent": _number(reach_percent)})


func describe_implosion(pull_px: float, center_percent: float) -> String:
	return implosion_format.format(
		{"distance": _number(pull_px), "percent": _number(center_percent)}
	)


func describe_twin_pulse(count: int, delay_ms: float, damage_percent: float) -> String:
	var template := CountText.pick(count, twin_pulse_one_format, twin_pulse_format)
	return (
		template
		. format(
			{
				"count": count,
				"seconds": _number(delay_ms / 1000.0),
				"percent": _number(damage_percent),
			}
		)
	)


func describe_rolling_ember(duration_ms: float, percent_per_s: float) -> String:
	return rolling_ember_format.format(
		{"seconds": _number(duration_ms / 1000.0), "percent": _number(percent_per_s)}
	)


func describe_center_crit(points: float) -> String:
	var template := CountText.pick(points, center_crit_one_format, center_crit_format)
	return template.format({"points": _number(points)})


func describe_triad(every: int) -> String:
	return triad_format.format({"count": every})


func describe_slow(percent: float, duration_ms: float) -> String:
	return slow_format.format(
		{"percent": _number(percent), "seconds": _number(duration_ms / 1000.0)}
	)


func describe_buildup(percent: float, max_percent: float) -> String:
	return buildup_format.format({"percent": _number(percent), "max": _number(max_percent)})


func describe_tough_fire(percent: float, max_percent: float) -> String:
	return tough_fire_format.format({"percent": _number(percent), "max": _number(max_percent)})


func describe_steadfast(percent: float, max_percent: float) -> String:
	return steadfast_format.format({"percent": _number(percent), "max": _number(max_percent)})


func describe_last_strike(hp_percent: float, speed_percent: float) -> String:
	return last_strike_format.format(
		{"threshold": _number(hp_percent), "percent": _number(speed_percent)}
	)


func describe_avalanche(reach_factor: float, pushes_to_end: bool) -> String:
	var template := avalanche_push_format if pushes_to_end else avalanche_format
	return template.format({"factor": _number(reach_factor)})


func describe_black_hole(hold_ms: float, bonus_percent: float) -> String:
	var template := black_hole_bonus_format if bonus_percent > 0.0 else black_hole_format
	return template.format(
		{"seconds": _number(hold_ms / 1000.0), "percent": _number(bonus_percent)}
	)


func describe_swell(radius_percent: float, damage_percent: float) -> String:
	var template := swell_damage_format if damage_percent > 0.0 else swell_format
	return template.format({"radius": _number(radius_percent), "damage": _number(damage_percent)})


## Prüft sich selbst (Regel 8): jeder Platzhalter da, kein Text leer. Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var required_placeholders: Dictionary[String, PackedStringArray] = {
		"fire_roller_format": PackedStringArray(["percent"]),
		"implosion_format": PackedStringArray(["distance", "percent"]),
		"twin_pulse_format": PackedStringArray(["count", "seconds", "percent"]),
		"twin_pulse_one_format": PackedStringArray(["count", "seconds", "percent"]),
		"rolling_ember_format": PackedStringArray(["seconds", "percent"]),
		"center_crit_format": PackedStringArray(["points"]),
		"center_crit_one_format": PackedStringArray(["points"]),
		"triad_format": PackedStringArray(["count"]),
		"slow_format": PackedStringArray(["percent", "seconds"]),
		"buildup_format": PackedStringArray(["percent", "max"]),
		"tough_fire_format": PackedStringArray(["percent", "max"]),
		"steadfast_format": PackedStringArray(["percent", "max"]),
		"last_strike_format": PackedStringArray(["threshold", "percent"]),
		"avalanche_format": PackedStringArray(["factor"]),
		"avalanche_push_format": PackedStringArray(["factor"]),
		"black_hole_format": PackedStringArray(["seconds"]),
		"black_hole_bonus_format": PackedStringArray(["seconds", "percent"]),
		"swell_format": PackedStringArray(["radius"]),
		"swell_damage_format": PackedStringArray(["radius", "damage"]),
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
