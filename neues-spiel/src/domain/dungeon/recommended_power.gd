class_name RecommendedPower
extends RefCounted
## Die empfohlene Stärke einer Stufe und die Bewertung der Spielerstärke dazu
## (PRD_Dungeon_Skalierung 11.2). Reine Funktionen (Regel 5).

## Wie gut eine Stufe zum Charakter passt (Spieler-Power durch empfohlene Power).
enum Rating {
	## Unter `very_hard_below`.
	VERY_HARD,
	## Unter `hard_below`.
	HARD,
	## Unter `fair_below`.
	FAIR,
	## Darüber.
	EASY,
}


## Die empfohlene Power auf dieser Stufe. `reference` sind die aufgelösten Werte des Referenz-
## Gegners (`DERIVED`; sonst nicht gebraucht).
static func compute(config: RecommendedPowerConfig, reference: ResolvedValues, tier: int) -> float:
	match config.mode:
		RecommendedPowerConfig.Mode.CURVE:
			return config.base * config.curve.evaluate(tier - 1)
		RecommendedPowerConfig.Mode.TABLE:
			return config.table[mini(tier - 1, config.table.size() - 1)]
	var hp_multiplier := reference.scaling.hp.get_tier_multiplier(tier)
	var damage_multiplier := reference.scaling.damage.get_tier_multiplier(tier)
	return config.base * sqrt(hp_multiplier * damage_multiplier)


## Der Gegner, dessen Kurven die Empfehlung bestimmen: der gesetzte, sonst der erste des Pools,
## sonst der erste der ersten festen Welle; leer, wenn der Dungeon keinen nennt.
static func find_reference_enemy_id(
	config: RecommendedPowerConfig, dungeon: DungeonDef, tier: int
) -> String:
	if not config.reference_enemy_id.is_empty():
		return config.reference_enemy_id
	var pool := dungeon.get_enemy_pool(tier)
	if not pool.is_empty():
		return pool[0].enemy_id
	for wave in dungeon.scripted_waves:
		if not wave.spawns.is_empty():
			return wave.spawns[0].enemy_id
	return ""


## Die Bewertung der Spielerstärke zur empfohlenen.
static func rate(
	player_power: float, recommended_power: float, config: RecommendedPowerConfig
) -> Rating:
	var ratio := player_power / recommended_power
	if ratio < config.very_hard_below:
		return Rating.VERY_HARD
	if ratio < config.hard_below:
		return Rating.HARD
	if ratio < config.fair_below:
		return Rating.FAIR
	return Rating.EASY
