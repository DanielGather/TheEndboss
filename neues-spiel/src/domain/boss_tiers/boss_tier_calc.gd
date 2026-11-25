class_name BossTierCalc
extends RefCounted
## Die Rechnung der Boss-Stufen (PRD Balancing-Leiter 7): was eine Stufe am Kampf ändert, welche
## Zielstärke sie hat und welche Stufen offen sind. Reine Funktionen (Regel 5).


## Die Werte dieser Stufe; außerhalb der Stufen und für einen Boss ohne Stufen (null) neutral.
static func compute_modifiers(
	config: BossTierConfig, tier: int, pool: BossAffixPoolConfig
) -> BossTierModifiers:
	var tier_def := config.get_tier(tier) if config != null else null
	if tier_def == null:
		return BossTierModifiers.neutral()
	return BossTierModifiers.create(
		config.hp_curve.evaluate(tier - 1),
		config.damage_curve.evaluate(tier - 1),
		config.speed_curve.evaluate(tier - 1),
		get_affixes(tier_def, pool)
	)


## Die Affixe einer Stufe (unbekannte IDs fehlen; `GameContent` meldet sie).
static func get_affixes(tier_def: BossTierDef, pool: BossAffixPoolConfig) -> Array[BossAffixDef]:
	var affixes: Array[BossAffixDef] = []
	for affix_id in tier_def.affix_ids:
		var affix := pool.get_affix(affix_id)
		if affix != null:
			affixes.append(affix)
	return affixes


## Die Zielstärke dieser Stufe: Zielstärke von Stufe 1 mal Wurzel aus (Leben-Faktor mal
## Schaden-Faktor) der Kurven (wie die abgeleitete Empfehlung im Dungeon) mal das Gewicht jedes
## Affixes.
static func compute_recommended_power(
	config: BossTierConfig, tier: int, pool: BossAffixPoolConfig
) -> float:
	var power := (
		config.base_recommended_power
		* sqrt(config.hp_curve.evaluate(tier - 1) * config.damage_curve.evaluate(tier - 1))
	)
	var tier_def := config.get_tier(tier)
	if tier_def == null:
		return power
	for affix in get_affixes(tier_def, pool):
		power *= affix.power_weight
	return power


## Die höchste wählbare Stufe: eine über der höchsten geschafften, höchstens die letzte.
static func get_highest_unlocked_tier(config: BossTierConfig, highest_cleared_tier: int) -> int:
	return clampi(highest_cleared_tier + 1, 1, config.get_tier_count())
