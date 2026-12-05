extends GutTest

# Neu (PRD Berufungen und Passivbaum 5.4, Etappe 7): die Regeln der Meisterschaften und wo sie
# wirken, ohne Szene. `CharacterRules` zählt sie je Art in `SpecializationRules`; Leben
# (`PlayerVitals`), Würfe (`SpecializationCasting`), Blink, Geschosse (`FireballFlight`), Flächen
# und Auren lesen sie.

const STATUS_CONFIG_PATH: String = "res://src/config/combat/status_effect_config.tres"
const TOLERANCE: float = 0.0001


func _rules(parts: Array[PassiveRuleDef]) -> CharacterRules:
	return CharacterRules.create(parts)


func _vitals(parts: Array[PassiveRuleDef], max_hp: float = 100.0) -> PlayerVitals:
	var vitals := PlayerVitals.create(max_hp, null, _rules(parts))
	vitals.set_maximums(max_hp, 0.0)
	return vitals


func test_specialization_rules_are_summed_and_kept_apart_from_the_others() -> void:
	var first := HitConditionDamageRule.new()
	first.full_life_damage_percent = 15.0
	var second := HitConditionDamageRule.new()
	second.multi_condition_damage_percent = 15.0

	var rules := _rules([first, second] as Array[PassiveRuleDef])

	var hit := rules.get_specialization().hit
	assert_eq(hit.full_life_damage_percent, 15.0)
	assert_eq(hit.multi_condition_damage_percent, 15.0)
	assert_eq(rules.get_hit_damage_factor(1.0, false), 1.0, "nicht in den übrigen Schadens-Regeln")
	assert_eq(first.multi_condition_damage_percent, 0.0, "die Config bleibt unverändert")


func test_hit_conditions_add_up_per_hit() -> void:
	var rule := HitConditionDamageRule.new()
	rule.full_life_damage_percent = 15.0
	rule.nearby_enemy_damage_percent = 1.0
	rule.nearby_max_percent = 15.0
	rule.conditioned_crit_damage_percent = 15.0
	rule.multi_condition_damage_percent = 15.0

	assert_almost_eq(rule.get_factor(true, 0, false, 0), 1.15, TOLERANCE)
	assert_almost_eq(rule.get_factor(false, 30, false, 0), 1.15, TOLERANCE, "höchstens +15 %")
	assert_almost_eq(rule.get_factor(false, 4, false, 0), 1.04, TOLERANCE)
	assert_almost_eq(rule.get_factor(false, 0, true, 0), 1.0, TOLERANCE, "Krit ohne Zustand")
	assert_almost_eq(rule.get_factor(false, 0, true, 1), 1.15, TOLERANCE)
	assert_almost_eq(rule.get_factor(false, 0, false, 2), 1.15, TOLERANCE)


func test_longer_conditions_and_full_burn_lifesteal() -> void:
	var rule := ConditionSpecializationRule.new()
	rule.duration_bonus_percent = 30.0
	rule.burn_full_lifesteal = true
	var rules := _rules([rule] as Array[PassiveRuleDef])
	var burn := StatusParams.create_burn(4000.0, 10.0, 500.0, 0.1, Color.RED)
	var shock := StatusParams.create_shock(load(STATUS_CONFIG_PATH) as StatusEffectConfig, 10.0)

	rules.boost_status(burn)
	rules.boost_status(shock)

	assert_almost_eq(burn.duration_ms, 5200.0, TOLERANCE)
	assert_eq(burn.lifesteal_coefficient, 1.0)
	assert_almost_eq(shock.duration_factor, 1.3, TOLERANCE)


func test_extra_status_power_for_crits_and_strong_targets() -> void:
	var rule := ConditionSpecializationRule.new()
	rule.crit_status_power_bonus = 0.5
	rule.strong_target_status_power_bonus = 0.25

	assert_eq(rule.get_extra_status_power(false, false), 0.0)
	assert_eq(rule.get_extra_status_power(true, false), 0.5)
	assert_eq(rule.get_extra_status_power(true, true), 0.75)


func test_low_life_takes_less_damage() -> void:
	var rule := LifeSpecializationRule.new()
	rule.low_life_damage_reduction_percent = 20.0
	var vitals := _vitals([rule] as Array[PassiveRuleDef])

	vitals.take_damage(75.0)
	vitals.take_damage(10.0)

	assert_almost_eq(vitals.hp, 17.0, TOLERANCE, "erst 75 voll, dann 10 mit −20 % unter 30 %")


