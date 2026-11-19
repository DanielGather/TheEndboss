class_name DeathknightChargeConfig
extends Resource
## Der Sturmangriff des Deathknight (PRD Boss2_Deathknight 3.2): Er bleibt stehen, ein Streifen in
## Richtung der Figur warnt, dann stürmt er den Streifen entlang. Berührt er die Figur dabei, nimmt
## sie Schaden, einmal je Sturm. Danach steht er kurz. Die Richtung steht beim Beginn der Warnung
## fest; ausweichen heißt zur Seite gehen.

@export_group("Ablauf")
## Ist der Sturmangriff eingeschaltet? Aus: Er stürmt nie.
@export var enabled: bool = true
## Ab dieser Phase stürmt er (1 bis 3).
@export var min_phase: int = 1
## Wann der erste Sturm kommt, in Sekunden nach dem Beginn der Phase `min_phase`.
@export var first_charge_s: float = 4.0
## Pause vom Ende eines Sturms (nach der Erholung) bis zur nächsten Warnung, in Sekunden.
@export var cooldown_s: float = 9.0

@export_group("Sturm")
## So lange warnt der Streifen, in Sekunden; der Boss steht dabei.
@export var windup_s: float = 1.0
## Tempo des Sturms in Einheiten pro Sekunde.
@export var speed: float = 1100.0
## So weit stürmt er höchstens; der Rand der Arena hält ihn früher auf.
@export var max_distance: float = 900.0
## So lange steht er nach dem Sturm, in Sekunden.
@export var recovery_s: float = 0.8
## Schaden, wenn er die Figur beim Sturm berührt (einmal je Sturm).
@export var damage: float = 35.0

@export_group("Wut")
## Unter diesem Lebensanteil stürmt er in Serien (Daniel 19.11.2026: „wenn der Boss kurz vorm Ende
## ist … dass der Sturmangriff 2, 3, 4 Mal hintereinander kommt … und wird auch immer schneller“);
## 0 = nie.
@export var enrage_hp_ratio: float = 0.3
## So viele Stürme hat eine Serie mindestens (zufällig bis `enrage_max_count`).
@export var enrage_min_count: int = 2
## So viele Stürme hat eine Serie höchstens.
@export var enrage_max_count: int = 4
## Je weiterem Sturm der Serie wächst das Tempo um diesen Anteil des Grundtempos (0,2 = +20 %
## je Sturm).
@export var enrage_speed_step: float = 0.2
## Warnung der weiteren Stürme einer Serie, in Sekunden (der erste warnt `windup_s`).
@export var enrage_windup_s: float = 0.5
## So lange steht er zwischen zwei Stürmen der Serie, in Sekunden (nach dem letzten `recovery_s`).
@export var enrage_recovery_s: float = 0.25

@export_group("Optik")
## Farbe des Warnstreifens; die Deckkraft wächst mit der Warnung von 0 bis zu diesem Alpha.
@export var telegraph_color: Color = Color(0.85, 0.15, 0.15, 0.45)
## Farbe des Randes des Warnstreifens (voll sichtbar, solange er warnt).
@export var telegraph_edge_color: Color = Color(1.0, 0.45, 0.35, 0.9)
## Breite des Randes in Arena-Einheiten.
@export var telegraph_edge_width: float = 3.0


## Stürmt er in dieser Phase?
func is_available_in(phase: BossPhase.Phase) -> bool:
	return enabled and phase >= min_phase


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if min_phase < 1 or min_phase > 3:
		problems.append("min_phase muss zwischen 1 und 3 liegen (ist %d)." % min_phase)
	problems.append_array(
		ConfigChecks.find_range_problems("enrage_hp_ratio", enrage_hp_ratio, 0.0, 1.0)
	)
	if enrage_min_count < 1 or enrage_max_count < enrage_min_count:
		(
			problems
			. append(
				(
					"enrage_min_count muss mindestens 1 und höchstens enrage_max_count sein (ist %d, %d)."
					% [enrage_min_count, enrage_max_count]
				)
			)
		)
	var positive_values: Dictionary[String, float] = {
		"cooldown_s": cooldown_s,
		"windup_s": windup_s,
		"speed": speed,
		"max_distance": max_distance,
		"enrage_windup_s": enrage_windup_s,
	}
	for value_name in positive_values:
		problems.append_array(
			ConfigChecks.find_positive_problems(value_name, positive_values[value_name])
		)
	var non_negative_values: Dictionary[String, float] = {
		"first_charge_s": first_charge_s,
		"recovery_s": recovery_s,
		"damage": damage,
		"telegraph_edge_width": telegraph_edge_width,
		"enrage_speed_step": enrage_speed_step,
		"enrage_recovery_s": enrage_recovery_s,
	}
	for value_name in non_negative_values:
		problems.append_array(
			ConfigChecks.find_non_negative_problems(value_name, non_negative_values[value_name])
		)
	return problems
