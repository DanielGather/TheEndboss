class_name DungeonValueResolver
extends RefCounted
## Löst die Werte eines Dungeons auf (`resolveDungeonValues` in PRD_Dungeon_Skalierung 4): Von der
## globalen Config aus werden fünf Ebenen darübergelegt, jede ändert nur ihre gesetzten Felder
## (`ConfigOverrideMerge`), eine spätere schlägt eine frühere:
##
## 1. global (die Configs des Resolvers), 2. Gegnertyp (`EnemyDef.scaling`), 3. Dungeon
## (`DungeonDef.scaling`, `director`, `elite`), 4. Dungeon-Gegner (`DungeonDef.enemy_overrides`),
## 5. Stufe (`DungeonDef.tier_overrides`, darin zuerst die Ebenen des Dungeons, dann die Gegner der
## Stufe). Basiswerte (`EnemyBaseOverride`) kennen nur die Ebenen 4 und 5.
##
## Die Funktion ist rein (Regel 5): Weder die globalen Configs noch die des Dungeons werden
## verändert, jedes Ergebnis ist eine eigene Kopie. Der Lauf berechnet es beim Start einmal und
## merkt es sich, nicht pro Frame.

var _global_scaling: EnemyScalingConfig
var _global_director: DirectorConfig
var _global_elite: EliteConfig
var _global_power: RecommendedPowerConfig
var _global_overtime: OvertimeConfig
var _global_stat_weights: DungeonStatWeights


## Ein Resolver über die globalen Configs (Ebene 1). Ohne `global_stat_weights` gelten die
## Standardgewichte.
static func create(
	global_scaling: EnemyScalingConfig,
	global_director: DirectorConfig,
	global_elite: EliteConfig,
	global_power: RecommendedPowerConfig,
	global_overtime: OvertimeConfig,
	global_stat_weights: DungeonStatWeights = null
) -> DungeonValueResolver:
	var resolver := DungeonValueResolver.new()
	resolver._global_scaling = global_scaling
	resolver._global_director = global_director
	resolver._global_elite = global_elite
	resolver._global_power = global_power
	resolver._global_overtime = global_overtime
	resolver._global_stat_weights = global_stat_weights
	if resolver._global_stat_weights == null:
		resolver._global_stat_weights = DungeonStatWeights.new()
	return resolver


## Die Werte für diesen Dungeon und diese Stufe; mit `enemy_def` (ein Gegner des Inhalts, `null` =
## keiner) auch dessen Skalierung und Basiswerte.
func resolve(dungeon: DungeonDef, enemy_def: EnemyDef, tier: int) -> ResolvedValues:
	var resolved := ResolvedValues.new()
	resolved.scaling = _global_scaling.duplicate_deep()
	resolved.director = _global_director.duplicate_deep()
	resolved.elite = _global_elite.duplicate_deep()
	resolved.recommended_power = _global_power.duplicate_deep()
	resolved.overtime = _global_overtime.duplicate_deep()
	resolved.stat_weights = _global_stat_weights.duplicate_deep()

	var enemy_id := ""
	if enemy_def != null:
		enemy_id = enemy_def.id
		resolved.enemy_def = enemy_def.duplicate() as EnemyDef
		_layer(
			resolved,
			ResolvedValues.SCALING_PREFIX,
			resolved.scaling,
			enemy_def.scaling,
			ResolvedValues.Origin.ENEMY
		)

	_layer(
		resolved,
		ResolvedValues.SCALING_PREFIX,
		resolved.scaling,
		dungeon.scaling,
		ResolvedValues.Origin.DUNGEON
	)
	_layer(
		resolved,
		ResolvedValues.DIRECTOR_PREFIX,
		resolved.director,
		dungeon.director,
		ResolvedValues.Origin.DUNGEON
	)
	_layer(
		resolved,
		ResolvedValues.ELITE_PREFIX,
		resolved.elite,
		dungeon.elite,
		ResolvedValues.Origin.DUNGEON
	)
	_layer(
		resolved,
		ResolvedValues.POWER_PREFIX,
		resolved.recommended_power,
		dungeon.power,
		ResolvedValues.Origin.DUNGEON
	)
	_layer(
		resolved,
		ResolvedValues.OVERTIME_PREFIX,
		resolved.overtime,
		dungeon.overtime,
		ResolvedValues.Origin.DUNGEON
	)
	_layer(
		resolved,
		ResolvedValues.STAT_WEIGHTS_PREFIX,
		resolved.stat_weights,
		dungeon.stat_weights,
		ResolvedValues.Origin.DUNGEON
	)
	_layer_enemy(
		resolved, dungeon.find_enemy_override(enemy_id), ResolvedValues.Origin.DUNGEON_ENEMY
	)

	var tier_override := dungeon.find_tier_override(tier)
	if tier_override != null:
		_layer(
			resolved,
			ResolvedValues.SCALING_PREFIX,
			resolved.scaling,
			tier_override.scaling,
			ResolvedValues.Origin.TIER
		)
		_layer(
			resolved,
			ResolvedValues.DIRECTOR_PREFIX,
			resolved.director,
			tier_override.director,
			ResolvedValues.Origin.TIER
		)
		_layer(
			resolved,
			ResolvedValues.ELITE_PREFIX,
			resolved.elite,
			tier_override.elite,
			ResolvedValues.Origin.TIER
		)
		_layer(
			resolved,
			ResolvedValues.POWER_PREFIX,
			resolved.recommended_power,
			tier_override.power,
			ResolvedValues.Origin.TIER
		)
		_layer(
			resolved,
			ResolvedValues.STAT_WEIGHTS_PREFIX,
			resolved.stat_weights,
			tier_override.stat_weights,
			ResolvedValues.Origin.TIER
		)
		_layer_enemy(
			resolved, tier_override.find_enemy_override(enemy_id), ResolvedValues.Origin.TIER
		)
	_apply_endless_rules(resolved, dungeon)
	return resolved


