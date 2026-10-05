class_name BossMovementConfig
extends Resource
## Die Bewegung eines Bosses über die Fläche (`BossMoverConfig` in bossMover.ts in TheIdle, die
## Werte des Warlock stehen unter `movement` in warlock.gameplay.config.ts): wandern zu zufälligen
## Zielen, weich anfahren und abbremsen. Allgemein genug für jeden Boss; die Wut des Warlock ändert
## nur die Geschwindigkeit (`WarlockEnrageConfig`).

@export_group("Tempo")
## Geschwindigkeit bei voller Fahrt, in Einheiten pro Sekunde. Referenzwert (speed): 200.
@export var speed: float = 200.0
## So lange (Sekunden) dauert das Anfahren von 0 auf volle Fahrt und das Abbremsen zurück.
## Referenzwert (accelSeconds): 0.3.
@export var accel_seconds: float = 0.3

@export_group("Ziele")
## Ein neues Ziel liegt mindestens so weit (Einheiten) vom Standort entfernt. Referenzwert
## (minTargetDistance): 300.
@export var min_target_distance: float = 300.0
## Wie viele Zufallsversuche ein neues Ziel bekommt, bevor die weiteste Ecke gilt. In bossMover.ts
## stand der Wert fest im Code (`MAX_TARGET_PICK_ATTEMPTS`): 20.
@export var max_target_attempts: int = 20
## Ab diesem Abstand (Einheiten) gilt ein Ziel als erreicht. In bossMover.ts stand der Wert fest im
## Code (`TARGET_REACHED_THRESHOLD`): 4.
@export var target_reached_distance: float = 4.0

@export_group("Rand")
## Abstand zu jeder Kante der Arena zusätzlich zum Radius des Bosses, in Einheiten. Referenzwert
## (edgeMargin): 40.
@export var edge_margin: float = 40.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if not is_finite(speed) or speed <= 0.0:
		problems.append("speed muss endlich und größer als 0 sein (ist %s)." % speed)
	if not is_finite(accel_seconds) or accel_seconds <= 0.0:
		problems.append(
			"accel_seconds muss endlich und größer als 0 sein (ist %s)." % accel_seconds
		)
	if not is_finite(min_target_distance) or min_target_distance < 0.0:
		problems.append(
			"min_target_distance muss endlich und mindestens 0 sein (ist %s)." % min_target_distance
		)
	if max_target_attempts < 1:
		problems.append(
			"max_target_attempts muss mindestens 1 sein (ist %d)." % max_target_attempts
		)
	if not is_finite(target_reached_distance) or target_reached_distance < 0.0:
		problems.append(
			(
				"target_reached_distance muss endlich und mindestens 0 sein (ist %s)."
				% target_reached_distance
			)
		)
	if not is_finite(edge_margin) or edge_margin < 0.0:
		problems.append("edge_margin muss endlich und mindestens 0 sein (ist %s)." % edge_margin)
	return problems
