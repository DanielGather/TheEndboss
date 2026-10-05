class_name WarlockBoltConfig
extends Resource
## Das Geschoss des Warlock, seine erste Fähigkeit ab Phase 1 (`phase1.frostbolt` in
## warlock.gameplay.config.ts in TheIdle; der Name stammt aus einem früheren Entwurf, gezeigt wird
## eine Nadel). Es fliegt gerade auf die Figur zu.

@export_group("Schaden")
## Schaden an der Figur bei einem Treffer. Referenzwert (damage): 5.
@export var damage: float = 5.0

@export_group("Flug")
## Fluggeschwindigkeit in Einheiten pro Sekunde. Referenzwert (speed): 550.
@export var speed: float = 550.0
## Hat das Geschoss mehr als so viel (Einheiten) außerhalb der Arena erreicht, ist es weg. In
## warlock.behavior.ts stand der Wert fest im Code (30).
@export var arena_exit_margin: float = 30.0

@export_group("Takt")
## Kürzester Abstand zwischen zwei Schüssen in Sekunden. Referenzwert (minIntervalSeconds): 1.
@export var min_interval_s: float = 1.0
## Längster Abstand zwischen zwei Schüssen in Sekunden. Der Abstand ist zufällig dazwischen, auch
## der erste. Referenzwert (maxIntervalSeconds): 2.5.
@export var max_interval_s: float = 2.5

@export_group("Hitbox")
## Radius des Trefferkreises. Bewusst unabhängig von der sichtbaren Größe des Bildes, damit eine
## andere Skalierung nie still die Fairness ändert. Referenzwert (hitRadius): 10.
@export var hit_radius: float = 10.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if not is_finite(damage) or damage < 0.0:
		problems.append("damage muss endlich und mindestens 0 sein (ist %s)." % damage)
	if not is_finite(speed) or speed <= 0.0:
		problems.append("speed muss endlich und größer als 0 sein (ist %s)." % speed)
	if not is_finite(arena_exit_margin) or arena_exit_margin < 0.0:
		problems.append(
			"arena_exit_margin muss endlich und mindestens 0 sein (ist %s)." % arena_exit_margin
		)
	if not is_finite(min_interval_s) or min_interval_s < 0.0:
		problems.append(
			"min_interval_s muss endlich und mindestens 0 sein (ist %s)." % min_interval_s
		)
	if not is_finite(max_interval_s) or max_interval_s < min_interval_s:
		problems.append(
			(
				"max_interval_s muss endlich und mindestens min_interval_s sein (ist %s, min %s)."
				% [max_interval_s, min_interval_s]
			)
		)
	if not is_finite(hit_radius) or hit_radius <= 0.0:
		problems.append("hit_radius muss endlich und größer als 0 sein (ist %s)." % hit_radius)
	return problems
