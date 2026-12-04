class_name BlinkSpecializationRule
extends PassiveRuleDef
## Meisterschaften „Tempo“ am Blink (PRD Berufungen und Passivbaum 5.4): nach einem Blink kurz
## schneller laufen, kürzere Abklingzeit des Blinks. Im Dungeon und im Boss-Kampf. Jede
## Meisterschaft setzt nur ihre Zahl.

@export_group("Nach dem Blink")
## So viel Prozent schneller läuft die Figur nach einem Blink. Beispiel: 20.
@export var after_blink_speed_percent: float = 0.0
## So lange (Millisekunden) hält das an. Beispiel: 2000.
@export var after_blink_duration_ms: float = 2000.0

@export_group("Abklingzeit")
## So viel Prozent kürzer ist die Abklingzeit des Blinks (nach der allgemeinen Verringerung).
## Beispiel: 20.
@export var blink_cooldown_reduction_percent: float = 0.0


## Zählt die Zahlen von `other` zu diesen (nur für eine neue Summe, nie an einer Config).
func add_from(other: BlinkSpecializationRule) -> void:
	if other.after_blink_speed_percent > 0.0:
		after_blink_duration_ms = other.after_blink_duration_ms
	after_blink_speed_percent += other.after_blink_speed_percent
	blink_cooldown_reduction_percent += other.blink_cooldown_reduction_percent


## Faktor auf das Tempo nach einem Blink (1 = keiner).
func get_after_blink_speed_factor() -> float:
	return 1.0 + after_blink_speed_percent / 100.0


## Faktor auf die Abklingzeit des Blinks (1 = unverändert).
func get_cooldown_factor() -> float:
	return maxf(0.0, 1.0 - blink_cooldown_reduction_percent / 100.0)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_non_negative_problems(
		"after_blink_speed_percent", after_blink_speed_percent
	)
	problems.append_array(
		ConfigChecks.find_non_negative_problems("after_blink_duration_ms", after_blink_duration_ms)
	)
	problems.append_array(
		ConfigChecks.find_range_problems(
			"blink_cooldown_reduction_percent", blink_cooldown_reduction_percent, 0.0, 90.0
		)
	)
	return problems
