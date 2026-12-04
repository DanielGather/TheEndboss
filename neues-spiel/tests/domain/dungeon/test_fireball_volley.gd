extends GutTest

# Neu (die Referenz hat keine Tests zu AbilityController.ts): `launchProjectiles` und die
# automatische Zielwahl aus `update`. Alle Projektile eines Schusses entstehen an der Stabspitze, je
# mit eigener Richtung (Grundwinkel plus Versatz des Plans) und eigenem Krit-Wurf
# (`rollFireballDamage` mit `damagePerHit * damageMultiplier`); Durchschlag und Explosion kommen aus
# den effektiven Werten des Schusses.


func _stats(
	plans: Array[AbilityProjectilePlan],
	crit_chance: float = 0.0,
	pierce: int = 0,
	explosion_radius: float = 0.0
) -> EffectiveAbilityStats:
	return EffectiveAbilityStats.create(
		10.0, 500.0, 750.0, 350.0, crit_chance, 2.0, 0.0, plans, pierce, explosion_radius, 0.6
	)


func _plans(offsets: Array[float], multipliers: Array[float]) -> Array[AbilityProjectilePlan]:
	var plans: Array[AbilityProjectilePlan] = []
	for index in offsets.size():
		plans.append(AbilityProjectilePlan.create(offsets[index], multipliers[index]))
	return plans


func test_one_flight_per_plan_from_the_muzzle_with_its_angle_and_speed() -> void:
	var rng := RandomNumberGenerator.new()
	var stats := _stats(_plans([0.0, -30.0, 30.0], [1.0, 1.0, 1.0]))

	var flights := FireballVolley.launch(stats, 0.0, Vector2(50.0, 60.0), rng)

	assert_eq(flights.size(), 3)
	for flight in flights:
		assert_eq(flight.position, Vector2(50.0, 60.0))
		assert_almost_eq(flight.velocity.length(), 350.0, 0.01)
	assert_almost_eq(flights[1].velocity.angle(), deg_to_rad(-30.0), 0.0001)
	assert_almost_eq(flights[2].velocity.angle(), deg_to_rad(30.0), 0.0001)


func test_the_base_angle_turns_every_flight() -> void:
	var rng := RandomNumberGenerator.new()
	var flights := FireballVolley.launch(
		_stats(_plans([0.0, 90.0], [1.0, 1.0])), PI / 2.0, Vector2.ZERO, rng
	)

	assert_almost_eq(flights[0].velocity.angle(), PI / 2.0, 0.0001)
	assert_almost_eq(absf(flights[1].velocity.angle()), PI, 0.0001)


func test_each_flight_rolls_its_own_damage_with_its_multiplier() -> void:
	# Krit-Chance 0,5, ein Wurf je Projektil in der Reihenfolge der Pläne.
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var twin := RandomNumberGenerator.new()
	twin.seed = 3
	var stats := _stats(_plans([0.0, 15.0], [1.0, 0.5]), 0.5)
	var first_crit := twin.randf() < 0.5
	var second_crit := twin.randf() < 0.5

	var flights := FireballVolley.launch(stats, 0.0, Vector2.ZERO, rng)

	assert_eq(flights[0].damage_roll.is_crit, first_crit)
	assert_eq(flights[0].damage_roll.damage, 20.0 if first_crit else 10.0)
	assert_eq(flights[1].damage_roll.is_crit, second_crit)
	assert_eq(flights[1].damage_roll.damage, 10.0 if second_crit else 5.0)
	assert_eq(rng.state, twin.state, "ein Wurf je Projektil")


func test_piercing_and_explosion_come_with_every_flight() -> void:
	var rng := RandomNumberGenerator.new()
	var flights := FireballVolley.launch(
		_stats(_plans([0.0, 10.0], [1.0, 1.0]), 0.0, 2, 80.0), 0.0, Vector2.ZERO, rng
	)

	for flight in flights:
		assert_eq(flight.pierce_hits_remaining, 2)
		assert_eq(flight.explosion_radius, 80.0)
		assert_eq(flight.explosion_damage_multiplier, 0.6)


# Neu (Spiegelbild im Dungeon, 15.11.2026): dieselben Werte mit einem Anteil am Schaden.


func test_with_damage_factor_scales_only_the_damage() -> void:
	var stats := _stats(_plans([0.0, 30.0], [1.0, 1.0]), 0.25, 2, 40.0)

	var half := stats.with_damage_factor(0.5)

	assert_eq(half.damage_per_hit, 5.0)
	assert_eq(stats.damage_per_hit, 10.0, "das Original bleibt")
	assert_eq(half.crit_chance, 0.25)
	assert_eq(half.crit_damage, 2.0)
	assert_eq(half.projectiles.size(), 2)
	assert_eq(half.pierce_hit_limit, 2)
	assert_eq(half.explosion_radius_px, 40.0)
	assert_eq(half.projectile_speed_px, 350.0)
	assert_eq(half.talents, stats.talents)
	# PRD Kettenblitz/Pulsschlag 6, Etappe 9: die Tausch-Runen bleiben dabei.
	assert_same(half.trade_shape, stats.trade_shape)


func test_a_forced_crit_makes_every_flight_of_the_shot_critical() -> void:
	# Blinkfeuer (Schlüsselknoten, 15.11.2026): ohne Krit-Chance trotzdem kritisch, Krit-Schaden 200 %.
	var stats := _stats(_plans([0.0, -30.0], [1.0, 0.5]))

	var flights := FireballVolley.launch(
		stats, 0.0, Vector2.ZERO, RandomNumberGenerator.new(), true
	)

	assert_true(flights[0].damage_roll.is_crit)
	assert_eq(flights[0].damage_roll.damage, 20.0)
	assert_true(flights[1].damage_roll.is_crit)
	assert_eq(flights[1].damage_roll.damage, 10.0)


# PRD Kettenblitz/Pulsschlag 6, Etappe 9: Mit Kalter Präzision macht auch Blinkfeuer nicht kritisch.
func test_with_cold_precision_a_forced_crit_does_not_crit() -> void:
	var stats := _stats(_plans([0.0, -30.0], [1.0, 0.5]))
	stats.trade_shape = TradeShape.new()
	stats.trade_shape.crit_rule = TradeShape.CritRule.NO_CRIT

	var flights := FireballVolley.launch(
		stats, 0.0, Vector2.ZERO, RandomNumberGenerator.new(), true
	)

	assert_false(flights[0].damage_roll.is_crit)
	assert_eq(flights[0].damage_roll.damage, 10.0)
	assert_false(flights[1].damage_roll.is_crit)
