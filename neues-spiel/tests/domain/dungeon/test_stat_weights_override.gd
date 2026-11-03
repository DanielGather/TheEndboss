extends GutTest

# Neu: Die Gewichtung der Ausrüstung im Dungeon (`DungeonStatWeights`) lässt sich wie die anderen
# Werte pro Dungeon (Ebene 3) und pro Stufe (Ebene 5) überschreiben; eine spätere Ebene schlägt eine
# frühere, nur gesetzte Felder zählen, die globale Config bleibt unverändert.

const LIFESTEAL_PATH: String = "stat_weights.lifesteal"

var _global_weights: DungeonStatWeights
var _dungeon: DungeonDef
var _resolver: DungeonValueResolver


func before_each() -> void:
	_global_weights = DungeonStatWeights.new()
	_global_weights.lifesteal = 0.5
	_global_weights.move_speed = 0.5
	_dungeon = DungeonConfigFixture.build_dungeon()
	_resolver = DungeonValueResolver.create(
		ScalingFixture.build_scaling(),
		ScalingFixture.build_director(),
		ScalingFixture.build_elite(),
		RecommendedPowerConfig.new(),
		OvertimeConfig.new(),
		_global_weights
	)


func _build_override(field_name: String, weight: float) -> StatWeightsOverride:
	var weights := DungeonStatWeights.new()
	weights.set(field_name, weight)
	var weights_override := StatWeightsOverride.new()
	weights_override.values = weights
	weights_override.overridden_fields = PackedStringArray([field_name])
	return weights_override


func test_without_override_the_global_weights_apply() -> void:
	var resolved := _resolver.resolve(_dungeon, null, 1)

	assert_eq(resolved.stat_weights.lifesteal, 0.5)
	assert_eq(resolved.get_origin(LIFESTEAL_PATH), ResolvedValues.Origin.GLOBAL)


func test_the_dungeon_overrides_only_its_own_field() -> void:
	_dungeon.stat_weights = _build_override("lifesteal", 0.0)

	var resolved := _resolver.resolve(_dungeon, null, 1)

	assert_eq(resolved.stat_weights.lifesteal, 0.0)
	assert_eq(resolved.stat_weights.move_speed, 0.5, "nicht gesetzte Felder bleiben global")
	assert_eq(resolved.get_origin(LIFESTEAL_PATH), ResolvedValues.Origin.DUNGEON)


func test_the_tier_overrides_the_dungeon() -> void:
	_dungeon.stat_weights = _build_override("lifesteal", 0.0)
	var tier_override := TierOverrideDef.new()
	tier_override.tier = 3
	tier_override.stat_weights = _build_override("lifesteal", 1.0)
	_dungeon.tier_overrides = [tier_override]

	assert_eq(_resolver.resolve(_dungeon, null, 2).stat_weights.lifesteal, 0.0)
	var resolved_tier_3 := _resolver.resolve(_dungeon, null, 3)
	assert_eq(resolved_tier_3.stat_weights.lifesteal, 1.0)
	assert_eq(resolved_tier_3.get_origin(LIFESTEAL_PATH), ResolvedValues.Origin.TIER)


func test_resolving_does_not_change_the_global_weights() -> void:
	_dungeon.stat_weights = _build_override("lifesteal", 0.0)

	_resolver.resolve(_dungeon, null, 1)

	assert_eq(_global_weights.lifesteal, 0.5)


func test_an_invalid_weight_in_an_override_is_reported() -> void:
	_dungeon.stat_weights = _build_override("lifesteal", 2.0)

	var problems := _dungeon.validate()

	assert_true(problems.any(func(problem: String) -> bool: return problem.contains("LIFESTEAL")))


func test_dungeon_stats_use_the_weights_of_the_dungeon_and_tier() -> void:
	var game_content: GameContent = load("res://src/config/game_content.tres")
	var dungeon := game_content.dungeon.get_first_dungeon().duplicate_deep()
	var full_stats := CharacterStats.compute_final_stats([], {}, game_content)
	var global_stats := DungeonStatCalc.compute_dungeon_stats(full_stats, game_content)

	var same_stats := DungeonStatCalc.compute_dungeon_stats(full_stats, game_content, dungeon, 1)

	assert_eq(same_stats.lifesteal.total, global_stats.lifesteal.total)
