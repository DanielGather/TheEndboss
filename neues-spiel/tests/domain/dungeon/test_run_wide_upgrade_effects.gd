extends GutTest

# Neu (PRD Fähigkeiten-Upgrades 4.3 und 6): Effekte, die mehr als den Feuerball betreffen. Mehr
# Schaden gilt für jede Fähigkeit, "Weite Flammen" vergrößert nur Flächen und Auren (Tag-Filter),
# "Magnetismus" den Aufsammelradius und "Glutherz" die Regeneration.

const TOLERANCE: float = 0.0001

var _stats: AbilityCharacterStats


func before_each() -> void:
	_stats = AbilityStatsFixture.build_baseline_stats()


func _damage(percent: float) -> DamageBonusEffect:
	var effect := DamageBonusEffect.new()
	effect.percent = percent
	return effect


func _area(percent: float) -> AreaBonusEffect:
	var effect := AreaBonusEffect.new()
	effect.percent = percent
	return effect


func _effects(list: Array[AbilityUpgradeEffect]) -> Array[AbilityUpgradeEffect]:
	return list


# Mehr Schaden gilt für jede Fähigkeit


func test_a_damage_bonus_raises_the_damage_of_the_firewave_the_cloak_and_the_meteors() -> void:
	var effects := _effects([_damage(15.0), _damage(15.0)])

	var wave := FirewaveStats.compute(FirewaveConfig.new(), _stats, effects)
	var wave_plain := FirewaveStats.compute(FirewaveConfig.new(), _stats, _effects([]))
	var cloak := FlameCloakStats.compute(FlameCloakConfig.new(), _stats, effects)
	var cloak_plain := FlameCloakStats.compute(FlameCloakConfig.new(), _stats, _effects([]))
	var meteor := MeteorShowerStats.compute(MeteorShowerConfig.new(), _stats, effects)
	var meteor_plain := MeteorShowerStats.compute(MeteorShowerConfig.new(), _stats, _effects([]))

	assert_almost_eq(wave.damage_per_pulse, wave_plain.damage_per_pulse * 1.3, TOLERANCE)
	assert_almost_eq(cloak.damage_per_tick, cloak_plain.damage_per_tick * 1.3, TOLERANCE)
	assert_almost_eq(meteor.damage_per_strike, meteor_plain.damage_per_strike * 1.3, TOLERANCE)


# Weite Flammen


func test_an_area_bonus_widens_the_radius_of_areas_and_auras_once_as_a_sum() -> void:
	var effects := _effects([_area(20.0), _area(20.0)])

	var wave := FirewaveStats.compute(FirewaveConfig.new(), _stats, effects)
	var cloak := FlameCloakStats.compute(FlameCloakConfig.new(), _stats, effects)
	var meteor := MeteorShowerStats.compute(MeteorShowerConfig.new(), _stats, effects)

	assert_almost_eq(wave.radius_px, FirewaveConfig.new().radius_px * 1.4, TOLERANCE)
	assert_almost_eq(cloak.radius_px, FlameCloakConfig.new().radius_px * 1.4, TOLERANCE)
	assert_almost_eq(meteor.radius_px, MeteorShowerConfig.new().radius_px * 1.4, TOLERANCE)


func test_the_area_bonus_adds_to_the_radius_boost_of_the_cloak_instead_of_multiplying() -> void:
	var cloak_boost := FlameCloakRadiusBoostEffect.new()
	cloak_boost.percent = 15.0

	var cloak := FlameCloakStats.compute(
		FlameCloakConfig.new(), _stats, _effects([_area(20.0), cloak_boost])
	)

	assert_almost_eq(cloak.radius_px, FlameCloakConfig.new().radius_px * 1.35, TOLERANCE)


