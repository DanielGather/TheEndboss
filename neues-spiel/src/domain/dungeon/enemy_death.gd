class_name EnemyDeath
extends RefCounted
## Ein Gegner ist gestorben (`EnemyDeathEvent` in EnemyController.ts in TheIdle): wo, und welcher
## (EXP und mögliche Drops stehen in seiner Config; gewürfelt wird erst im Lauf, `EnemyDrops`).
## Nach `create` nie verändert.

## Wo er starb (Mitte seiner Hitbox).
var position: Vector2
## Seine Config (EXP, Drops, Farbe des Todes-Puffs).
var enemy_def: EnemyDef


static func create(death_position: Vector2, dead_enemy_def: EnemyDef) -> EnemyDeath:
	var death := EnemyDeath.new()
	death.position = death_position
	death.enemy_def = dead_enemy_def
	return death
