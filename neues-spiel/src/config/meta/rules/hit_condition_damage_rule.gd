class_name HitConditionDamageRule
extends PassiveRuleDef
## Meisterschaften „Angriff“, „Krit“ und „Elemente“ (PRD Berufungen und Passivbaum 5.4): mehr
## Schaden je Treffer unter einer Bedingung – volles Leben, Gegner um die Figur, ein Krit gegen ein
## Ziel mit Zustand, ein Ziel mit zwei verschiedenen Zuständen. Jede Meisterschaft setzt nur ihre
## Zahl, die übrigen bleiben 0. Wie die anderen Schadens-Regeln für Treffer, nicht für Takte; im
## Dungeon und im Boss-Kampf.

@export_group("Volles Leben")
## So viel Prozent mehr Schaden, solange das Leben voll ist (mit Am Abgrund: an seiner Grenze).
## Beispiel: 15.
@export var full_life_damage_percent: float = 0.0

@export_group("Gegner in der Nähe")
## So viel Prozent mehr Schaden je Gegner im Umkreis `nearby_radius_px` um die Figur. Beispiel: 1.
@export var nearby_enemy_damage_percent: float = 0.0
## Umkreis um die Figur in Einheiten, in dem Gegner zählen (größer als 0). Beispiel: 200.
@export var nearby_radius_px: float = 200.0
## Höchstens so viel Prozent mehr Schaden durch Gegner in der Nähe. Beispiel: 15.
@export var nearby_max_percent: float = 0.0

@export_group("Zustände")
## So viel Prozent mehr Schaden macht ein Krit gegen ein Ziel mit mindestens einem Zustand.
## Beispiel: 15.
@export var conditioned_crit_damage_percent: float = 0.0
## So viel Prozent mehr Schaden nimmt ein Ziel mit mindestens zwei verschiedenen Zuständen.
## Beispiel: 15.
@export var multi_condition_damage_percent: float = 0.0


## Zählt die Zahlen von `other` zu diesen (nur für eine neue Summe, nie an einer Config).
func add_from(other: HitConditionDamageRule) -> void:
	full_life_damage_percent += other.full_life_damage_percent
	nearby_enemy_damage_percent += other.nearby_enemy_damage_percent
	nearby_max_percent += other.nearby_max_percent
	if other.nearby_enemy_damage_percent > 0.0:
		nearby_radius_px = other.nearby_radius_px
	conditioned_crit_damage_percent += other.conditioned_crit_damage_percent
	multi_condition_damage_percent += other.multi_condition_damage_percent


## Zählen Gegner in der Nähe überhaupt?
func counts_nearby_enemies() -> bool:
	return nearby_enemy_damage_percent > 0.0


## Faktor auf einen Treffer: `is_full_life` (Leben an seiner Obergrenze), `nearby_count` Gegner um
## die Figur, ein Krit oder nicht, `condition_count` verschiedene Zustände am Ziel. 1 = nichts.
func get_factor(
	is_full_life: bool, nearby_count: int, is_crit: bool, condition_count: int
) -> float:
	var percent := full_life_damage_percent if is_full_life else 0.0
	percent += minf(nearby_enemy_damage_percent * nearby_count, nearby_max_percent)
	if is_crit and condition_count >= 1:
		percent += conditioned_crit_damage_percent
	if condition_count >= 2:
		percent += multi_condition_damage_percent
	return 1.0 + percent / 100.0


func validate() -> Array[String]:
	var problems: Array[String] = []
	for value_name: String in [
		"full_life_damage_percent",
		"nearby_enemy_damage_percent",
		"nearby_max_percent",
		"conditioned_crit_damage_percent",
		"multi_condition_damage_percent",
	]:
		var value: float = get(value_name)
		problems.append_array(ConfigChecks.find_non_negative_problems(value_name, value))
	problems.append_array(ConfigChecks.find_positive_problems("nearby_radius_px", nearby_radius_px))
	return problems
