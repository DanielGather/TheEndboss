extends GutTest

# Neu (PRD_Dungeon_Skalierung 4 und Akzeptanzkriterium 2): `DungeonValueResolver.resolve` legt die
# fünf Ebenen (global, Gegnertyp, Dungeon, Dungeon-Gegner, Stufe) in dieser Reihenfolge über die
# globale Config; nur gesetzte Felder werden überschrieben, Listen komplett ersetzt,
# und die Herkunft jedes Felds stimmt. Die Funktion verändert keine Config.

const HP_TIER_PATH: String = "scaling.hp.per_tier"

var _global_scaling: EnemyScalingConfig
var _dungeon: DungeonDef
var _enemy_def: MeleeEnemyDef
var _resolver: DungeonValueResolver


func before_each() -> void:
	_global_scaling = ScalingFixture.build_scaling()
	_global_scaling.hp = ScalingFixture.build_stat(ScalingFixture.build_exponential(1.18))
	_dungeon = DungeonConfigFixture.build_dungeon()
	_enemy_def = EnemyFixture.build_melee("skeleton_melee")
	_resolver = DungeonValueResolver.create(
		_global_scaling,
		ScalingFixture.build_director(),
		ScalingFixture.build_elite(),
		RecommendedPowerConfig.new(),
		OvertimeConfig.new()
	)


func _hp_factor(resolved: ResolvedValues) -> float:
	return (resolved.scaling.hp.per_tier as ExponentialScalingCurve).factor


func _factor_override(factor: float) -> EnemyScalingOverride:
	return ScalingFixture.build_hp_tier_override(ScalingFixture.build_exponential(factor))


func test_without_any_override_everything_is_global() -> void:
	var resolved := _resolver.resolve(_dungeon, _enemy_def, 1)

	assert_eq(_hp_factor(resolved), 1.18)
	assert_eq(resolved.get_origin(HP_TIER_PATH), ResolvedValues.Origin.GLOBAL)
	assert_eq(resolved.enemy_def.hp, _enemy_def.hp)
	assert_eq(resolved.get_origin("base.hp"), ResolvedValues.Origin.GLOBAL)


func test_the_enemy_type_overrides_the_global_value() -> void:
	_enemy_def.scaling = _factor_override(1.12)

	var resolved := _resolver.resolve(_dungeon, _enemy_def, 1)

	assert_eq(_hp_factor(resolved), 1.12)
	assert_eq(resolved.get_origin(HP_TIER_PATH), ResolvedValues.Origin.ENEMY)


func test_the_dungeon_overrides_the_enemy_type() -> void:
	_enemy_def.scaling = _factor_override(1.12)
	_dungeon.scaling = _factor_override(1.14)

	var resolved := _resolver.resolve(_dungeon, _enemy_def, 1)

	assert_eq(_hp_factor(resolved), 1.14)
	assert_eq(resolved.get_origin(HP_TIER_PATH), ResolvedValues.Origin.DUNGEON)


func test_the_dungeon_enemy_overrides_the_dungeon() -> void:
	_dungeon.scaling = _factor_override(1.14)
	_dungeon.enemy_overrides = (
		[ScalingFixture.build_enemy_override("skeleton_melee", null, _factor_override(1.16))]
		as Array[DungeonEnemyOverride]
	)

	var resolved := _resolver.resolve(_dungeon, _enemy_def, 1)

	assert_eq(_hp_factor(resolved), 1.16)
	assert_eq(resolved.get_origin(HP_TIER_PATH), ResolvedValues.Origin.DUNGEON_ENEMY)


func test_the_tier_overrides_everything_below_it() -> void:
	_dungeon.scaling = _factor_override(1.14)
	_dungeon.enemy_overrides = (
		[ScalingFixture.build_enemy_override("skeleton_melee", null, _factor_override(1.16))]
		as Array[DungeonEnemyOverride]
	)
	var tier_override := ScalingFixture.build_tier_override(10)
	tier_override.scaling = _factor_override(1.2)
	_dungeon.tier_overrides = [tier_override] as Array[TierOverrideDef]

	var resolved_tier_10 := _resolver.resolve(_dungeon, _enemy_def, 10)
	var resolved_tier_9 := _resolver.resolve(_dungeon, _enemy_def, 9)

	assert_eq(_hp_factor(resolved_tier_10), 1.2)
	assert_eq(resolved_tier_10.get_origin(HP_TIER_PATH), ResolvedValues.Origin.TIER)
	assert_eq(_hp_factor(resolved_tier_9), 1.16, "Eine andere Stufe sieht die Überschreibung nicht")


