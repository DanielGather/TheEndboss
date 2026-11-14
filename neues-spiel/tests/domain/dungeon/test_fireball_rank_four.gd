extends GutTest

# Neu (PRD Feuerball-Talentbaum 5, Rang 4): Sonnenfeuer (größer, durchdringt alle, langsamer,
# längere Abklingzeit), Splitterglut (Zerfall in Splitter) und Glutsamen (Feuerpfützen) als reine
# Regeln. Basiswerte aus `AbilityStatsFixture`.


func _sunfire() -> SunfireEffect:
	var effect := SunfireEffect.new()
	effect.size_multiplier = 2.5
	effect.speed_multiplier = 0.6
	effect.cooldown_multiplier = 1.5
	return effect


func _shatter() -> ShatterEffect:
	var effect := ShatterEffect.new()
	effect.count = 5
	effect.damage_percent = 35.0
	effect.speed_px = 600.0
	effect.range_px = 220.0
	effect.visual_scale = 0.45
	effect.lifesteal_coefficient = 0.5
	return effect


func _ember_seed() -> EmberSeedEffect:
	var effect := EmberSeedEffect.new()
	effect.puddle = FirePuddleParams.new()
	effect.puddle.duration_ms = 2000.0
	effect.puddle.radius_px = 50.0
	effect.puddle.damage_percent = 20.0
	effect.puddle.tick_ms = 500.0
	effect.puddle.lifesteal_coefficient = 0.1
	effect.puddle.max_puddles = 2
	return effect


func _compute(talent_effects: Array[AbilityUpgradeEffect]) -> EffectiveAbilityStats:
	return AbilityStats.compute(
		AbilityStatsFixture.build_fireball(),
		AbilityStatsFixture.build_baseline_stats(),
		[],
		null,
		talent_effects
	)


func _talents(effects: Array[AbilityUpgradeEffect]) -> FireballTalents:
	return AbilityEffectTally.from_effects(effects).fireball_talents


func _flight_with(talents: FireballTalents) -> FireballFlight:
	var flight := FireballFlight.launch(
		Vector2(100.0, 100.0), 0.0, 500.0, DamageRoll.create(100.0, false)
	)
	flight.talents = talents
	return flight


func test_sunfire_is_bigger_slower_and_comes_less_often() -> void:
	var plain := _compute([])

	var sunfire := _compute([_sunfire()] as Array[AbilityUpgradeEffect])

	assert_almost_eq(sunfire.projectile_speed_px, plain.projectile_speed_px * 0.6, 0.001)
	assert_almost_eq(sunfire.cooldown_ms, plain.cooldown_ms * 1.5, 0.001)
	assert_eq(sunfire.talents.size_multiplier, 2.5)
	assert_true(sunfire.talents.pierces_all)


func test_the_sunfire_cooldown_multiplies_with_a_cooldown_upgrade() -> void:
	var upgrade := CooldownReductionEffect.new()
	upgrade.percent = 20.0
	var plain := _compute([])

	var both := AbilityStats.compute(
		AbilityStatsFixture.build_fireball(),
		AbilityStatsFixture.build_baseline_stats(),
		[upgrade] as Array[AbilityUpgradeEffect],
		null,
		[_sunfire()] as Array[AbilityUpgradeEffect]
	)

	assert_almost_eq(both.cooldown_ms, plain.cooldown_ms * 1.5 * 0.8, 0.001)


func test_every_sunfire_fireball_is_bigger_and_pierces_every_enemy() -> void:
	var stats := _compute([_sunfire()] as Array[AbilityUpgradeEffect])
	var flight := FireballVolley.launch(stats, 0.0, Vector2.ZERO, RandomNumberGenerator.new())[0]
	flight.position = Vector2(100.0, 0.0)
	var candidates: Array[TargetCandidate] = [TargetCandidate.create("1", flight.position, 10.0)]

	var strike := flight.strike_crowd(candidates, 10.0)

	assert_eq(flight.hit_radius_scale, 2.5)
	assert_eq(flight.visual_scale, 2.5)
	assert_false(strike.ends_flight, "durchdringt alle")


