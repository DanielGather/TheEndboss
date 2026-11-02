extends GutTest

# Neu (PRD_Dungeon_Skalierung 4): Eine Überschreibung ändert nur ihre gesetzten Felder, Listen
# werden komplett ersetzt, und das Ziel teilt nie eine Resource mit der Überschreibung.


func test_only_the_listed_fields_are_overridden() -> void:
	var target := ScalingFixture.build_elite()
	target.base_chance = 0.02
	target.max_chance = 0.35
	var values := ScalingFixture.build_elite()
	values.base_chance = 0.05
	values.max_chance = 0.99
	var field_override := ScalingFixture.build_elite_override(
		values, ["base_chance"] as Array[String]
	)

	ConfigOverrideMerge.apply(target, field_override)

	assert_eq(target.base_chance, 0.05)
	assert_eq(target.max_chance, 0.35, "max_chance steht nicht in der Liste")


func test_a_path_into_a_resource_changes_only_that_field() -> void:
	var target := ScalingFixture.build_scaling()
	target.hp = ScalingFixture.build_stat(ScalingFixture.build_exponential(1.18))
	var values := ScalingFixture.build_scaling()
	values.hp = ScalingFixture.build_stat(ScalingFixture.build_exponential(1.5))
	var field_override := ScalingFixture.build_scaling_override(
		values, ["hp.per_tier.factor"] as Array[String]
	)

	ConfigOverrideMerge.apply(target, field_override)

	assert_eq((target.hp.per_tier as ExponentialScalingCurve).factor, 1.5)
	assert_true(target.hp.per_tier is ExponentialScalingCurve)


func test_a_path_to_a_resource_replaces_it_completely() -> void:
	var target := ScalingFixture.build_scaling()
	target.hp = ScalingFixture.build_stat(ScalingFixture.build_exponential(1.18))
	var field_override := ScalingFixture.build_hp_tier_override(ScalingFixture.build_linear(0.05))

	ConfigOverrideMerge.apply(target, field_override)

	assert_true(target.hp.per_tier is LinearScalingCurve)
	assert_eq((target.hp.per_tier as LinearScalingCurve).per_step, 0.05)


func test_a_list_is_replaced_not_merged() -> void:
	var target := ScalingFixture.build_elite()
	target.affix_count = (
		[ScalingFixture.build_affix_count(1, 1, 1), ScalingFixture.build_affix_count(10, 1, 2)]
		as Array[EliteAffixCount]
	)
	var values := ScalingFixture.build_elite()
	values.affix_count = [ScalingFixture.build_affix_count(5, 2, 3)] as Array[EliteAffixCount]

	ConfigOverrideMerge.apply(
		target, ScalingFixture.build_elite_override(values, ["affix_count"] as Array[String])
	)

	assert_eq(target.affix_count.size(), 1)
	assert_eq(target.affix_count[0].from_tier, 5)


func test_the_target_does_not_share_a_resource_with_the_override() -> void:
	var target := ScalingFixture.build_scaling()
	var curve := ScalingFixture.build_exponential(1.18)
	var field_override := ScalingFixture.build_hp_tier_override(curve)

	ConfigOverrideMerge.apply(target, field_override)
	(target.hp.per_tier as ExponentialScalingCurve).factor = 9.0

	assert_eq(curve.factor, 1.18, "Die Config der Überschreibung bleibt, wie sie ist")


func test_a_field_the_target_does_not_have_is_skipped() -> void:
	var target := ScalingFixture.build_scaling()
	target.hp = ScalingFixture.build_stat(ScalingFixture.build_linear(0.1))
	var values := ScalingFixture.build_scaling()
	values.hp = ScalingFixture.build_stat(ScalingFixture.build_exponential(2.0))
	var field_override := ScalingFixture.build_scaling_override(
		values, ["hp.per_tier.factor"] as Array[String]
	)

	ConfigOverrideMerge.apply(target, field_override)

	assert_eq(
		(target.hp.per_tier as LinearScalingCurve).per_step, 0.1, "Die Linear-Kurve hat kein factor"
	)


func test_no_override_or_an_override_without_values_changes_nothing() -> void:
	var target := ScalingFixture.build_elite()
	target.base_chance = 0.02

	ConfigOverrideMerge.apply(target, null)
	ConfigOverrideMerge.apply(
		target, ScalingFixture.build_elite_override(null, ["base_chance"] as Array[String])
	)

	assert_eq(target.base_chance, 0.02)


func test_a_base_override_sets_a_number_on_an_enemy() -> void:
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.hp = 10.0

	ConfigOverrideMerge.apply(enemy_def, ScalingFixture.build_base_override(45.0))

	assert_eq(enemy_def.hp, 45.0)
	assert_eq(enemy_def.move_speed_px, 100.0, "andere Werte bleiben")
