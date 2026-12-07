class_name ReforgeConfig
extends Resource
## Das Umschmieden in der Schmiede (PRD Item-Umschmieden 4): Neu würfeln der Affixe eines Rüstungs-
## oder Schmuckstücks mit einer Essenz und Barren. Das Tier-Fenster jeder Essenz steht an ihrer
## `EssenceDef`; die Herkunfts-Grenze folgt aus der `GearSourceDef` der Herkunft des Stücks.

@export_group("Neu würfeln")
## So viele Barren kostet ein Wurf, dazu eine Essenz (PRD 4.3: 2). Mindestens 0.
@export var reroll_ingot_count: int = 2
## Welche Barren ein Wurf je Herkunft des Stücks kostet. Jede Herkunft, die Ausrüstung mit Affixen
## gibt, braucht einen Eintrag (prüft `ReforgeContentCheck`).
@export var origin_ingots: Array[ReforgeOriginIngotDef] = []
## Wie viel seltener im Fenster der Essenz das bessere Tier ist als das schlechtere (über 0,
## höchstens 1). Mit 0,5 fallen zwei Tiers im Verhältnis 2 : 1 (PRD 4.2).
@export var better_tier_weight_factor: float = 0.5

@export_group("Sockel hinzufügen")
## Item-ID des Materials, das ein neuer Sockel kostet (PRD 5.1: Geisteressenz).
@export var socket_item_id: String = "spirit_essence"
## Was der erste, zweite, … Sockel kostet (PRD 5.1: 1, 2, 4, 8). So viele Einträge wie
## `SocketConfig.max_sockets` (prüft `ReforgeContentCheck`), jeder mindestens 1.
@export var socket_costs: Array[int] = [1, 2, 4, 8]

@export_group("Qualität neu würfeln")
## Item-ID des Materials, das ein Qualitäts-Wurf kostet (PRD 5.2: Knochenstaub).
@export var quality_item_id: String = "bone_dust"
## So viel davon kostet ein Wurf (PRD 5.2: 3). Mindestens 1.
@export var quality_cost: int = 3
## Ab dieser Qualität fragt die Werkbank vor dem Wurf nach, weil die neue schlechter sein kann
## (PRD 5.2: ab Meisterwerk).
@export var quality_confirm_from: ItemQuality.Tier = ItemQuality.Tier.MASTERWORK

@export_group("Verderben")
## Verderben eines Stücks mit Schwarzglut (PRD 6): Kosten, die fünf Ausgänge, ihre Texte. Pflicht.
@export var corruption: ItemCorruptionConfig

@export_group("Werkbank")
## Die Schritte der Werkbank in der Reihenfolge, in der die Schmiede sie zeigt.
@export var actions: Array[ReforgeActionDef] = []


## Item-ID der Barren für ein Stück dieser Herkunft, oder "" (Herkunft ohne Eintrag).
func get_ingot_item_id(origin_id: String) -> String:
	for origin_ingot in origin_ingots:
		if origin_ingot != null and origin_ingot.origin_id == origin_id:
			return origin_ingot.ingot_item_id
	return ""


## Der Schritt mit dieser ID, oder `null`.
func get_action(action_id: StringName) -> ReforgeActionDef:
	for action in actions:
		if action != null and action.id == action_id:
			return action
	return null


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Ob Barren und Herkünfte existieren, prüft
## `ReforgeContentCheck`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if reroll_ingot_count < 0:
		problems.append("reroll_ingot_count darf nicht negativ sein (ist %d)." % reroll_ingot_count)
	if better_tier_weight_factor <= 0.0 or better_tier_weight_factor > 1.0:
		problems.append(
			(
				"better_tier_weight_factor muss über 0 und höchstens 1 liegen (ist %s)."
				% better_tier_weight_factor
			)
		)
	if socket_item_id.strip_edges().is_empty():
		problems.append("socket_item_id darf nicht leer sein.")
	for cost_index in socket_costs.size():
		if socket_costs[cost_index] < 1:
			problems.append(
				(
					"socket_costs[%d] muss mindestens 1 sein (ist %d)."
					% [cost_index, socket_costs[cost_index]]
				)
			)
	if quality_item_id.strip_edges().is_empty():
		problems.append("quality_item_id darf nicht leer sein.")
	if quality_cost < 1:
		problems.append("quality_cost muss mindestens 1 sein (ist %d)." % quality_cost)
	if corruption == null:
		problems.append("corruption fehlt.")
	else:
		for problem in corruption.validate():
			problems.append("corruption: %s" % problem)
	var seen_origins: Array[String] = []
	for ingot_index in origin_ingots.size():
		var origin_ingot := origin_ingots[ingot_index]
		if origin_ingot == null:
			problems.append("origin_ingots[%d] fehlt." % ingot_index)
			continue
		for problem in origin_ingot.validate():
			problems.append("origin_ingots[%d]: %s" % [ingot_index, problem])
		if seen_origins.has(origin_ingot.origin_id):
			problems.append('origin_ingots: "%s" kommt doppelt vor.' % origin_ingot.origin_id)
		seen_origins.append(origin_ingot.origin_id)
	var seen_actions: Array[StringName] = []
	for action_index in actions.size():
		var action := actions[action_index]
		if action == null:
			problems.append("actions[%d] fehlt." % action_index)
			continue
		for problem in action.validate():
			problems.append("actions[%d]: %s" % [action_index, problem])
		if seen_actions.has(action.id):
			problems.append('actions: "%s" kommt doppelt vor.' % action.id)
		seen_actions.append(action.id)
	return problems
