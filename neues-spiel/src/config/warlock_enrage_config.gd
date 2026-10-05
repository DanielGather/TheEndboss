class_name WarlockEnrageConfig
extends Resource
## Die Wut des Warlock ("Enrage", `enrage` in warlock.gameplay.config.ts in TheIdle): ab Phase 3
## aktiv und für alle Fähigkeiten und die Bewegung zugleich, deshalb ein eigener Block statt in
## Phase 3. Beide Faktoren sind unabhängig voneinander einstellbar; 1 heißt keine Änderung.

## Die Abstände aller Fähigkeiten (Geschoss, Welle, Säulen) werden hierdurch geteilt, sie kommen
## also entsprechend öfter. Referenzwert (abilitySpeedMultiplier): 2.
@export var ability_speed_multiplier: float = 2.0
## Multipliziert die Geschwindigkeit der Bewegung. Referenzwert (movementSpeedMultiplier): 2.5.
@export var movement_speed_multiplier: float = 2.5


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if not is_finite(ability_speed_multiplier) or ability_speed_multiplier <= 0.0:
		problems.append(
			(
				"ability_speed_multiplier muss endlich und größer als 0 sein (ist %s)."
				% ability_speed_multiplier
			)
		)
	if not is_finite(movement_speed_multiplier) or movement_speed_multiplier <= 0.0:
		problems.append(
			(
				"movement_speed_multiplier muss endlich und größer als 0 sein (ist %s)."
				% movement_speed_multiplier
			)
		)
	return problems
