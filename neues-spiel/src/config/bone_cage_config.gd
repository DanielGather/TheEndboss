class_name BoneCageConfig
extends Resource
## Das Knochengefängnis des Seelenhirten (PRD Boss3_Seelenhirte, Abschnitt 3.5): Der Boss zaubert,
## dann schließt sich ein Käfig um die Figur. Sie kann darin laufen, aber nicht hinaus; unter ihm
## tickt ein Einschlag. Auswege: den Käfig freischießen oder hinausblinken, dann aus dem
## Sprengradius laufen. Die Optik steht in der `CageLook` der `SoulShepherdVisualConfig`.

@export_group("Ablauf")
## Ist das Knochengefängnis eingeschaltet? Aus: Es kommt keines.
@export var enabled: bool = true
## Abstand zwischen zwei Gefängnissen in Sekunden, je Phase (1, 2, 3); 0 = in dieser Phase nicht
## verfügbar. Seelenhunger verkürzt ihn.
@export var cooldown_s_by_phase: Array[float] = [0.0, 24.0, 22.0]
## Wann das erste Gefängnis kommt, in Sekunden nach Beginn der ersten Phase, in der es verfügbar
## ist.
@export var first_cast_s: float = 8.0
## Wie lange der Boss zaubert, bevor sich der Käfig um die Figur schließt (Ansage), in Sekunden.
@export var cast_s: float = 1.0

@export_group("Käfig")
## Radius des Käfigs: Die Figur bleibt mit ihrer ganzen Hitbox darin; Feuerbälle treffen die Wand.
@export var radius: float = 70.0
## Grundleben des Käfigs (ohne Ausrüstung); wächst mit dem Schaden der Figur.
@export var hp: float = 6.0

@export_group("Zünder")
## So lange nach dem Schließen kommt der Einschlag, in Sekunden (auch wenn der Käfig schon weg ist).
@export var fuse_s: float = 4.5
## Radius des Einschlags um die Mitte des Käfigs (Treffer, wenn er die Figur berührt).
@export var blast_radius: float = 90.0
## Grundschaden des Einschlags (ohne Ausrüstung); wächst mit dem Leben der Figur.
@export var blast_damage: float = 45.0


## Kommt das Gefängnis in dieser Phase?
func is_available_in(phase: BossPhase.Phase) -> bool:
	return cooldown_s_by_phase[phase - 1] > 0.0


## Der Abstand zwischen zwei Gefängnissen in dieser Phase, in Millisekunden.
func get_cooldown_ms(phase: BossPhase.Phase) -> float:
	return cooldown_s_by_phase[phase - 1] * 1000.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var positive_values: Dictionary[String, float] = {
		"cast_s": cast_s,
		"radius": radius,
		"hp": hp,
		"fuse_s": fuse_s,
		"blast_radius": blast_radius,
	}
	for value_name in positive_values:
		var value := positive_values[value_name]
		if not is_finite(value) or value <= 0.0:
			problems.append("%s muss endlich und größer als 0 sein (ist %s)." % [value_name, value])
	var non_negative_values: Dictionary[String, float] = {
		"first_cast_s": first_cast_s,
		"blast_damage": blast_damage,
	}
	for value_name in non_negative_values:
		var value := non_negative_values[value_name]
		if not is_finite(value) or value < 0.0:
			problems.append("%s muss endlich und mindestens 0 sein (ist %s)." % [value_name, value])
	if cooldown_s_by_phase.size() != 3:
		problems.append(
			"cooldown_s_by_phase braucht drei Werte (ist %d)." % cooldown_s_by_phase.size()
		)
	for cooldown_s in cooldown_s_by_phase:
		if not is_finite(cooldown_s) or cooldown_s < 0.0:
			problems.append("cooldown_s_by_phase: jeder Wert mindestens 0 (ist %s)." % cooldown_s)
	return problems
