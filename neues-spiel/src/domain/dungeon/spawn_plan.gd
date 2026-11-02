class_name SpawnPlan
extends RefCounted
## Was der Director in einem Schritt kaufen will (`SpawnPlan` in PRD_Dungeon_Skalierung 7.3): die
## gekauften Packs in der Reihenfolge des Kaufs und die Summe ihrer Credits. Der Plan entscheidet
## nur (Regel 5); gespawnt wird er von der Welt.

## Die gekauften Packs.
var groups: Array[SpawnGroup] = []
## Die Credits aller Packs zusammen.
var spent_credits: float = 0.0


## Hängt ein Pack an.
func add(group: SpawnGroup) -> void:
	groups.append(group)
	spent_credits += group.cost


## Hängt alle Packs eines anderen Plans an.
func add_all(other_plan: SpawnPlan) -> void:
	for group in other_plan.groups:
		add(group)


## Wie viele Exemplare der Plan insgesamt enthält.
func get_total_count() -> int:
	var total := 0
	for group in groups:
		total += group.count
	return total


## Wie viele Exemplare dieses Gegners der Plan enthält.
func get_count_of(enemy_id: String) -> int:
	var total := 0
	for group in groups:
		if group.enemy_id == enemy_id:
			total += group.count
	return total