func test_an_enemy_override_of_a_tier_comes_after_the_one_of_the_dungeon() -> void:
	_dungeon.enemy_overrides = (
		[ScalingFixture.build_enemy_override("skeleton_melee", null, _factor_override(1.16))]
		as Array[DungeonEnemyOverride]
	)
	var tier_override := ScalingFixture.build_tier_override(5)
	tier_override.enemy_overrides = (
		[ScalingFixture.build_enemy_override("skeleton_melee", null, _factor_override(1.3))]
		as Array[DungeonEnemyOverride]
	)
	_dungeon.tier_overrides = [tier_override] as Array[TierOverrideDef]

	var resolved := _resolver.resolve(_dungeon, _enemy_def, 5)

	assert_eq(_hp_factor(resolved), 1.3)
	assert_eq(resolved.get_origin(HP_TIER_PATH), ResolvedValues.Origin.TIER)


func test_a_dungeon_enemy_override_applies_only_to_that_enemy() -> void:
	_dungeon.enemy_overrides = (
		[ScalingFixture.build_enemy_override("skeleton_melee", null, _factor_override(1.16))]
		as Array[DungeonEnemyOverride]
	)
	var other_enemy := EnemyFixture.build_ranged("goblin_ranged")

	var resolved := _resolver.resolve(_dungeon, other_enemy, 1)

	assert_eq(_hp_factor(resolved), 1.18)
	assert_eq(resolved.get_origin(HP_TIER_PATH), ResolvedValues.Origin.GLOBAL)


func test_base_values_of_a_dungeon_enemy_change_only_that_copy() -> void:
	_dungeon.enemy_overrides = (
		[
			ScalingFixture.build_enemy_override(
				"skeleton_melee", ScalingFixture.build_base_override(45.0)
			)
		]
		as Array[DungeonEnemyOverride]
	)

	var resolved := _resolver.resolve(_dungeon, _enemy_def, 1)

	assert_eq(resolved.enemy_def.hp, 45.0)
	assert_eq(resolved.get_origin("base.hp"), ResolvedValues.Origin.DUNGEON_ENEMY)
	assert_eq(_enemy_def.hp, 10.0, "Der Gegnertyp selbst bleibt unverändert")
	assert_eq(resolved.enemy_def.id, "skeleton_melee")


func test_base_values_of_a_tier_come_after_those_of_the_dungeon() -> void:
	_dungeon.enemy_overrides = (
		[
			ScalingFixture.build_enemy_override(
				"skeleton_melee", ScalingFixture.build_base_override(45.0)
			)
		]
		as Array[DungeonEnemyOverride]
	)
	var tier_override := ScalingFixture.build_tier_override(2)
	tier_override.enemy_overrides = (
		[
			ScalingFixture.build_enemy_override(
				"skeleton_melee", ScalingFixture.build_base_override(60.0)
			)
		]
		as Array[DungeonEnemyOverride]
	)
	_dungeon.tier_overrides = [tier_override] as Array[TierOverrideDef]

	assert_eq(_resolver.resolve(_dungeon, _enemy_def, 1).enemy_def.hp, 45.0)
	var resolved_tier_2 := _resolver.resolve(_dungeon, _enemy_def, 2)
	assert_eq(resolved_tier_2.enemy_def.hp, 60.0)
	assert_eq(resolved_tier_2.get_origin("base.hp"), ResolvedValues.Origin.TIER)


func test_without_an_enemy_the_director_and_elite_values_are_still_resolved() -> void:
	var values := ScalingFixture.build_elite()
	values.base_chance = 0.05
	var tier_override := ScalingFixture.build_tier_override(10)
	tier_override.elite = ScalingFixture.build_elite_override(
		values, ["base_chance"] as Array[String]
	)
	_dungeon.tier_overrides = [tier_override] as Array[TierOverrideDef]

	var resolved := _resolver.resolve(_dungeon, null, 10)

	assert_null(resolved.enemy_def)
	assert_eq(resolved.elite.base_chance, 0.05)
	assert_eq(resolved.get_origin("elite.base_chance"), ResolvedValues.Origin.TIER)
	assert_eq(resolved.elite.max_chance, 0.35, "andere Felder kommen von der Ebene darunter")
	assert_eq(resolved.get_origin("elite.max_chance"), ResolvedValues.Origin.GLOBAL)
	assert_eq(_resolver.resolve(_dungeon, null, 9).elite.base_chance, 0.02)


