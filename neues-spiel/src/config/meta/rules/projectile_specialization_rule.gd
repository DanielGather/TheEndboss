class_name ProjectileSpecializationRule
extends PassiveRuleDef
## Meisterschaften „Geschosse“ an den Geschossen des Start-Zaubers (PRD Berufungen und Passivbaum
## 5.4): mehr Schaden gegen das erste Ziel eines Geschosses, größer nach einer Flugstrecke. Die
## Geschosse tragen sie ab dem Abschuss (`FireballFlight.specialization`). Im Dungeon und im
## Boss-Kampf. Jede Meisterschaft setzt nur ihre Zahl.

@export_group("Erstes Ziel")
## So viel Prozent mehr Schaden gegen das erste Ziel, das ein Geschoss trifft. Beispiel: 20.
@export var first_target_damage_percent: float = 0.0

@export_group("Wachsen")
## Ab dieser Flugstrecke (Einheiten) ist das Geschoss größer. Beispiel: 300.
@export var growth_after_px: float = 300.0
## So viel Prozent größer ist sein Trefferkreis (und sein Bild) danach. Beispiel: 30.
@export var growth_percent: float = 0.0


## Zählt die Zahlen von `other` zu diesen (nur für eine neue Summe, nie an einer Config).
func add_from(other: ProjectileSpecializationRule) -> void:
	first_target_damage_percent += other.first_target_damage_percent
	if other.growth_percent > 0.0:
		growth_after_px = other.growth_after_px
	growth_percent += other.growth_percent


## Faktor auf den Treffer am ersten Ziel eines Geschosses.
func get_first_target_factor() -> float:
	return 1.0 + first_target_damage_percent / 100.0


## Faktor auf die Größe eines Geschosses nach `traveled_px` Flugstrecke (1 = normal).
func get_growth_factor(traveled_px: float) -> float:
	if growth_percent <= 0.0 or traveled_px < growth_after_px:
		return 1.0
	return 1.0 + growth_percent / 100.0


func validate() -> Array[String]:
	var problems := ConfigChecks.find_non_negative_problems(
		"first_target_damage_percent", first_target_damage_percent
	)
	problems.append_array(
		ConfigChecks.find_non_negative_problems("growth_after_px", growth_after_px)
	)
	problems.append_array(ConfigChecks.find_non_negative_problems("growth_percent", growth_percent))
	return problems
