class_name WarlockPhasesConfig
extends Resource
## Die Phasen und die Wut (Enrage) des Warlock (PRD Warlock-Mechaniken, Abschnitt 5): wann Phase 2
## und die Wut beginnen und was die Wut ändert. Die Wut gilt ab dem Lebensanteil `enrage_hp_ratio`,
## einmalig, und bleibt bis zum Ende des Kampfes; ab dann sind alle Fähigkeiten verfügbar. Alle
## Faktoren sind unabhängig voneinander einstellbar; 1 heißt keine Änderung.

@export_group("Phasen")
## Ab diesem Lebensanteil beginnt Phase 2 (0.75 = bei 75 % Leben).
@export var phase2_hp_ratio: float = 0.75
## Ab diesem Lebensanteil beginnt die Wut (0.3 = bei 30 % Leben).
@export var enrage_hp_ratio: float = 0.3

@export_group("Wut: Fähigkeiten")
## Multipliziert die Abklingzeiten aller Fähigkeiten in der Wut (0.5 = halb so lang).
@export var enrage_cooldown_multiplier: float = 0.5
## Tempo der Cast-Animation in der Wut (1.3 = 30 % schneller).
@export var enrage_cast_speed_multiplier: float = 1.3
## Multipliziert die Vorwarnzeiten in der Wut (1.0 = unverändert, damit Angriffe lesbar bleiben).
@export var enrage_telegraph_multiplier: float = 1.0

@export_group("Wut: Bewegung")
## Multipliziert die Geschwindigkeit der Bewegung in der Wut. Referenzwert (movementSpeedMultiplier,
## TheIdle): 2.5.
@export var enrage_movement_speed_multiplier: float = 2.5

@export_group("Wut: Optik")
## Farbton des Warlock ab dem Beginn der Wut (Weiß = keine Tönung).
@export var enrage_tint: Color = Color(1.0, 0.75, 0.75)
## Farbe des kurzen Blitzes beim Beginn der Wut; er klingt in `enrage_screen_shake_ms` auf
## `enrage_tint` ab.
@export var enrage_flash_color: Color = Color(1.0, 0.2, 0.2)
## Stärke des Kamerawackelns beim Beginn der Wut in Pixeln (0 = kein Wackeln).
@export var enrage_screen_shake_px: float = 4.0
## Dauer des Kamerawackelns beim Beginn der Wut in Millisekunden.
@export var enrage_screen_shake_ms: float = 300.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(_find_ratio_problems())
	problems.append_array(_find_factor_problems())
	problems.append_array(_find_optics_problems())
	return problems


## Beide Anteile liegen zwischen 0 (ausgeschlossen) und 1, und die Wut kommt nach Phase 2.
func _find_ratio_problems() -> Array[String]:
	var problems: Array[String] = []
	var ratios: Dictionary[String, float] = {
		"phase2_hp_ratio": phase2_hp_ratio, "enrage_hp_ratio": enrage_hp_ratio
	}
	for ratio_name in ratios:
		var ratio := ratios[ratio_name]
		if is_nan(ratio) or ratio <= 0.0 or ratio > 1.0:
			problems.append(
				"%s muss größer als 0 und höchstens 1 sein (ist %s)." % [ratio_name, ratio]
			)
	if not enrage_hp_ratio < phase2_hp_ratio:
		problems.append(
			(
				"enrage_hp_ratio muss kleiner als phase2_hp_ratio sein (ist %s und %s)."
				% [enrage_hp_ratio, phase2_hp_ratio]
			)
		)
	return problems


func _find_factor_problems() -> Array[String]:
	var problems: Array[String] = []
	var factors: Dictionary[String, float] = {
		"enrage_cooldown_multiplier": enrage_cooldown_multiplier,
		"enrage_cast_speed_multiplier": enrage_cast_speed_multiplier,
		"enrage_telegraph_multiplier": enrage_telegraph_multiplier,
		"enrage_movement_speed_multiplier": enrage_movement_speed_multiplier,
	}
	for factor_name in factors:
		var factor := factors[factor_name]
		if not is_finite(factor) or factor <= 0.0:
			problems.append(
				"%s muss endlich und größer als 0 sein (ist %s)." % [factor_name, factor]
			)
	return problems


func _find_optics_problems() -> Array[String]:
	var problems: Array[String] = []
	var amounts: Dictionary[String, float] = {
		"enrage_screen_shake_px": enrage_screen_shake_px,
		"enrage_screen_shake_ms": enrage_screen_shake_ms,
	}
	for amount_name in amounts:
		var amount := amounts[amount_name]
		if not is_finite(amount) or amount < 0.0:
			problems.append(
				"%s muss endlich und mindestens 0 sein (ist %s)." % [amount_name, amount]
			)
	return problems
