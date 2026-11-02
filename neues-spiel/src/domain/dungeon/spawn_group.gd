class_name SpawnGroup
extends RefCounted
## Ein Pack, das der Director gekauft hat (PRD_Dungeon_Skalierung 7.3): `count` Exemplare eines
## Gegners, die zusammen an einem Punkt am Rand einer Seite erscheinen. Nach `create` nie verändert.

## Welcher Gegner (`EnemyDef.id`).
var enemy_id: String
## Wie viele Exemplare (mindestens 1).
var count: int
## Wie viele davon Elites sind (die ersten `elite_count`; 0 bis `count`).
var elite_count: int
## Die Credits, die das Pack gekostet hat (Elites kosten mehr).
var cost: float
## An welcher Seite der Welt es erscheint.
var side: DirectorConfig.Side
## Wo entlang der Kante (0 bis 1).
var along_roll: float


static func create(
	group_enemy_id: String,
	group_count: int,
	group_cost: float,
	group_side: DirectorConfig.Side,
	group_along_roll: float,
	group_elite_count: int = 0
) -> SpawnGroup:
	assert(group_count >= 1, "Ein Pack hat mindestens ein Exemplar: %d" % group_count)
	var group := SpawnGroup.new()
	group.enemy_id = group_enemy_id
	group.count = group_count
	group.cost = group_cost
	group.elite_count = group_elite_count
	group.side = group_side
	group.along_roll = group_along_roll
	return group