func test_a_fireball_shatters_into_shards_around_its_flight_direction() -> void:
	var parent := _flight_with(_talents([_shatter()] as Array[AbilityUpgradeEffect]))

	var shards := FireballShatter.split(parent, 100.0)

	assert_eq(shards.size(), 5)
	assert_almost_eq(shards[0].velocity.angle(), 0.0, 0.0001, "der erste in Flugrichtung")
	assert_almost_eq(shards[1].velocity.angle(), TAU / 5.0, 0.0001)
	for shard in shards:
		assert_eq(shard.position, parent.position)
		assert_almost_eq(shard.velocity.length(), 600.0, 0.001)
		assert_almost_eq(shard.damage_roll.damage, 35.0, 0.0001)
		assert_eq(shard.shard_generation, 1)
		assert_eq(shard.max_range_px, 220.0)
		assert_eq(shard.visual_scale, 0.45)
		assert_eq(shard.lifesteal_coefficient, 0.5)


func test_a_shard_does_not_hit_the_enemy_its_fireball_broke_on() -> void:
	var parent := _flight_with(_talents([_shatter()] as Array[AbilityUpgradeEffect]))
	var struck: Array[TargetCandidate] = [TargetCandidate.create("7", parent.position, 10.0)]
	parent.strike_crowd(struck, 10.0)

	var shard := FireballShatter.split(parent, 100.0)[0]

	assert_null(shard.strike_crowd(struck, 10.0))


func test_a_shard_splits_again_only_with_the_master_card_and_never_turns_back() -> void:
	var talents := _talents([_shatter()] as Array[AbilityUpgradeEffect])
	talents.set_boomerang(60.0, 30.0)
	var shard := FireballShatter.split(_flight_with(talents), 100.0)[0]

	assert_eq(shard.get_shatter_count(), 0)
	assert_false(shard.can_turn_back())
	talents.shard_resplit_count = 2
	assert_eq(shard.get_shatter_count(), 2)
	var grand_shard := FireballShatter.split(shard, 35.0)[0]
	assert_eq(grand_shard.get_shatter_count(), 0, "nur eine weitere Stufe")


func test_without_shatter_a_fireball_does_not_split() -> void:
	assert_eq(FireballShatter.split(_flight_with(null), 100.0).size(), 0)


func test_a_puddle_hits_every_enemy_in_it_once_per_tick_for_its_duration() -> void:
	var field := EmberPuddleField.new()
	field.spawn(Vector2.ZERO, 100.0, _ember_seed().puddle)
	var targets: Array[TargetCandidate] = [
		TargetCandidate.create("in", Vector2(55.0, 0.0), 10.0),
		TargetCandidate.create("out", Vector2(70.0, 0.0), 10.0),
	]

	assert_eq(field.advance(499.0, targets).size(), 0)
	var hits := field.advance(1.0, targets)
	assert_eq(hits.size(), 1)
	assert_eq(hits[0].target_id, "in")
	assert_almost_eq(hits[0].amount, 20.0, 0.0001)
	assert_true(hits[0].is_burn)
	assert_eq(hits[0].lifesteal_coefficient, 0.1)
	assert_eq(field.advance(1500.0, targets).size(), 3, "noch drei Takte bis 2 s")
	assert_eq(field.get_puddles().size(), 0, "vorbei")


func test_over_the_limit_the_oldest_puddle_goes() -> void:
	var field := EmberPuddleField.new()
	var puddle := _ember_seed().puddle

	for index in 3:
		field.spawn(Vector2(index * 100.0, 0.0), 100.0, puddle)

	assert_eq(field.get_puddles().size(), 2)
	assert_eq(field.get_puddles()[0].position, Vector2(100.0, 0.0))


func test_the_effects_check_themselves_and_name_their_values() -> void:
	var texts := UpgradeStrengthTexts.new()
	var broken_shatter := _shatter()
	broken_shatter.count = 0
	var broken_seed := _ember_seed()
	broken_seed.puddle.max_puddles = 0

	assert_eq(_sunfire().validate(), [] as Array[String])
	assert_eq(_shatter().validate(), [] as Array[String])
	assert_eq(_ember_seed().validate(), [] as Array[String])
	assert_false(broken_shatter.validate().is_empty())
	assert_false(broken_seed.validate().is_empty())
	assert_eq(
		_sunfire().describe_strength(texts),
		"×2,5 Größe, durchdringt, −40 % Tempo, ×1,5 Abklingzeit"
	)
	assert_eq(
		_shatter().describe_strength(texts),
		"Zerfällt beim Treffer in 5 Splitter mit je 35 % Schaden"
	)
	assert_eq(_ember_seed().describe_strength(texts), "Pfütze 2 s, Radius 50, 20 % je 0,5 s")
