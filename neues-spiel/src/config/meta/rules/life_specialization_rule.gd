class_name LifeSpecializationRule
extends PassiveRuleDef
## Meisterschaften „Leben“ und „Erneuerung“ (PRD Berufungen und Passivbaum 5.4) am Leben der Figur
## (`PlayerVitals`): weniger Schaden mit wenig Leben, ein Anteil des Lebens als zusätzliche
## Barriere, schnellere Regeneration nach einer Weile ohne Schaden, mehr erhaltene Heilung und
## Heilung beim Level-up im Dungeon. Jede Meisterschaft setzt nur ihre Zahl.

@export_group("Wenig Leben")
## Unter diesem Anteil des Lebens (0 bis 1) nimmt die Figur weniger Schaden. Beispiel: 0,3.
@export var low_life_threshold: float = 0.3
## So viel Prozent weniger Schaden unter der Schwelle. Beispiel: 20.
@export var low_life_damage_reduction_percent: float = 0.0

@export_group("Barriere")
## So viel Prozent des maximalen Lebens (vor Geisterhaut) kommen als eigene Barriere dazu.
## Beispiel: 5.
@export var life_as_barrier_percent: float = 0.0

@export_group("Regeneration")
## Nach so vielen Millisekunden ohne erlittenen Schaden regeneriert die Figur schneller.
## Beispiel: 3000.
@export var idle_regen_delay_ms: float = 3000.0
## Faktor auf die Regeneration nach der Wartezeit (1 = unverändert). Beispiel: 2.
@export var idle_regen_factor: float = 1.0

@export_group("Heilung")
## So viel Prozent mehr erhaltene Heilung (alles außer Belohnungen); Heilungsminderung rechnet
## danach. Beispiel: 20.
@export var healing_received_bonus_percent: float = 0.0
## Ein Level-up im Dungeon heilt so viel Prozent des maximalen Lebens. Beispiel: 20.
@export var level_up_heal_percent: float = 0.0


## Zählt die Zahlen von `other` zu diesen (nur für eine neue Summe, nie an einer Config).
func add_from(other: LifeSpecializationRule) -> void:
	if other.low_life_damage_reduction_percent > 0.0:
		low_life_threshold = other.low_life_threshold
	low_life_damage_reduction_percent += other.low_life_damage_reduction_percent
	life_as_barrier_percent += other.life_as_barrier_percent
	if other.idle_regen_factor != 1.0:
		idle_regen_delay_ms = other.idle_regen_delay_ms
		idle_regen_factor *= other.idle_regen_factor
	healing_received_bonus_percent += other.healing_received_bonus_percent
	level_up_heal_percent += other.level_up_heal_percent


## Faktor auf erlittenen Schaden bei diesem Anteil des Lebens (0 bis 1).
func get_damage_taken_factor(life_fraction: float) -> float:
	if life_fraction >= low_life_threshold:
		return 1.0
	return maxf(0.0, 1.0 - low_life_damage_reduction_percent / 100.0)


## Faktor auf die Regeneration nach `ms_without_damage` Millisekunden ohne erlittenen Schaden.
func get_regen_factor(ms_without_damage: float) -> float:
	return idle_regen_factor if ms_without_damage >= idle_regen_delay_ms else 1.0


## Faktor auf erhaltene Heilung (außer Belohnungen).
func get_healing_factor() -> float:
	return 1.0 + healing_received_bonus_percent / 100.0


func validate() -> Array[String]:
	var problems := ConfigChecks.find_range_problems(
		"low_life_threshold", low_life_threshold, 0.0, 1.0
	)
	problems.append_array(
		ConfigChecks.find_range_problems(
			"low_life_damage_reduction_percent", low_life_damage_reduction_percent, 0.0, 100.0
		)
	)
	for value_name: String in [
		"life_as_barrier_percent",
		"idle_regen_delay_ms",
		"healing_received_bonus_percent",
		"level_up_heal_percent",
	]:
		var value: float = get(value_name)
		problems.append_array(ConfigChecks.find_non_negative_problems(value_name, value))
	problems.append_array(
		ConfigChecks.find_positive_problems("idle_regen_factor", idle_regen_factor)
	)
	return problems
