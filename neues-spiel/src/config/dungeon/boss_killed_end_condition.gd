class_name BossKilledEndCondition
extends DungeonEndCondition
## Der Lauf endet, wenn der Boss des Dungeons besiegt ist (`bossKilled` in
## PRD_Dungeon_Skalierung 10). Setzt `DungeonDef.boss` voraus. Hat keine Werte.


func is_met(_elapsed_seconds: float, _alive_enemy_count: int, boss_killed: bool = false) -> bool:
	return boss_killed


func describe(texts: DungeonInfoUiConfig) -> String:
	return texts.end_boss_text


func validate() -> Array[String]:
	return []
