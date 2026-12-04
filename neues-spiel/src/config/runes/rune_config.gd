class_name RuneConfig
extends Resource
## Regeln und Wortlaute für alle Runen (PRD Stäbe/Runen/Passivbaum 5): Stufen, Verschmelzen und
## wie die Rune als Item im Lager heißt.

@export_group("Stufen")
## Höchste Stufe, die Runen durch Verschmelzen, als Beute und beim Händler erreichen (mindestens 1).
## Beispiel: 3.
@export var max_level: int = 3
## Höchste Stufe einer Rune als Item (PRD Barriere/Schwarzglut/Verderben 6.3): darüber nur durch
## Überladen beim Verderben (mindestens `max_level`). Beispiel: 4.
@export var max_item_level: int = 4
## Höchste Stufe, auf der eine Unterstützungs-Rune wirkt (mindestens `max_item_level`): Für so
## viele Stufen hat jede Rune Werte. Zuschläge (Stab Lehrmeister) stapeln frei; was darüber
## hinausgeht, wirkt auf dieser Stufe. Beispiel: 6.
@export var max_effective_level: int = 6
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
## Name einer verderbten Rune als Item (PRD Barriere/Schwarzglut/Verderben 6.6). Platzhalter:
## {name}, {level}.
@export var corrupted_item_name_format: String = "Verderbte Rune: {name} (Stufe {level})"


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if max_level < 1:
		problems.append("max_level muss mindestens 1 sein (ist %d)." % max_level)
	if max_item_level < max_level:
		problems.append("max_item_level muss mindestens max_level sein (ist %d)." % max_item_level)
	if max_effective_level < max_item_level:
		problems.append(
			(
				"max_effective_level muss mindestens max_item_level sein (ist %d)."
				% max_effective_level
			)
		)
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
	problems.append_array(
		ConfigChecks.find_template_problems(
			"corrupted_item_name_format", corrupted_item_name_format, ["name", "level"]
		)
	)
	return problems
