class_name GearDropConfig
extends Resource
## Die Ausrüstung, die in einem Dungeon fällt (PRD Item-Affixe 4.5, 4.6 und 4.8): welche Teile, mit
## welchen Tiers je Stufe und wie oft je Quelle. Ein Dungeon hat höchstens eine
## (`DungeonLootConfig.gear`); ohne sie fällt dort keine Ausrüstung. Die Chancen steigen mit der
## Dungeon-Stufe nicht; höhere Stufen geben bessere Tiers.

@export_group("Quelle")
## Tier-Fenster je Dungeon-Stufe und die Stückzahl-Affixe dieses Dungeons. Pflicht.
@export var source: GearSourceDef

@export_group("Teile")
## Die Rüstungs- und Schmuckteile, die hier fallen. Mindestens eines.
@export var pieces: Array[GearPieceWeight] = []

@export_group("Fundchancen")
## Chance je getötetem normalen Gegner in Prozent. Beispiel: 0,02.
@export var normal_chance_percent: float = 0.0
## Chance je getötetem Elite-Gegner in Prozent. Beispiel: 1,5.
@export var elite_chance_percent: float = 0.0
## Chance in Prozent, dass eine Bronze-Truhe Ausrüstung enthält. Beispiel: 35.
@export var bronze_chest_chance_percent: float = 0.0
## So viele Stücke enthält eine Bronze-Truhe dann.
@export var bronze_chest_count: int = 0
## So viele Stücke enthält jede Silber-Truhe.
@export var silver_chest_count: int = 0
## So viele Stücke enthält jede Gold-Truhe.
@export var gold_chest_count: int = 0
## So viele Stücke gibt der erlegte Schatz-Goblin.
@export var goblin_count: int = 0

@export_group("Stäbe")
## So viele von hundert Funden sind ein Stab statt eines Teils. Beispiel: 10.
@export var staff_share_percent: float = 0.0
## Die Stäbe, die hier fallen können. Leer = keine.
@export var staffs: Array[GearStaffDropDef] = []


## Alles, was hier fallen kann: Teile und Stäbe.
func get_item_ids() -> Array[String]:
	var item_ids: Array[String] = []
	for piece in pieces:
		item_ids.append(piece.item_id)
	for staff in staffs:
		item_ids.append(staff.item_id)
	return item_ids


## Die Stäbe, die auf dieser Dungeon-Stufe fallen können.
func get_staffs_for_tier(tier: int) -> Array[GearStaffDropDef]:
	var available: Array[GearStaffDropDef] = []
	for staff in staffs:
		if tier >= staff.from_tier:
			available.append(staff)
	return available


## Prüft sich selbst (Regel 8). Ob es die Items gibt, prüft der `GearContentCheck`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if source == null:
		problems.append("source fehlt.")
	else:
		for problem in source.validate():
			problems.append("source: %s" % problem)
	if pieces.is_empty():
		problems.append("pieces darf nicht leer sein.")
	problems.append_array(_find_list_problems("pieces", pieces))
	problems.append_array(_find_list_problems("staffs", staffs))
	for chance_name: String in [
		"normal_chance_percent",
		"elite_chance_percent",
		"bronze_chest_chance_percent",
		"staff_share_percent"
	]:
		problems.append_array(
			ConfigChecks.find_range_problems(chance_name, float(get(chance_name)), 0.0, 100.0)
		)
	for count_name: String in [
		"bronze_chest_count", "silver_chest_count", "gold_chest_count", "goblin_count"
	]:
		if int(get(count_name)) < 0:
			problems.append("%s darf nicht negativ sein (ist %d)." % [count_name, get(count_name)])
	if not staffs.is_empty() and staff_share_percent <= 0.0:
		problems.append("Mit Stäben muss staff_share_percent über 0 liegen.")
	return problems


func _find_list_problems(list_name: String, entries: Array) -> Array[String]:
	var problems: Array[String] = []
	for entry_index in entries.size():
		var entry: Resource = entries[entry_index]
		if entry == null:
			problems.append("%s[%d] fehlt." % [list_name, entry_index])
			continue
		for problem: String in entry.call("validate"):
			problems.append("%s[%d]: %s" % [list_name, entry_index, problem])
	return problems
