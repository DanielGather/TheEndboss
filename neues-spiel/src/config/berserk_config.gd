class_name BerserkConfig
extends Resource
## Der Berserker des Seelenhirten, sein Zeitlimit (PRD Boss3_Seelenhirte, Abschnitt 3.8): Nach
## `berserk_after_s` Kampfzeit beginnt ein tödlicher Zauber, den nichts unterbricht. Die Optik
## steht in der `StatusLook`.

## Ist der Berserker eingeschaltet? Aus: Der Kampf hat kein Zeitlimit.
@export var enabled: bool = true
## Nach so vielen Sekunden Kampfzeit beginnt der Berserker; 0 = nie. Er wartet, bis eine laufende
## Seelenernte vorbei ist.
@export var berserk_after_s: float = 480.0
## Dauer des tödlichen Zaubers in Sekunden. Überlebt die Figur, beginnt er von vorn.
@export var cast_s: float = 8.0


## Kommt der Berserker überhaupt?
func is_active() -> bool:
	return enabled and berserk_after_s > 0.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if not is_finite(berserk_after_s) or berserk_after_s < 0.0:
		problems.append(
			"berserk_after_s muss endlich und mindestens 0 sein (ist %s)." % berserk_after_s
		)
	if not is_finite(cast_s) or cast_s <= 0.0:
		problems.append("cast_s muss endlich und größer als 0 sein (ist %s)." % cast_s)
	return problems
