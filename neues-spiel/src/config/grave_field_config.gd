class_name GraveFieldConfig
extends Resource
## Das Grabfeld des Seelenhirten (PRD Boss3_Seelenhirte, Abschnitt 3.2): eine Bodenzone unter der
## Figur, erst Warnung ohne Schaden, dann aktiv. Sie zwingt die Figur in Bewegung und macht den
## Platz enger. Die Optik steht in der `GraveFieldLook` der `SoulShepherdVisualConfig`.

@export_group("Ablauf")
## Ist das Grabfeld eingeschaltet? Aus: Es erscheint keine Zone.
@export var enabled: bool = true
## Abstand zwischen zwei Zonen in Sekunden, je Phase (Phase 1, 2, 3). Die erste Zone kommt nach dem
## Abstand der Phase 1.
@export var cooldown_s_by_phase: Array[float] = [7.0, 6.0, 5.0]
## Höchstens so viele Zonen gleichzeitig; wartet eine neue, kommt sie, sobald eine verschwindet.
@export var max_zones: int = 5
## Abstand zwischen zwei Zonen während der Seelenernte, in Sekunden (statt des Takts der Phase).
@export var cooldown_s_in_harvest: float = 4.0
## Kommt keine neue Zone, solange die Figur im Knochengefängnis sitzt (sonst wäre ihr Treffer
## unvermeidbar)? Die Uhr steht dann.
@export var pauses_while_player_caged: bool = true

@export_group("Zone")
## Radius der Zone (Treffer, wenn sich Zone und Figur berühren).
@export var radius: float = 110.0
## Dauer der Warnung ohne Schaden, in Sekunden.
@export var warning_s: float = 1.2
## Wie lange die Zone danach aktiv ist, in Sekunden. Höchstens ein Treffer je Zone.
@export var active_s: float = 4.0
## Grundschaden eines Treffers (ohne Ausrüstung); wächst mit dem Leben der Figur.
@export var damage: float = 15.0


## Der Abstand zwischen zwei Zonen in dieser Phase, in Millisekunden.
func get_cooldown_ms(phase: BossPhase.Phase) -> float:
	return cooldown_s_by_phase[phase - 1] * 1000.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var positive_values: Dictionary[String, float] = {
		"radius": radius,
		"warning_s": warning_s,
		"active_s": active_s,
		"cooldown_s_in_harvest": cooldown_s_in_harvest,
	}
	for value_name in positive_values:
		var value := positive_values[value_name]
		if not is_finite(value) or value <= 0.0:
			problems.append("%s muss endlich und größer als 0 sein (ist %s)." % [value_name, value])
	if not is_finite(damage) or damage < 0.0:
		problems.append("damage muss endlich und mindestens 0 sein (ist %s)." % damage)
	if cooldown_s_by_phase.size() != 3:
		problems.append(
			"cooldown_s_by_phase braucht drei Werte (ist %d)." % cooldown_s_by_phase.size()
		)
	for cooldown_s in cooldown_s_by_phase:
		if not is_finite(cooldown_s) or cooldown_s <= 0.0:
			problems.append("cooldown_s_by_phase: jeder Wert größer als 0 (ist %s)." % cooldown_s)
	if max_zones < 1:
		problems.append("max_zones muss mindestens 1 sein (ist %d)." % max_zones)
	return problems
