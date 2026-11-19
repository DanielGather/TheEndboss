class_name DeathGripConfig
extends Resource
## Der Todesgriff des Deathknight (PRD Boss2_Deathknight 3.3): Eine Linie zielt auf die Figur, dann
## fliegt eine Kette geradeaus. Trifft sie, nimmt die Figur Schaden und ist gefesselt: Sie kann
## kaum laufen, Blink ist frei und zerreißt die Kette. Nach der Fessel schlägt an ihrer Stelle der
## Todesstoß ein. Der Boss steht, solange er zielt, die Kette fliegt und die Figur gefesselt ist.

@export_group("Ablauf")
## Ist der Todesgriff eingeschaltet? Aus: Er greift nie.
@export var enabled: bool = true
## Ab dieser Phase greift er (1 bis 3).
@export var min_phase: int = 2
## Wann der erste Griff kommt, in Sekunden nach dem Beginn der Phase `min_phase`.
@export var first_cast_s: float = 3.0
## Pause vom Ende eines Griffs (Fehlwurf oder Todesstoß) bis zum nächsten Zielen, in Sekunden.
@export var cooldown_s: float = 14.0

@export_group("Kette")
## So lange zielt die Linie, in Sekunden; sie folgt dabei der Figur.
@export var aim_s: float = 0.8
## Tempo der Kette in Einheiten pro Sekunde.
@export var chain_speed: float = 900.0
## So weit fliegt die Kette höchstens.
@export var chain_range: float = 900.0
## Radius der Spitze der Kette (Treffer, wenn sie die Figur berührt).
@export var chain_radius: float = 16.0
## Schaden, wenn die Kette trifft (größer als 0: In der Simulation entscheidet der Schaden nach dem
## Ausweichen, ob die Kette gefesselt hat).
@export var chain_damage: float = 10.0

@export_group("Fessel")
## So lange ist die Figur gefesselt, in Sekunden; danach schlägt der Todesstoß ein.
@export var hold_s: float = 2.0
## So weit kann die gefesselte Figur noch laufen (Spielraum ihrer Mitte).
@export var hold_slack: float = 4.0

@export_group("Todesstoß")
## Radius des Todesstoßes um die Stelle der Fessel (Treffer, wenn er die Figur berührt).
@export var strike_radius: float = 80.0
## Schaden des Todesstoßes.
@export var strike_damage: float = 60.0

@export_group("Optik")
## Farbe der Linie, die zielt; die Deckkraft wächst beim Zielen von 0 bis zu diesem Alpha.
@export var aim_color: Color = Color(0.55, 0.85, 1.0, 0.7)
## Farbe der Kette.
@export var chain_color: Color = Color(0.75, 0.8, 0.85, 1.0)
## Breite der Kette und der Linie in Arena-Einheiten.
@export var chain_width: float = 5.0
## Farbe des Rings um die gefesselte Figur.
@export var bound_color: Color = Color(0.55, 0.85, 1.0, 0.95)
## Radius des Rings um die gefesselte Figur, in Arena-Einheiten.
@export var bound_ring_radius: float = 28.0
## Farbe der Fläche des Todesstoßes; die Deckkraft wächst mit der Fessel bis zu diesem Alpha.
@export var strike_color: Color = Color(0.3, 0.05, 0.4, 0.55)


## Greift er in dieser Phase?
func is_available_in(phase: BossPhase.Phase) -> bool:
	return enabled and phase >= min_phase


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if min_phase < 1 or min_phase > 3:
		problems.append("min_phase muss zwischen 1 und 3 liegen (ist %d)." % min_phase)
	var positive_values: Dictionary[String, float] = {
		"cooldown_s": cooldown_s,
		"aim_s": aim_s,
		"chain_speed": chain_speed,
		"chain_range": chain_range,
		"chain_radius": chain_radius,
		"chain_damage": chain_damage,
		"hold_s": hold_s,
		"strike_radius": strike_radius,
		"chain_width": chain_width,
		"bound_ring_radius": bound_ring_radius,
	}
	for value_name in positive_values:
		problems.append_array(
			ConfigChecks.find_positive_problems(value_name, positive_values[value_name])
		)
	var non_negative_values: Dictionary[String, float] = {
		"first_cast_s": first_cast_s,
		"hold_slack": hold_slack,
		"strike_damage": strike_damage,
	}
	for value_name in non_negative_values:
		problems.append_array(
			ConfigChecks.find_non_negative_problems(value_name, non_negative_values[value_name])
		)
	return problems