func test_the_area_bonus_does_not_apply_to_an_ability_without_area_or_aura() -> void:
	var projectile_tags: int = AbilityTag.Tag.PROJECTILE | AbilityTag.Tag.FIRE
	var area_tags: int = AbilityTag.Tag.AREA | AbilityTag.Tag.FIRE
	var area_bonus := _area(20.0)

	assert_false(area_bonus.applies_to_tags(projectile_tags))
	assert_true(area_bonus.applies_to_tags(area_tags))
	assert_true(area_bonus.applies_to_tags(AbilityStats.ALL_TAGS), "ohne Filter des Aufrufers")


func test_selecting_effects_leaves_out_an_area_bonus_for_the_fireball() -> void:
	var option := AbilityStatsFixture.build_option(
		"wide_flames", AbilityUpgradeOption.Scope.ANY, _area(20.0)
	)
	var chosen: Array[String] = ["wide_flames"]
	var options: Array[AbilityUpgradeOption] = [option]
	var fireball_tags: int = AbilityTag.Tag.PROJECTILE | AbilityTag.Tag.FIRE
	var cloak_tags: int = AbilityTag.Tag.AURA | AbilityTag.Tag.AREA | AbilityTag.Tag.FIRE

	var for_fireball := AbilityStats.select_applicable_upgrade_effects(
		DungeonAbility.Id.FIREBALL, chosen, options, fireball_tags
	)
	var for_cloak := AbilityStats.select_applicable_upgrade_effects(
		DungeonAbility.Id.FLAME_CLOAK, chosen, options, cloak_tags
	)

	assert_eq(for_fireball.size(), 0)
	assert_eq(for_cloak.size(), 1)


func test_an_area_effect_without_a_tag_is_invalid() -> void:
	var effect := _area(20.0)
	effect.affected_tags = 0

	assert_string_contains(" ".join(effect.validate()), "affected_tags")


# Magnetismus und Glutherz


func test_pickup_radius_bonuses_add_up_in_the_tally() -> void:
	var magnet := PickupRadiusEffect.new()
	magnet.percent = 30.0

	var tally := AbilityEffectTally.from_effects(_effects([magnet, magnet, magnet]))

	assert_almost_eq(tally.pickup_radius_bonus_percent, 90.0, TOLERANCE)


func test_regen_bonuses_add_up_in_the_tally() -> void:
	var ember := RegenBonusEffect.new()
	ember.amount_per_s = 0.2

	var tally := AbilityEffectTally.from_effects(_effects([ember, ember]))

	assert_almost_eq(tally.hp_regen_bonus, 0.4, TOLERANCE)


func test_the_orb_field_collects_from_further_away_with_a_bigger_pickup_radius() -> void:
	var config := DungeonConfigFixture.build_config().exp_orb
	config.motion.landing_spread_px = 0.0  # der Orb bleibt, wo er hinfällt
	var field := ExpOrbField.new()
	field.spawn(Vector2(config.pickup_radius_px * 1.5, 0.0), 5, config, RandomNumberGenerator.new())
	var plain_xp := 0
	var boosted_xp := 0

	for step in 60:
		plain_xp += field.advance(16.0, Vector2.ZERO, config, 1.0)
	var boosted_field := ExpOrbField.new()
	boosted_field.spawn(
		Vector2(config.pickup_radius_px * 1.5, 0.0), 5, config, RandomNumberGenerator.new()
	)
	for step in 60:
		boosted_xp += boosted_field.advance(16.0, Vector2.ZERO, config, 2.0)

	assert_eq(plain_xp, 0, "der Orb liegt ausserhalb des normalen Radius")
	assert_eq(boosted_xp, 5)


func test_the_new_effects_describe_their_strength_with_their_numbers() -> void:
	var texts := UpgradeStrengthTexts.new()
	var magnet := PickupRadiusEffect.new()
	magnet.percent = 30.0
	var ember := RegenBonusEffect.new()
	ember.amount_per_s = 0.2

	assert_eq(_area(20.0).describe_strength(texts), "+20 % AOE-Radius")
	assert_eq(magnet.describe_strength(texts), "+30 % Aufsammelradius")
	assert_eq(ember.describe_strength(texts), "+0,2 Leben/s")


