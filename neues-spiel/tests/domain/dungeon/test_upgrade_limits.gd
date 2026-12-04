extends GutTest

# Neu (PRD_Dungeon_Skalierung 12 und Akzeptanzkriterium 25): Der Abklingzeit-Effekt stapelt
# multiplikativ oder additiv, und die Grenzen (`UpgradeLimits`) halten Abklingzeit und zusätzliche
# Projektile in allen Fähigkeiten in Schach. `maxStacks` ist
# `AbilityUpgradeOption.max_picks_per_run` und wird in `LevelUpChoices` geprüft (eigene Tests dort).

const TOLERANCE: float = 0.0001

var _limits: UpgradeLimits


func before_each() -> void:
	_limits = UpgradeLimits.new()


func _cooldown_effect(
	percent: float,
	stacking: CooldownReductionEffect.Stacking = CooldownReductionEffect.Stacking.MULTIPLICATIVE
) -> CooldownReductionEffect:
	var effect := CooldownReductionEffect.new()
	effect.percent = percent
	effect.stacking = stacking
	return effect


func _effects(effect: AbilityUpgradeEffect, stacks: int) -> Array[AbilityUpgradeEffect]:
	var effects: Array[AbilityUpgradeEffect] = []
	for _stack in stacks:
		effects.append(effect)
	return effects


func test_multiplicative_stacks_multiply_the_remaining_time() -> void:
	var tally := AbilityEffectTally.from_effects(_effects(_cooldown_effect(50.0), 2))

	assert_almost_eq(tally.cooldown_multiplier, 0.25, TOLERANCE)


func test_additive_stacks_add_their_percent() -> void:
	var additive := _cooldown_effect(20.0, CooldownReductionEffect.Stacking.ADDITIVE)

	var tally := AbilityEffectTally.from_effects(_effects(additive, 2))

	assert_almost_eq(tally.cooldown_multiplier, 0.6, TOLERANCE)


func test_additive_stacks_never_go_below_zero() -> void:
	var additive := _cooldown_effect(60.0, CooldownReductionEffect.Stacking.ADDITIVE)

	assert_eq(AbilityEffectTally.from_effects(_effects(additive, 3)).cooldown_multiplier, 0.0)


func test_both_kinds_together_multiply() -> void:
	var effects: Array[AbilityUpgradeEffect] = [
		_cooldown_effect(50.0), _cooldown_effect(20.0, CooldownReductionEffect.Stacking.ADDITIVE)
	]

	assert_almost_eq(AbilityEffectTally.from_effects(effects).cooldown_multiplier, 0.4, TOLERANCE)


func test_the_cooldown_never_falls_below_the_minimum_multiplier() -> void:
	var tally := AbilityEffectTally.from_effects(_effects(_cooldown_effect(20.0), 30), _limits)

	assert_eq(tally.cooldown_multiplier, 0.25, "0,8 hoch 30 wäre fast 0")


func test_without_limits_the_cooldown_has_no_floor() -> void:
	var tally := AbilityEffectTally.from_effects(_effects(_cooldown_effect(20.0), 30))

	assert_lt(tally.cooldown_multiplier, 0.25)


func test_a_cooldown_above_the_minimum_is_untouched() -> void:
	var tally := AbilityEffectTally.from_effects(_effects(_cooldown_effect(20.0), 2), _limits)

	assert_almost_eq(tally.cooldown_multiplier, 0.64, TOLERANCE)


func test_additional_projectiles_are_no_longer_capped() -> void:
	# PRD Barriere/Schwarzglut/Verderben 6.3 (Daniel): Die Höchstzahl (vorher 8) entfällt.
	var projectiles := AdditionalProjectilesEffect.new()
	projectiles.count = 3
	projectiles.angle_offset_deg = 10.0
	projectiles.damage_multiplier = 1.0

	var with_limits := AbilityEffectTally.from_effects(_effects(projectiles, 5), _limits)
	var without_limits := AbilityEffectTally.from_effects(_effects(projectiles, 5))

	assert_eq(with_limits.extra_projectile_count, 15)
	assert_eq(without_limits.extra_projectile_count, 15)


