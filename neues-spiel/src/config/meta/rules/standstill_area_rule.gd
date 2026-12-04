class_name StandstillAreaRule
extends PassiveRuleDef
## Schlüsselknoten Ruhepol (PRD Berufungen und Passivbaum 5.2): Steht die Figur still, sind die
## Flächen ihres Start-Zaubers (Explosionen, Pulsschlag, liegender Boden) größer; in Bewegung
## kleiner. Ob sie steht, entscheidet der Wurf (wie bei der Rune Sturmschritt). Im Dungeon und im
## Boss-Kampf.

@export_group("Wirkung")
## So viel Prozent größer sind die Flächen im Stillstand. Beispiel: 50.
@export var standing_area_percent: float = 50.0
## So viel Prozent kleiner sind die Flächen in Bewegung. Beispiel: 25.
@export var moving_area_reduction_percent: float = 25.0


## Faktor auf Radien von Flächen, je nachdem, ob die Figur steht.
func get_area_factor(is_standing: bool) -> float:
	if is_standing:
		return 1.0 + standing_area_percent / 100.0
	return 1.0 - moving_area_reduction_percent / 100.0


func validate() -> Array[String]:
	var problems := ConfigChecks.find_non_negative_problems(
		"standing_area_percent", standing_area_percent
	)
	problems.append_array(
		ConfigChecks.find_range_problems(
			"moving_area_reduction_percent", moving_area_reduction_percent, 0.0, 99.0
		)
	)
	return problems
