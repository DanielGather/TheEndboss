class_name DamageOverTimeIntakeRule
extends PassiveRuleDef
## Schlüsselknoten Kaltes Blut (PRD Berufungen und Passivbaum 5.2): Erlittener Schaden trifft die
## Figur nicht sofort, sondern verteilt über eine Zeit; dafür heilt sie weniger. Tödliche
## Boss-Mechaniken (`PlayerVitals.take_lethal_damage`) bleiben sofort tödlich. Nur der ursprüngliche
## Treffer setzt die Wartezeit der Barriere neu; die verteilten Takte treffen zuerst die Barriere.
## Im Dungeon und im Boss-Kampf.

@export_group("Verteilen")
## Über so viele Millisekunden verteilt sich jeder erlittene Treffer gleichmäßig. Beispiel: 4000.
@export var spread_ms: float = 4000.0

@export_group("Preis")
## So viel Prozent weniger Heilung (Regeneration, Lebensraub, Heilungen aus Karten und Boni; nicht
## die Ersatzkarte „Heilung“). Beispiel: 30.
@export var healing_reduction_percent: float = 30.0


## Faktor auf jede Heilung (0,7 bei 30 %).
func get_healing_factor() -> float:
	return 1.0 - healing_reduction_percent / 100.0


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("spread_ms", spread_ms)
	problems.append_array(
		ConfigChecks.find_range_problems(
			"healing_reduction_percent", healing_reduction_percent, 0.0, 100.0
		)
	)
	return problems
