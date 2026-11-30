class_name PreparedEnemy
extends RefCounted
## Ein Gegner, bereit zum Spawnen (PRD_Dungeon_Skalierung 6 und 8): seine Config mit den Werten
## dieser Laufzeit und, bei einem Elite, seine Affixe. Ein Elite würfelt seine Affixe zuerst, weil
## deren Faktoren in die Werte eingehen. Reine Funktion (Regel 5); der Zufall kommt als Parameter.
## Nach `build` nie verändert.

## Die Config mit den skalierten Werten.
var enemy_def: EnemyDef
## Was einen Elite ausmacht; `null` bei einem normalen Gegner.
var elite: EliteInfo = null


static func build(
	enemy_scaling: RunEnemyScaling,
	content: DungeonContent,
	tier: int,
	enemy_id: String,
	is_elite: bool,
	elapsed_seconds: float,
	elite_rng: RandomNumberGenerator
) -> PreparedEnemy:
	var prepared := PreparedEnemy.new()
	is_elite = is_elite and content.get_enemy(enemy_id).can_become_elite()
	var affixes: Array[AffixDef] = []
	if is_elite:
		affixes = EliteRoll.roll_affixes(
			enemy_scaling.get_elite(), content.affixes, content.get_enemy(enemy_id), tier, elite_rng
		)
		prepared.elite = EliteInfo.create(
			affixes,
			enemy_scaling.get_elite(),
			enemy_scaling.get_multipliers(enemy_id, elapsed_seconds, true, affixes).damage
		)
	prepared.enemy_def = enemy_scaling.scale(enemy_id, elapsed_seconds, is_elite, affixes)
	return prepared
