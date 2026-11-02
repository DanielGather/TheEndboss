class_name EnemyInfo
extends RefCounted
## Ein Gegner im Pool eines Dungeons für die Info-Box: der Gegner und die Zeit, ab der er
## vorkommt. Nur während des Bauens von `DungeonInfoBuilder` verändert.

## Der Gegner.
var enemy: EnemyDef
## Ab welcher Laufzeit er vorkommt, in Sekunden (0 = von Anfang an).
var available_from_sec: float


static func create(info_enemy: EnemyDef, from_sec: float) -> EnemyInfo:
	var info := EnemyInfo.new()
	info.enemy = info_enemy
	info.available_from_sec = from_sec
	return info