func test_part_of_the_life_counts_as_barrier() -> void:
	var rule := LifeSpecializationRule.new()
	rule.life_as_barrier_percent = 5.0

	var vitals := _vitals([rule] as Array[PassiveRuleDef], 200.0)

	assert_almost_eq(vitals.barrier, 10.0, TOLERANCE)
	assert_almost_eq(vitals.max_barrier, 10.0, TOLERANCE)


func test_regeneration_doubles_after_three_seconds_without_damage() -> void:
	var rule := LifeSpecializationRule.new()
	rule.idle_regen_delay_ms = 3000.0
	rule.idle_regen_factor = 2.0
	var vitals := _vitals([rule] as Array[PassiveRuleDef])
	vitals.take_damage(50.0)

	vitals.regenerate(10.0, 1000.0, true)
	vitals.tick(3000.0)
	vitals.regenerate(10.0, 1000.0, true)

	assert_almost_eq(vitals.hp, 80.0, TOLERANCE, "erst 10, nach 3 s ohne Schaden 20")


func test_received_healing_is_stronger_but_rewards_stay() -> void:
	var rule := LifeSpecializationRule.new()
	rule.healing_received_bonus_percent = 20.0
	var vitals := _vitals([rule] as Array[PassiveRuleDef])
	vitals.take_damage(80.0)

	vitals.heal(10.0, PlayerVitals.SOURCE_LIFESTEAL)
	vitals.heal(10.0, PlayerVitals.SOURCE_REWARD)

	assert_almost_eq(vitals.hp, 42.0, TOLERANCE)


func test_full_life_is_the_cap() -> void:
	var vitals := _vitals([] as Array[PassiveRuleDef])
	assert_true(vitals.is_life_full())
	vitals.take_damage(1.0)
	assert_false(vitals.is_life_full())


func test_every_fifth_cast_is_stronger() -> void:
	var rule := CastSpecializationRule.new()
	rule.every_nth_cast = 5
	rule.nth_cast_damage_percent = 50.0
	var casting := SpecializationCasting.create(rule)
	var factors: Array[float] = []

	for cast in 10:
		factors.append(casting.get_next_damage_factor())
		casting.count_cast()

	assert_eq(factors, [1.0, 1.0, 1.0, 1.0, 1.5, 1.0, 1.0, 1.0, 1.0, 1.5] as Array[float])


func test_crit_chance_grows_until_the_next_crit() -> void:
	var rule := CastSpecializationRule.new()
	rule.crit_chance_per_non_crit = 0.02
	var casting := SpecializationCasting.create(rule)
	var stats := SpellCombatStats.create(10.0, 0.1, 2.0, 0.0)

	casting.note_hit(false)
	casting.note_hit(false)
	var boosted := casting.adapt_combat_stats(stats, true)
	var no_crits := casting.adapt_combat_stats(stats, false)
	casting.note_hit(true)

	assert_almost_eq(boosted.crit_chance, 0.14, TOLERANCE)
	assert_almost_eq(no_crits.crit_chance, 0.1, TOLERANCE, "Krit verboten bleibt verboten")
	assert_eq(casting.get_crit_chance_bonus(), 0.0)


func test_xp_orbs_shorten_the_cooldown_at_most_five_per_second() -> void:
	var rule := CastSpecializationRule.new()
	rule.xp_orb_cooldown_percent = 2.0
	rule.xp_orb_max_per_s = 5
	var casting := SpecializationCasting.create(rule)

	var first := casting.take_orb_reduction_ms(3, 1000.0, 0.0)
	var capped := casting.take_orb_reduction_ms(4, 1000.0, 500.0)
	var next_second := casting.take_orb_reduction_ms(1, 1000.0, 1000.0)

	assert_almost_eq(first, 60.0, TOLERANCE)
	assert_almost_eq(capped, 40.0, TOLERANCE, "nur noch zwei in dieser Sekunde")
	assert_almost_eq(next_second, 20.0, TOLERANCE)


func test_a_miss_refunds_once_per_cast() -> void:
	var rule := CastSpecializationRule.new()
	rule.miss_refund_percent = 30.0
	var casting := SpecializationCasting.create(rule)
	casting.count_cast()

	var first := casting.take_miss_refund_ms(1000.0)
	var second := casting.take_miss_refund_ms(1000.0)
	casting.count_cast()
	var after_next_cast := casting.take_miss_refund_ms(1000.0)

	assert_eq([first, second, after_next_cast], [300.0, 0.0, 300.0])


