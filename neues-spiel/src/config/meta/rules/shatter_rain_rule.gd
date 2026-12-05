class_name ShatterRainRule
extends PassiveRuleDef
## Kernregel Scherbenregen des Frostwebers (PRD Zauber, Auslöser, Runenwörter 4.8): Stirbt ein
## eingefrorener Gegner oder taut er auf (auch durch Zersplittern), trifft ein Anteil seines vollen
## Lebens als Frostschaden alle anderen Gegner im Umkreis (`ShatterRain`). Im Boss-Kampf: Endet
## „spröde“, nimmt das Ziel ein Vielfaches seines letzten Treffers als Frostschaden.

@export_group("Dungeon")
## So viel Prozent seines vollen Lebens trifft die Gegner im Umkreis (über 0). Beispiel: 15.
@export var max_hp_percent: float = 15.0
## Umkreis um den Gegner in Pixeln (über 0). Beispiel: 120.
@export var radius_px: float = 120.0
## Anteil des Lebensraubs der Scherben (0 bis 1). Beispiel: 0,5.
@export var lifesteal_coefficient: float = 0.5

@export_group("Boss-Kampf")
## So viel Prozent seines letzten Treffers nimmt das Ziel, wenn „spröde“ endet (über 0).
## Beispiel: 300.
@export var boss_hit_percent: float = 300.0


func validate() -> Array[String]:
	var problems: Array[String] = []
	for field_name: String in ["max_hp_percent", "radius_px", "boss_hit_percent"]:
		problems.append_array(ConfigChecks.find_positive_problems(field_name, get(field_name)))
	if lifesteal_coefficient < 0.0 or lifesteal_coefficient > 1.0:
		problems.append("lifesteal_coefficient muss zwischen 0 und 1 liegen.")
	return problems
