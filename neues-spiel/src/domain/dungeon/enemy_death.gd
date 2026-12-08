class_name EnemyDeath
extends RefCounted
## Ein Gegner ist gestorben (`EnemyDeathEvent` in EnemyController.ts in TheIdle): wo, und welcher
## (EXP und mögliche Drops stehen in seiner Config; gewürfelt wird erst im Lauf, `EnemyDrops`).
## Nach `create` nie verändert.

## Wo er starb (Mitte seiner Hitbox).
var position: Vector2
## Seine Nummer als Text (wie `TargetCandidate.id`); leer, wo sie niemand braucht.
var enemy_id: String = ""
## Seine Config (EXP, Drops, Farbe des Todes-Puffs).
var enemy_def: EnemyDef
## Die Gegner, die der Tod abspaltet (Affix "Teilend"); leer bei einem normalen Gegner.
var splits: Array[SplitSpawn]
## War der Gegner ein Elite? (Der Ton beim Tod ist ein anderer.)
var is_elite: bool
## Die Fähigkeit, deren Treffer ihn tötete (`AbilityHit.source_ability_id`); leer = nicht
## zuordenbar, zählt dann für keinen Talentbaum (PRD Feuerball-Talentbaum 4.1).
var source_ability_id: StringName = &""
## War er beim Tod geschockt (oder tötete ihn ein Blitz), und wie viel Schaden machte der Treffer,
## der ihn tötete (Runenwort Gewitterzelle)?
var was_shocked: bool = false
## War er beim Tod eingefroren (Meilensteine, PRD Karten, Builds und Entwicklungen 10.5)?
var was_frozen: bool = false
var last_hit_damage: float = 0.0


static func create(
	death_position: Vector2,
	dead_enemy_def: EnemyDef,
	death_splits: Array[SplitSpawn] = [],
	was_elite: bool = false
) -> EnemyDeath:
	var death := EnemyDeath.new()
	death.position = death_position
	death.enemy_def = dead_enemy_def
	death.splits = death_splits
	death.is_elite = was_elite
	return death
