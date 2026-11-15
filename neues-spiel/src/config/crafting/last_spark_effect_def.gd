class_name LastSparkEffectDef
extends ArtworkEffectDef
## Letzter Funke (PRD Schmiede-Kunstwerke 3, Runde 3; mit Daniel vom 15.11.2026): Fällt das Leben
## der Figur unter eine Schwelle, laufen Gegner und ihre Geschosse eine Weile langsamer (die Figur,
## ihre Feuerbälle und Abklingzeiten nicht), und jeder Treffer der Figur ist kritisch. Danach eine
## Wartezeit. Platzhalter: {hp_percent}, {duration_s}, {speed_percent}, {slow_percent},
## {cooldown_s}.

@export_group("Auslöser")
## Schwelle als Anteil am vollen Leben (größer als 0 und kleiner als 1). Beispiel: 0,25 = unter
## 25 %.
@export var trigger_below_hp_fraction: float = 0.25
## Nach dem Auslösen so viele Millisekunden Wartezeit bis zum nächsten Mal (mindestens 0).
## Beispiel: 90000 (Daniel, 15.11.2026).
@export var cooldown_ms: float = 90000.0

@export_group("Zeitlupe")
## So lange in Millisekunden laufen Gegner langsamer und Treffer sind kritisch (größer als 0).
## Beispiel: 5000 (Daniel, 15.11.2026).
@export var duration_ms: float = 5000.0
## Tempo der Gegner und ihrer Geschosse in der Zeit (größer als 0, kleiner als 1). Beispiel: 0,25
## = um 75 % langsamer (Daniel, 15.11.2026).
@export var world_time_scale: float = 0.25

@export_group("Optik")
## Farbe des Glühens um die Figur.
@export var glow_color: Color = Color(1.0, 0.85, 0.45, 0.7)
## Radius des Glühens in Pixeln (größer als 0). Beispiel: 110.
@export var glow_radius: float = 110.0
## Funken, die aufsteigen, solange der Effekt läuft (mindestens 1). Beispiel: 40.
@export var ember_count: int = 40
## Farbe der Funken.
@export var ember_color: Color = Color(1.0, 0.9, 0.6, 1.0)
## Wie stark die Kamera beim Auslösen wackelt, in Pixeln (mindestens 0). Beispiel: 8.
@export var shake_px: float = 8.0
## Wie lange sie wackelt, in Millisekunden (mindestens 0). Beispiel: 200.
@export var shake_ms: float = 200.0


func get_placeholder_values() -> Dictionary[String, String]:
	return {
		"hp_percent": UpgradeStrengthTexts.format_number(trigger_below_hp_fraction * 100.0),
		"duration_s": UpgradeStrengthTexts.format_number(duration_ms / 1000.0),
		"speed_percent": UpgradeStrengthTexts.format_number(world_time_scale * 100.0),
		"slow_percent": UpgradeStrengthTexts.format_number((1.0 - world_time_scale) * 100.0),
		"cooldown_s": UpgradeStrengthTexts.format_number(cooldown_ms / 1000.0),
	}


func get_required_placeholders() -> PackedStringArray:
	return PackedStringArray(["hp_percent", "duration_s"])


func validate() -> Array[String]:
	var problems := validate_base()
	for fraction_name: String in ["trigger_below_hp_fraction", "world_time_scale"]:
		var fraction: float = get(fraction_name)
		if not is_finite(fraction) or fraction <= 0.0 or fraction >= 1.0:
			problems.append("%s muss zwischen 0 und 1 liegen (ist %s)." % [fraction_name, fraction])
	for value_name: String in ["duration_ms", "glow_radius"]:
		var value: float = get(value_name)
		problems.append_array(ConfigChecks.find_positive_problems(value_name, value))
	for value_name: String in ["cooldown_ms", "shake_px", "shake_ms"]:
		var value: float = get(value_name)
		problems.append_array(ConfigChecks.find_non_negative_problems(value_name, value))
	if ember_count < 1:
		problems.append("ember_count muss mindestens 1 sein (ist %d)." % ember_count)
	return problems