func test_the_limits_reach_the_stats_of_every_ability() -> void:
	var content := SaveFixture.load_content()
	var stats := AbilityCharacterStats.from_final_stats(
		CharacterStats.compute_final_stats([], {}, content), content.character_config
	)
	var effects := _effects(_cooldown_effect(50.0), 6)
	var abilities := content.dungeon.abilities

	var fireball_free := AbilityStats.compute(abilities.fireball, stats, effects)
	var fireball_limited := AbilityStats.compute(abilities.fireball, stats, effects, _limits)
	assert_almost_eq(
		fireball_limited.cooldown_ms, fireball_free.cooldown_ms * 0.25 / pow(0.5, 6.0), 0.01
	)

	var wave_limited := FirewaveStats.compute(abilities.firewave, stats, effects, _limits)
	var wave_free := FirewaveStats.compute(abilities.firewave, stats, effects)
	assert_gt(wave_limited.cooldown_ms, wave_free.cooldown_ms)
	var cloak_limited := FlameCloakStats.compute(abilities.flame_cloak, stats, effects, _limits)
	var cloak_free := FlameCloakStats.compute(abilities.flame_cloak, stats, effects)
	assert_gt(cloak_limited.tick_interval_ms, cloak_free.tick_interval_ms)
	var meteor_limited := MeteorShowerStats.compute(
		abilities.meteor_shower, stats, effects, _limits
	)
	var meteor_free := MeteorShowerStats.compute(abilities.meteor_shower, stats, effects)
	assert_gt(meteor_limited.spawn_interval_ms, meteor_free.spawn_interval_ms)


func test_the_limits_check_their_values() -> void:
	assert_eq(_limits.validate(), [] as Array[String])
	_limits.min_cooldown_multiplier = 0.0
	var problems := " ".join(_limits.validate())

	assert_string_contains(problems, "min_cooldown_multiplier")
	_limits.min_cooldown_multiplier = 1.5
	assert_false(_limits.validate().is_empty())


func test_the_dungeon_config_needs_limits_and_the_real_ones_are_the_values_of_the_prd() -> void:
	var config := DungeonConfigFixture.build_config()
	config.upgrade_limits = null
	assert_string_contains(" ".join(config.validate()), "upgrade_limits fehlt")

	var real := load("res://src/config/dungeon/dungeon_config.tres") as DungeonConfig
	assert_eq(real.upgrade_limits.min_cooldown_multiplier, 0.25)
	# PRD Barriere/Schwarzglut/Verderben 6.3 (Daniel): Die Zahl zusätzlicher Geschosse hat keine
	# Grenze mehr.
	assert_false("max_additional_projectiles" in real.upgrade_limits)


func test_the_effect_defaults_to_multiplicative_stacking_and_validates() -> void:
	var effect := _cooldown_effect(5.0)

	assert_eq(effect.stacking, CooldownReductionEffect.Stacking.MULTIPLICATIVE)
	assert_eq(effect.validate(), [] as Array[String])


func _is_cooldown_option(candidate: AbilityUpgradeOption) -> bool:
	return candidate.effect is CooldownReductionEffect


func test_the_real_cooldown_option_cannot_shorten_the_cooldown_beyond_the_limit() -> void:
	var content := SaveFixture.load_content()
	var options := content.dungeon.abilities.upgrades.filter(_is_cooldown_option)
	var option := options[0] as AbilityUpgradeOption
	var stacks := _effects(option.effect, 100)

	var tally := AbilityEffectTally.from_effects(
		stacks, content.dungeon.dungeon_config.upgrade_limits
	)

	assert_eq(tally.cooldown_multiplier, 0.25)