func test_the_blink_cooldown_is_shorter() -> void:
	var rule := BlinkSpecializationRule.new()
	rule.blink_cooldown_reduction_percent = 20.0
	var config := BlinkConfig.new()
	config.base_cooldown_s = 2.0

	var plain := BlinkAbility.create(config)
	var light := BlinkAbility.create(config, _rules([rule] as Array[PassiveRuleDef]))

	assert_almost_eq(
		light.get_cooldown_duration_ms(0.0), plain.get_cooldown_duration_ms(0.0) * 0.8, TOLERANCE
	)


func _flight(parts: Array[PassiveRuleDef]) -> FireballFlight:
	var flight := FireballFlight.launch(Vector2.ZERO, 0.0, 100.0, DamageRoll.create(100.0, false))
	flight.specialization = _rules(parts).get_specialization()
	return flight


func _candidate(id: String, position: Vector2) -> TargetCandidate:
	return TargetCandidate.create(id, position, 10.0)


func test_the_first_target_of_a_projectile_takes_more() -> void:
	var rule := ProjectileSpecializationRule.new()
	rule.first_target_damage_percent = 20.0
	var flight := _flight([rule] as Array[PassiveRuleDef])
	flight.pierce_hits_remaining = 1
	var crowd: Array[TargetCandidate] = [_candidate("a", Vector2.ZERO)]

	var first := flight.strike_crowd(crowd, 5.0)
	crowd = [_candidate("b", Vector2.ZERO)]
	var second := flight.strike_crowd(crowd, 5.0)

	assert_almost_eq(first.hits[0].amount, 120.0, TOLERANCE)
	assert_almost_eq(second.hits[0].amount, 100.0, TOLERANCE)


func test_a_projectile_grows_after_its_distance() -> void:
	var rule := ProjectileSpecializationRule.new()
	rule.growth_after_px = 300.0
	rule.growth_percent = 30.0
	var flight := _flight([rule] as Array[PassiveRuleDef])

	var before := flight.get_size_growth()
	flight.advance(3.0)

	assert_eq(before, 1.0)
	assert_almost_eq(flight.get_size_growth(), 1.3, TOLERANCE)


func test_the_inner_half_and_the_crowd_of_an_area_take_more() -> void:
	var rule := AreaSpecializationRule.new()
	rule.inner_damage_percent = 15.0
	rule.crowd_threshold = 3
	rule.crowd_damage_percent_per_enemy = 3.0
	rule.crowd_max_percent = 30.0

	assert_almost_eq(rule.get_factor(10.0, 100.0, 1), 1.15, TOLERANCE)
	assert_almost_eq(rule.get_factor(80.0, 100.0, 5), 1.06, TOLERANCE)
	assert_almost_eq(rule.get_factor(80.0, 100.0, 50), 1.3, TOLERANCE)


func test_the_explosion_splash_uses_the_area_rule() -> void:
	var rule := AreaSpecializationRule.new()
	rule.inner_damage_percent = 15.0
	var flight := _flight([rule] as Array[PassiveRuleDef])
	flight.explosion_radius = 100.0
	var crowd: Array[TargetCandidate] = [
		_candidate("struck", Vector2.ZERO),
		_candidate("near", Vector2(20.0, 0.0)),
		_candidate("far", Vector2(80.0, 0.0)),
	]

	var strike := flight.strike_crowd(crowd, 5.0)

	assert_almost_eq(strike.hits[0].amount, 100.0, TOLERANCE, "der Haupttreffer ist keine Fläche")
	assert_almost_eq(strike.hits[1].amount, 115.0, TOLERANCE)
	assert_almost_eq(strike.hits[2].amount, 100.0, TOLERANCE)


func test_auras_tick_faster_and_nothing_else() -> void:
	var effect := AuraTickSpeedEffect.new()
	effect.percent = 10.0
	var tally := AbilityEffectTally.from_effects([effect] as Array[AbilityUpgradeEffect])

	assert_true(effect.applies_to_tags(AbilityTag.Tag.AURA | AbilityTag.Tag.FIRE))
	assert_false(effect.applies_to_tags(AbilityTag.Tag.PROJECTILE | AbilityTag.Tag.FIRE))
	assert_almost_eq(tally.cooldown_multiplier, 1.0 / 1.1, TOLERANCE)
	assert_eq(effect.validate(), [] as Array[String])
