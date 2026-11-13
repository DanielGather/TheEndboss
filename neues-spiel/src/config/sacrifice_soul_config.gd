class_name SacrificeSoulConfig
extends Resource
## Die Opferseele des Seelenhirten (PRD Boss3_Seelenhirte, Abschnitt 3.3): Am Arenarand öffnet sich
## ein Portal, dann schwebt eine Seele geradewegs zum Boss. Kommt sie an, heilt er sich und bekommt
## einen Stapel Seelenhunger; der Spieler muss sie vorher töten. Die Optik steht in `SoulLook` und
## `SoulPortalLook`.

@export_group("Ablauf")
## Ist die Opferseele eingeschaltet? Aus: Es kommt keine.
@export var enabled: bool = true
## Wann das erste Portal aufgeht, in Sekunden nach Kampfbeginn.
@export var first_spawn_s: float = 12.0
## Abstand zwischen zwei Portalen in Sekunden, je Phase (1, 2, 3). Solange eine Seele lebt, kommt
## keine neue.
@export var cooldown_s_by_phase: Array[float] = [30.0, 26.0, 24.0]
## Kommen die Seelen in Phase 3 als Paar? Dann öffnet sich nach dem ersten Portal ein zweites
## gegenüber (am ersten an der Arenamitte gespiegelt), auch wenn die erste Seele noch lebt.
@export var pair_in_phase_three: bool = true
## So viele Sekunden nach dem ersten Portal öffnet sich das zweite des Paars.
@export var pair_delay_s: float = 5.0

@export_group("Portal")
## Wie lange das Portal offen ist, bevor die Seele erscheint (Vorwarnung), in Sekunden.
@export var portal_s: float = 1.5
## So weit liegt das Portal mindestens vom Boss entfernt (garantiert die Flugzeit).
@export var min_spawn_distance: float = 800.0
## So oft wird ein zufälliger Punkt am Rand gezogen; passt keiner, nimmt die Seele die Ecke, die am
## weitesten vom Boss entfernt ist.
@export var spawn_attempts: int = 16

@export_group("Seele")
## Grundleben der Seele (ohne Ausrüstung); wächst mit dem Schaden der Figur.
@export var hp: float = 8.0
## Fluggeschwindigkeit in Einheiten pro Sekunde.
@export var speed: float = 80.0
## Radius des Trefferkreises.
@export var hitbox_radius: float = 26.0
## Ab diesem Abstand zum Boss ist die Seele angekommen.
@export var merge_distance: float = 60.0
## Bei Ankunft heilt der Boss so viel Prozent seines maximalen Lebens.
@export var heal_percent_of_max_hp: float = 8.0


## Der Abstand zwischen zwei Portalen in dieser Phase, in Millisekunden.
func get_cooldown_ms(phase: BossPhase.Phase) -> float:
	return cooldown_s_by_phase[phase - 1] * 1000.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var positive_values: Dictionary[String, float] = {
		"hp": hp,
		"speed": speed,
		"hitbox_radius": hitbox_radius,
		"portal_s": portal_s,
	}
	for value_name in positive_values:
		var value := positive_values[value_name]
		if not is_finite(value) or value <= 0.0:
			problems.append("%s muss endlich und größer als 0 sein (ist %s)." % [value_name, value])
	var non_negative_values: Dictionary[String, float] = {
		"first_spawn_s": first_spawn_s,
		"min_spawn_distance": min_spawn_distance,
		"merge_distance": merge_distance,
		"heal_percent_of_max_hp": heal_percent_of_max_hp,
		"pair_delay_s": pair_delay_s,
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
		if not is_finite(cooldown_s) or cooldown_s <= 0.0:
			problems.append("cooldown_s_by_phase: jeder Wert größer als 0 (ist %s)." % cooldown_s)
	if spawn_attempts < 1:
		problems.append("spawn_attempts muss mindestens 1 sein (ist %d)." % spawn_attempts)
	return problems
