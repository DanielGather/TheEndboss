class_name EnemyDeath
extends RefCounted
## Ein Gegner ist gestorben (`EnemyDeathEvent` in EnemyController.ts in TheIdle): wo, und welcher
## (EXP und mögliche Drops stehen in seiner Config; gewürfelt wird erst im Lauf, `EnemyDrops`).
## Nach `create` nie verändert.

## Wo er starb (Mitte seiner Hitbox).
var position: Vector2
## Seine Config (EXP, Drops, Farbe des Todes-Puffs).
var enemy_def: EnemyDef
## Die Gegner, die der Tod abspaltet (Affix "Teilend"); leer bei einem normalen Gegner.
var splits: Array[SplitSpawn]


static func create(
	death_position: Vector2, dead_enemy_def: EnemyDef, death_splits: Array[SplitSpawn] = []
) -> EnemyDeath:
	var death := EnemyDeath.new()
	death.position = death_position
	death.enemy_def = dead_enemy_def
	death.splits = death_splits
	return death