func test_the_new_effects_are_stat_boosts_and_invalid_values_are_rejected() -> void:
	var ember := RegenBonusEffect.new()

	assert_eq(_area(20.0).get_kind(), UpgradeKind.Kind.STAT_BOOST)
	assert_string_contains(" ".join(ember.validate()), "amount_per_s")
	assert_string_contains(" ".join(PickupRadiusEffect.new().validate()), "percent")


func test_the_effect_of_each_stack_reaches_the_ability_stats() -> void:
	var staged := AbilityStatsFixture.build_option(
		"staged", AbilityUpgradeOption.Scope.ANY, _damage(10.0)
	)
	staged.later_stack_effects = [_damage(30.0)] as Array[AbilityUpgradeEffect]
	var chosen: Array[String] = ["staged", "staged"]
	var options: Array[AbilityUpgradeOption] = [staged]

	var effects := AbilityStats.select_applicable_upgrade_effects(
		DungeonAbility.Id.FIREWAVE, chosen, options
	)
	var wave := FirewaveStats.compute(FirewaveConfig.new(), _stats, effects)
	var plain := FirewaveStats.compute(FirewaveConfig.new(), _stats, _effects([]))

	assert_almost_eq(wave.damage_per_pulse, plain.damage_per_pulse * 1.4, TOLERANCE)


func test_move_speed_bonuses_add_up_in_the_tally() -> void:
	var first := MoveSpeedBonusEffect.new()
	first.percent = 5.0
	var second := MoveSpeedBonusEffect.new()
	second.percent = 20.0

	var tally := AbilityEffectTally.from_effects([first, second] as Array[AbilityUpgradeEffect])

	assert_eq(tally.move_speed_bonus_percent, 25.0)


func test_crit_bonuses_add_up_in_the_tally() -> void:
	var chance := CritChanceBonusEffect.new()
	chance.percent = 3.0
	var more_chance := CritChanceBonusEffect.new()
	more_chance.percent = 5.0
	var damage := CritDamageBonusEffect.new()
	damage.percent = 15.0
	var more_damage := CritDamageBonusEffect.new()
	more_damage.percent = 25.0

	var tally := AbilityEffectTally.from_effects(
		[chance, more_chance, damage, more_damage] as Array[AbilityUpgradeEffect]
	)

	assert_eq(tally.crit_chance_bonus_percent, 8.0)
	assert_eq(tally.crit_damage_bonus_percent, 40.0)


func test_crit_bonuses_raise_the_ability_stats_in_percentage_points() -> void:
	var base := AbilityCharacterStats.create(10.0, 0.05, 2.0, 0.1, 0.02, 10.0)

	var boosted := base.with_run_bonuses(_crit_tally(10.0, 25.0))

	assert_almost_eq(boosted.crit_chance, 0.15, 0.0001)
	assert_almost_eq(boosted.crit_damage, 2.25, 0.0001)
	assert_eq(boosted.attack_damage, 10.0)
	assert_eq(boosted.cooldown_reduction, 0.1)
	assert_eq(base.crit_chance, 0.05, "das Original bleibt")


func test_the_crit_chance_never_exceeds_one_hundred_percent() -> void:
	var base := AbilityCharacterStats.create(10.0, 0.95, 2.0, 0.0, 0.0, 10.0)

	assert_eq(base.with_run_bonuses(_crit_tally(10.0, 0.0)).crit_chance, 1.0)


func _crit_tally(chance_percent: float, damage_percent: float) -> AbilityEffectTally:
	var tally := AbilityEffectTally.new()
	tally.add_crit_chance_bonus(chance_percent)
	tally.add_crit_damage_bonus(damage_percent)
	return tally
