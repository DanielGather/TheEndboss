class_name PlayerDeathEndCondition
extends DungeonEndCondition
## Der Lauf endet nur mit dem Tod der Figur (`playerDeath`): Zeit und Gegner entscheiden nichts.
## Hat keine Werte.


func is_met(_elapsed_seconds: float, _alive_enemy_count: int) -> bool:
	return false


func validate() -> Array[String]:
	return []
