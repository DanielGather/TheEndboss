class_name ScalingFixture
extends RefCounted
## Test-Hilfe für die Skalierung (PRD_Dungeon_Skalierung): kleine, gültige Kurven und Configs, die
## ein Test gezielt ändert. Die Grundconfig skaliert nichts (alle Kurven `NoScalingCurve`), damit
## jede Abweichung im Test von dem kommt, was der Test einstellt. Die echten Werte prüfen
## `test_enemy_scaling_config.gd` und Verwandte.


static func build_linear(per_step: float, max_multiplier: float = INF) -> LinearScalingCurve:
	var curve := LinearScalingCurve.new()
	curve.per_step = per_step
	curve.max_multiplier = max_multiplier
	return curve


static func build_exponential(factor: float) -> ExponentialScalingCurve:
	var curve := ExponentialScalingCurve.new()
	curve.factor = factor
	return curve


static func build_table(
	values: Array[float],
	beyond: TableScalingCurve.Beyond = TableScalingCurve.Beyond.CLAMP,
	extrapolate_factor: float = 1.0
) -> TableScalingCurve:
	var curve := TableScalingCurve.new()
	curve.values = values
	curve.beyond = beyond
	curve.extrapolate_factor = extrapolate_factor
	return curve


static func build_stat(
	per_tier: ScalingCurve = null, per_minute: ScalingCurve = null
) -> StatScaling:
	var stat_scaling := StatScaling.new()
	stat_scaling.per_tier = per_tier if per_tier != null else NoScalingCurve.new()
	stat_scaling.per_minute = per_minute if per_minute != null else NoScalingCurve.new()
	return stat_scaling


static func build_limits() -> EnemyScalingLimits:
	var limits := EnemyScalingLimits.new()
	limits.move_speed_px_max = 320.0
	limits.attack_cooldown_ms_min = 400.0
	limits.projectile_speed_px_max = 700.0
	limits.laser_telegraph_ms_min = 250.0
	return limits


## Eine Config ohne jede Skalierung und mit den Grenzen der echten Config.
static func build_scaling() -> EnemyScalingConfig:
	var scaling := EnemyScalingConfig.new()
	scaling.hp = build_stat()
	scaling.damage = build_stat()
	scaling.move_speed = build_stat()
	scaling.attack_speed = build_stat()
	scaling.projectile_speed = build_stat()
	scaling.xp_reward = build_stat()
	scaling.limits = build_limits()
	return scaling


static func build_director() -> DirectorConfig:
	var director := DirectorConfig.new()
	director.credits_per_tier = NoScalingCurve.new()
	director.credits_per_minute = NoScalingCurve.new()
	director.spawn_sides = DirectorConfig.Side.TOP
	return director


static func build_elite() -> EliteConfig:
	var elite := EliteConfig.new()
	elite.chance_per_tier = NoScalingCurve.new()
	elite.chance_per_minute = NoScalingCurve.new()
	elite.multipliers = EliteMultipliers.new()
	elite.visual = EliteVisualConfig.new()
	elite.affix_count = [build_affix_count(1, 1, 1)] as Array[EliteAffixCount]
	return elite


static func build_affix_count(from_tier: int, min_count: int, max_count: int) -> EliteAffixCount:
	var affix_count := EliteAffixCount.new()
	affix_count.from_tier = from_tier
	affix_count.min_count = min_count
	affix_count.max_count = max_count
	return affix_count


## Eine Überschreibung der Skalierung: `values` und die Felder, die gelten.
static func build_scaling_override(
	values: EnemyScalingConfig, fields: Array[String]
) -> EnemyScalingOverride:
	var scaling_override := EnemyScalingOverride.new()
	scaling_override.values = values
	scaling_override.overridden_fields = PackedStringArray(fields)
	return scaling_override


## Eine Überschreibung, die nur die Stufen-Kurve des Lebens ersetzt.
static func build_hp_tier_override(curve: ScalingCurve) -> EnemyScalingOverride:
	var values := EnemyScalingConfig.new()
	values.hp = build_stat(curve)
	return build_scaling_override(values, ["hp.per_tier"] as Array[String])


static func build_elite_override(values: EliteConfig, fields: Array[String]) -> EliteOverride:
	var elite_override := EliteOverride.new()
	elite_override.values = values
	elite_override.overridden_fields = PackedStringArray(fields)
	return elite_override


static func build_base_override(hp: float) -> EnemyBaseOverride:
	var base_override := EnemyBaseOverride.new()
	base_override.hp = hp
	base_override.overridden_fields = PackedStringArray(["hp"])
	return base_override


static func build_enemy_override(
	enemy_id: String, base: EnemyBaseOverride = null, scaling: EnemyScalingOverride = null
) -> DungeonEnemyOverride:
	var enemy_override := DungeonEnemyOverride.new()
	enemy_override.enemy_id = enemy_id
	enemy_override.base = base
	enemy_override.scaling = scaling
	return enemy_override


static func build_tier_override(tier: int) -> TierOverrideDef:
	var tier_override := TierOverrideDef.new()
	tier_override.tier = tier
	return tier_override
