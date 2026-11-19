class_name FrostNovaConfig
extends Resource
## Die Frostnova des Deathknight (PRD Boss2_Deathknight 3.4): Er bleibt stehen, ein Kreis um ihn
## füllt sich, dann friert die Fläche. Berührt die Figur den Kreis, nimmt sie Schaden. Der Kreis
## bleibt, wo er beim Beginn der Warnung stand; wer hinausläuft, ist sicher.

@export_group("Ablauf")
## Ist die Frostnova eingeschaltet? Aus: Sie kommt nie.
@export var enabled: bool = true
## Ab dieser Phase kommt sie (1 bis 3).
@export var min_phase: int = 3
## Wann die erste kommt, in Sekunden nach dem Beginn der Phase `min_phase`.
@export var first_cast_s: float = 2.0
## Pause vom Einfrieren bis zur nächsten Warnung, in Sekunden.
@export var cooldown_s: float = 11.0

@export_group("Kreis")
## So lange füllt sich der Kreis, in Sekunden; der Boss steht dabei.
@export var warning_s: float = 1.4
## Radius des Kreises um den Boss.
@export var radius: float = 260.0
## Schaden, wenn die Figur den Kreis beim Einfrieren berührt.
@export var damage: float = 40.0

@export_group("Optik")
## Farbe der Fläche; die Deckkraft wächst mit der Warnung von 0 bis zu diesem Alpha.
@export var fill_color: Color = Color(0.55, 0.85, 1.0, 0.4)
## Farbe des Randes (voll sichtbar, solange der Kreis warnt).
@export var edge_color: Color = Color(0.85, 0.95, 1.0, 0.9)
## Breite des Randes in Arena-Einheiten.
@export var edge_width: float = 3.0


## Kommt sie in dieser Phase?
func is_available_in(phase: BossPhase.Phase) -> bool:
	return enabled and phase >= min_phase


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if min_phase < 1 or min_phase > 3:
		problems.append("min_phase muss zwischen 1 und 3 liegen (ist %d)." % min_phase)
	var positive_values: Dictionary[String, float] = {
		"cooldown_s": cooldown_s,
		"warning_s": warning_s,
		"radius": radius,
		"edge_width": edge_width,
	}
	for value_name in positive_values:
		problems.append_array(
			ConfigChecks.find_positive_problems(value_name, positive_values[value_name])
		)
	var non_negative_values: Dictionary[String, float] = {
		"first_cast_s": first_cast_s,
		"damage": damage,
	}
	for value_name in non_negative_values:
		problems.append_array(
			ConfigChecks.find_non_negative_problems(value_name, non_negative_values[value_name])
		)
	return problems
