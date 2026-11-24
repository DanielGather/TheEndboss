class_name ChestConfig
extends Resource
## Die Truhen (PRD_Beute_Fortschrittskette 8): wann ein Elite eine hinterlässt, welche Stufe sie
## hat, die Truhe des Schatz-Goblins, die Truhe im Feld und das Öffnen am Ende. Was darin ist, steht
## je Dungeon in seiner `DungeonLootConfig` (ein Dungeon ohne Truhen-Tabellen hat keine Truhen).
## Stufe und Inhalt werden beim Erscheinen gewürfelt (`ChestRoller`).

@export_group("Drop")
## Aus: Es fallen keine Truhen, auch nicht vom Schatz-Goblin.
@export var enabled: bool = true
## Chance, dass ein Elite eine Truhe hinterlässt (0 bis 1).
@export_range(0.0, 1.0, 0.005) var elite_chest_chance: float = 0.04
## Höchstens so viele Truhen je Lauf von Elites (gezählt werden erschienene; die des Schatz-Goblins
## zählt nicht mit).
@export var max_elite_chests_per_run: int = 3

@export_group("Stufen")
## Gewicht von Bronze beim Würfeln der Stufe (nur relativ zu den anderen beiden).
@export var weight_bronze: float = 70.0
## Gewicht von Silber.
@export var weight_silver: float = 25.0
## Gewicht von Gold.
@export var weight_gold: float = 5.0
## Je Dungeon-Stufe über 1 wandert so viel Gewicht von Bronze zu Gold (Bronze höchstens bis 0).
@export var gold_shift_per_tier: float = 1.0
## Schlüssel des Pech-Ausgleichs für Gold (`pity_rules.tres`); jede erschienene Truhe ist ein
## Versuch.
@export var pity_key: String = "chest_gold"

@export_group("Schatz-Goblin")
## Der erlegte Schatz-Goblin lässt immer eine Truhe fallen: Silber, mit dieser Chance Gold (0 bis
## 1).
@export_range(0.0, 1.0, 0.01) var goblin_gold_chance: float = 0.15

@export_group("Relikte")
## Relikte in Silber- und Gold-Truhen (PRD_Sockel_Praegen 9); `null` = keine.
@export var relics: RelicDropConfig

@export_group("Gold")
## Gold in Truhen (PRD Gold 3.1); `null` = keins.
@export var gold: ChestGoldConfig

@export_group("Darstellung")
## Die Truhe im Feld.
@export var pickup: ChestPickupConfig
## Das Öffnen im Ergebnisfenster.
@export var reveal: ChestRevealConfig


## Prüft sich selbst (Regel 8). Ob es die Regel zu `pity_key` gibt, prüft `DungeonContent`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for chance_name: String in ["elite_chest_chance", "goblin_gold_chance"]:
		problems.append_array(
			ConfigChecks.find_range_problems(chance_name, get(chance_name), 0.0, 1.0)
		)
	if max_elite_chests_per_run < 0:
		problems.append(
			"max_elite_chests_per_run muss mindestens 0 sein (ist %d)." % max_elite_chests_per_run
		)
	for weight_name: String in [
		"weight_bronze", "weight_silver", "weight_gold", "gold_shift_per_tier"
	]:
		problems.append_array(
			ConfigChecks.find_non_negative_problems(weight_name, get(weight_name))
		)
	if weight_bronze + weight_silver + weight_gold <= 0.0:
		problems.append("Mindestens ein Gewicht der Truhen-Stufen muss größer als 0 sein.")
	if pity_key.strip_edges().is_empty():
		problems.append("pity_key darf nicht leer sein.")
	if relics != null:
		for problem in relics.validate():
			problems.append("relics: " + problem)
	if gold != null:
		_append_part_problems(problems, "gold", gold)
	_append_part_problems(problems, "pickup", pickup)
	_append_part_problems(problems, "reveal", reveal)
	return problems


func _append_part_problems(problems: Array[String], part_name: String, part: Resource) -> void:
	if part == null:
		problems.append("%s fehlt." % part_name)
		return
	for problem: String in part.call("validate"):
		problems.append("%s: %s" % [part_name, problem])
