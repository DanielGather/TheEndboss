class_name EliteMultipliers
extends Resource
## Die Multiplikatoren eines Elites, zusätzlich zur normalen Skalierung (`multipliers` der
## `EliteConfig` in PRD_Dungeon_Skalierung 8.1).

@export_group("Werte")
## Leben-Multiplikator (größer als 0). Beispiel: 4 = vierfaches Leben.
@export var hp: float = 4.0
## Schaden-Multiplikator (größer als 0). Beispiel: 1.5.
@export var damage: float = 1.5
## Größe in Darstellung und Hitbox (größer als 0). Beispiel: 1.75 = Elites sind 75 % größer.
@export var size_scale: float = 1.75
## EXP-Multiplikator (größer als 0). Beispiel: 5.
@export var xp_reward: float = 5.0
## Multiplikator der Resistenzen gegen Elemente (größer als 0), nach dem Zuschlag der Dungeon-Stufe
## und nur auf positive Werte; Schwächen bleiben (PRD Elemente und Zustände 5.1). Beispiel: 2 = ein
## Elite-Kultist hat 50 % statt 25 % Feuer-Resistenz.
@export var resistance_factor: float = 2.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for property_name: String in ["hp", "damage", "size_scale", "xp_reward", "resistance_factor"]:
		var multiplier: float = get(property_name)
		problems.append_array(ConfigChecks.find_positive_problems(property_name, multiplier))
	return problems
