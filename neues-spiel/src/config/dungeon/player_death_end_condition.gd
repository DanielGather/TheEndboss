class_name PlayerDeathEndCondition
extends DungeonEndCondition
## Der Lauf endet nur mit dem Tod der Figur (`playerDeath`): Zeit und Gegner entscheiden nichts.
## Hat keine Werte.


func is_met(_elapsed_seconds: float, _alive_enemy_count: int, _boss_killed: bool = false) -> bool:
	return false


func describe(texts: DungeonInfoUiConfig) -> String:
	return texts.end_endless_text


func validate() -> Array[String]:
	return []
