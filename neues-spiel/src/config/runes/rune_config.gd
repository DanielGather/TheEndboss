class_name RuneConfig
extends Resource
## Regeln und Wortlaute für alle Runen (PRD Stäbe/Runen/Passivbaum 5): Stufen, Verschmelzen und
## wie die Rune als Item im Lager heißt.

@export_group("Stufen")
## Höchste Stufe einer Unterstützungs-Rune (mindestens 1). Beispiel: 3.
@export var max_level: int = 3
## So viele gleiche Runen einer Stufe werden beim Verschmelzen eine der nächsten (mindestens 2).
## Beispiel: 3.
@export var runes_per_merge: int = 3

@export_group("Verschmelzen")
## Das Material, das ein Verschmelzen kostet (`ItemDef.id`). Beispiel: "ingot_copper".
@export var merge_cost_item_id: String = "ingot_copper"
## Wie viel davon (mindestens 0). Beispiel: 1.
@export var merge_cost_quantity: int = 1
## Juwelier-EP je Verschmelzen (mindestens 0). Beispiel: 10.
@export var merge_xp_reward: int = 10

@export_group("Lager")
## Wie viele gleiche Runen auf ein Feld im Lager passen (mindestens 1). Beispiel: 99.
@export var stack_max: int = 99
## Name einer Unterstützungs-Rune als Item. Platzhalter: {name}, {level}.
@export var support_item_name_format: String = "{name} (Stufe {level})"
## Name einer Fertigkeits-Rune als Item. Platzhalter: {name}.
@export var skill_item_name_format: String = "Fertigkeits-Rune {name}"


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if max_level < 1:
		problems.append("max_level muss mindestens 1 sein (ist %d)." % max_level)
	if runes_per_merge < 2:
		problems.append("runes_per_merge muss mindestens 2 sein (ist %d)." % runes_per_merge)
	if merge_cost_item_id.is_empty():
		problems.append("merge_cost_item_id fehlt.")
	if merge_cost_quantity < 0 or merge_xp_reward < 0:
		problems.append("merge_cost_quantity und merge_xp_reward dürfen nicht negativ sein.")
	if stack_max < 1:
		problems.append("stack_max muss mindestens 1 sein (ist %d)." % stack_max)
	problems.append_array(
		ConfigChecks.find_template_problems(
			"support_item_name_format", support_item_name_format, ["name", "level"]
		)
	)
	problems.append_array(
		ConfigChecks.find_template_problems(
			"skill_item_name_format", skill_item_name_format, ["name"]
		)
	)
	return problems
