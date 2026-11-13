class_name ShieldBearerConfig
extends Resource
## Der Schildträger des Seelenhirten (PRD Boss3_Seelenhirte, Abschnitt 3.6): Ein Ritter erscheint
## am Rand, stellt sich auf die Linie zwischen Boss und Figur vor den Boss und fängt dort
## Feuerbälle ab. Er macht Kontaktschaden nach der gemeinsamen Regel der Arena. Die Optik steht in
## der `ShieldBearerLook` der `SoulShepherdVisualConfig`.

@export_group("Ablauf")
## Ist der Schildträger eingeschaltet? Aus: Es kommt keiner.
@export var enabled: bool = true
## Abstand zwischen zwei Rufen in Sekunden, je Phase (1, 2, 3); 0 = in dieser Phase keiner. Stehen
## schon so viele, wie `max_alive_by_phase` erlaubt, fällt der Ruf aus.
@export var cooldown_s_by_phase: Array[float] = [0.0, 35.0, 30.0]
## Höchstens so viele Schildträger gleichzeitig, je Phase (1, 2, 3).
@export var max_alive_by_phase: Array[int] = [0, 1, 2]
## Wann der erste kommt, in Sekunden nach Beginn der ersten Phase, in der er verfügbar ist.
@export var first_spawn_s: float = 5.0

@export_group("Erscheinen")
## Wie lange der Bodenkreis am Rand glüht, bevor der Ritter erscheint (Vorwarnung), in Sekunden.
@export var spawn_warning_s: float = 1.0
## So weit liegt der Bodenkreis mindestens von der Figur entfernt.
@export var min_spawn_distance_from_player: float = 300.0
## So oft wird ein zufälliger Punkt am Rand gezogen; passt keiner, nimmt er die Ecke, die am
## weitesten von der Figur entfernt ist.
@export var spawn_attempts: int = 16

@export_group("Ritter")
## Grundleben (ohne Ausrüstung); wächst mit dem Schaden der Figur.
@export var hp: float = 10.0
## Lauftempo in Einheiten pro Sekunde.
@export var speed: float = 150.0
## Radius des Trefferkreises (Feuerball und Kontakt).
@export var hitbox_radius: float = 30.0
## So weit vor dem Boss steht er auf der Linie zur Figur (Wachpunkt).
@export var guard_distance_from_boss: float = 130.0
## Stehen mehrere, stehen sie quer zur Linie nebeneinander, mit diesem Abstand ihrer Mitten.
@export var guard_spacing: float = 64.0


## Kommt der Schildträger in dieser Phase?
func is_available_in(phase: BossPhase.Phase) -> bool:
	return cooldown_s_by_phase[phase - 1] > 0.0 and max_alive_by_phase[phase - 1] > 0


## Der Abstand zwischen zwei Rufen in dieser Phase, in Millisekunden.
func get_cooldown_ms(phase: BossPhase.Phase) -> float:
	return cooldown_s_by_phase[phase - 1] * 1000.0


## Höchstens so viele gleichzeitig in dieser Phase.
func get_max_alive(phase: BossPhase.Phase) -> int:
	return max_alive_by_phase[phase - 1]


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var positive_values: Dictionary[String, float] = {
		"spawn_warning_s": spawn_warning_s,
		"hp": hp,
		"speed": speed,
		"hitbox_radius": hitbox_radius,
	}
	for value_name in positive_values:
		var value := positive_values[value_name]
		if not is_finite(value) or value <= 0.0:
			problems.append("%s muss endlich und größer als 0 sein (ist %s)." % [value_name, value])
	var non_negative_values: Dictionary[String, float] = {
		"first_spawn_s": first_spawn_s,
		"min_spawn_distance_from_player": min_spawn_distance_from_player,
		"guard_distance_from_boss": guard_distance_from_boss,
		"guard_spacing": guard_spacing,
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
	if max_alive_by_phase.size() != 3:
		problems.append(
			"max_alive_by_phase braucht drei Werte (ist %d)." % max_alive_by_phase.size()
		)
	for max_alive in max_alive_by_phase:
		if max_alive < 0:
			problems.append("max_alive_by_phase: jeder Wert mindestens 0 (ist %d)." % max_alive)
	if spawn_attempts < 1:
		problems.append("spawn_attempts muss mindestens 1 sein (ist %d)." % spawn_attempts)
	return problems