func test_the_director_of_the_dungeon_overrides_the_global_one() -> void:
	var values := ScalingFixture.build_director()
	values.base_credits_per_sec = 3.0
	var director_override := DirectorOverride.new()
	director_override.values = values
	director_override.overridden_fields = PackedStringArray(["base_credits_per_sec"])
	_dungeon.director = director_override

	var resolved := _resolver.resolve(_dungeon, null, 1)

	assert_eq(resolved.director.base_credits_per_sec, 3.0)
	assert_eq(resolved.get_origin("director.base_credits_per_sec"), ResolvedValues.Origin.DUNGEON)
	assert_eq(resolved.director.tick_ms, 500.0)


func test_a_key_inside_a_curve_keeps_the_rest_of_the_curve() -> void:
	var values := ScalingFixture.build_scaling()
	values.hp = ScalingFixture.build_stat(ScalingFixture.build_exponential(1.3))
	_dungeon.scaling = ScalingFixture.build_scaling_override(
		values, ["hp.per_tier.factor"] as Array[String]
	)
	_global_scaling.hp.per_tier.max_multiplier = 50.0

	var resolved := _resolver.resolve(_dungeon, _enemy_def, 1)

	assert_eq(_hp_factor(resolved), 1.3)
	assert_eq(resolved.scaling.hp.per_tier.max_multiplier, 50.0, "der Rest der Kurve bleibt")


func test_a_whole_list_is_replaced_by_the_level_above() -> void:
	var values := ScalingFixture.build_elite()
	values.affix_count = [ScalingFixture.build_affix_count(1, 3, 3)] as Array[EliteAffixCount]
	var tier_override := ScalingFixture.build_tier_override(4)
	tier_override.elite = ScalingFixture.build_elite_override(
		values, ["affix_count"] as Array[String]
	)
	_dungeon.tier_overrides = [tier_override] as Array[TierOverrideDef]

	var resolved := _resolver.resolve(_dungeon, null, 4)

	assert_eq(resolved.elite.affix_count.size(), 1)
	assert_eq(resolved.elite.affix_count[0].min_count, 3)


func test_the_origin_of_a_key_inside_a_curve_is_found_through_its_ancestor() -> void:
	_dungeon.scaling = _factor_override(1.14)

	var resolved := _resolver.resolve(_dungeon, _enemy_def, 1)

	assert_eq(resolved.get_origin("scaling.hp.per_tier.factor"), ResolvedValues.Origin.DUNGEON)
	assert_eq(resolved.get_origin("scaling.damage.per_tier"), ResolvedValues.Origin.GLOBAL)


func test_a_later_override_of_the_whole_curve_replaces_the_origin_of_a_key_inside() -> void:
	var values := ScalingFixture.build_scaling()
	values.hp = ScalingFixture.build_stat(ScalingFixture.build_exponential(1.3))
	_dungeon.scaling = ScalingFixture.build_scaling_override(
		values, ["hp.per_tier.factor"] as Array[String]
	)
	var tier_override := ScalingFixture.build_tier_override(3)
	tier_override.scaling = _factor_override(1.5)
	_dungeon.tier_overrides = [tier_override] as Array[TierOverrideDef]

	var resolved := _resolver.resolve(_dungeon, _enemy_def, 3)

	assert_eq(resolved.get_origin("scaling.hp.per_tier.factor"), ResolvedValues.Origin.TIER)


func test_resolving_changes_no_config_and_returns_independent_copies() -> void:
	_dungeon.scaling = _factor_override(1.14)
	var dungeon_values_factor := (
		(_dungeon.scaling.values.hp.per_tier as ExponentialScalingCurve).factor
	)

	var first := _resolver.resolve(_dungeon, _enemy_def, 1)
	(first.scaling.hp.per_tier as ExponentialScalingCurve).factor = 9.0
	first.enemy_def.hp = 999.0
	var second := _resolver.resolve(_dungeon, _enemy_def, 1)

	assert_eq(_hp_factor(second), 1.14, "kein Einfluss des ersten Ergebnisses auf das zweite")
	assert_eq((_global_scaling.hp.per_tier as ExponentialScalingCurve).factor, 1.18)
	assert_eq(
		(_dungeon.scaling.values.hp.per_tier as ExponentialScalingCurve).factor,
		dungeon_values_factor
	)
	assert_eq(_enemy_def.hp, 10.0)
	assert_eq(second.enemy_def.hp, 10.0)