## Endlos-Dungeons (nur der Tod beendet den Lauf) werden automatisch immer schwieriger: Die
## Skalierung über die Zeit gilt wie global eingestellt, auch wenn ein Override sie abschaltet, und
## die Druckphase ist an. Beides lässt sich in den globalen Configs ausschalten.
func _apply_endless_rules(resolved: ResolvedValues, dungeon: DungeonDef) -> void:
	if not dungeon.is_endless():
		return
	if _global_scaling.time_scaling_always_in_endless:
		for stat_name: String in [
			"hp", "damage", "move_speed", "attack_speed", "projectile_speed", "xp_reward"
		]:
			var global_stat: StatScaling = _global_scaling.get(stat_name)
			var stat: StatScaling = resolved.scaling.get(stat_name)
			stat.per_minute = global_stat.per_minute.duplicate_deep()
			resolved.record(
				"%s.%s.per_minute" % [ResolvedValues.SCALING_PREFIX, stat_name],
				ResolvedValues.Origin.GLOBAL
			)
	if _global_overtime.enabled_in_endless_dungeons:
		resolved.overtime.enabled = true
		resolved.record(
			"%s.enabled" % ResolvedValues.OVERTIME_PREFIX, ResolvedValues.Origin.DUNGEON
		)


## Eine Ebene eines Gegner-Eintrags: erst die Basiswerte, dann die Skalierung.
func _layer_enemy(
	resolved: ResolvedValues, enemy_override: DungeonEnemyOverride, origin: ResolvedValues.Origin
) -> void:
	if enemy_override == null:
		return
	if resolved.enemy_def != null:
		_layer(
			resolved, ResolvedValues.BASE_PREFIX, resolved.enemy_def, enemy_override.base, origin
		)
	_layer(
		resolved, ResolvedValues.SCALING_PREFIX, resolved.scaling, enemy_override.scaling, origin
	)


## Legt eine Überschreibung auf das Ziel und merkt die Herkunft jedes ihrer Felder.
func _layer(
	resolved: ResolvedValues,
	prefix: String,
	target: Object,
	field_override: ConfigOverride,
	origin: ResolvedValues.Origin
) -> void:
	if field_override == null:
		return
	ConfigOverrideMerge.apply(target, field_override)
	for field_path in field_override.overridden_fields:
		resolved.record("%s.%s" % [prefix, field_path], origin)
