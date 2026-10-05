extends GutTest

# Zu `randomBetween` und `getWarlockProjectileRotation` (warlock.behavior.ts, warlock.visuals.ts,
# TheIdle) gibt es in der Referenz keinen Test; alle Tests sind neu, die Erwartung von Hand
# gerechnet. Dazu die kleinen Wertklassen der Fähigkeiten: `RandomBetween` (ein Wurf je Aufruf),
# `WarlockAbilityTick` (Schaden und "hat gezaubert") und `WarlockBolt` (ein Geschoss in der Luft).

# --- RandomBetween ---


func test_a_roll_between_min_and_max_is_min_plus_the_roll_times_the_range() -> void:
	# Seed 1: erster Wurf 0,3295590877533 (siehe test_boss_mover_targets.gd): 1 + 0,32956 * 1,5.
	var twin := BossMoverFixture.seeded(1)
	var expected := 1.0 + twin.randf() * 1.5

	var rolled := RandomBetween.roll(BossMoverFixture.seeded(1), 1.0, 2.5)

	assert_almost_eq(rolled, expected, 0.000001)
	assert_almost_eq(rolled, 1.49434, 0.00001)


func test_a_roll_uses_exactly_one_random_number() -> void:
	var rng := BossMoverFixture.seeded(7)
	var twin := BossMoverFixture.seeded(7)
	twin.randf()

	RandomBetween.roll(rng, 1.0, 2.5)

	assert_eq(rng.randf(), twin.randf())


func test_equal_limits_give_that_value_but_still_use_a_random_number() -> void:
	var rng := BossMoverFixture.seeded(7)
	var twin := BossMoverFixture.seeded(7)
	twin.randf()

	assert_eq(RandomBetween.roll(rng, 2.0, 2.0), 2.0)
	assert_eq(rng.randf(), twin.randf())


func test_every_roll_stays_between_the_limits() -> void:
	var rng := BossMoverFixture.seeded(3)
	for roll_index in 200:
		assert_between(RandomBetween.roll(rng, 90.0, 910.0), 90.0, 910.0)


# --- WarlockAbilityTick ---


func test_a_tick_keeps_its_damage_and_the_cast_flag() -> void:
	var cast_tick := WarlockAbilityTick.create(8.0, true)
	var quiet_tick := WarlockAbilityTick.create(0.0, false)

	assert_eq(cast_tick.damage_to_player, 8.0)
	assert_true(cast_tick.did_cast)
	assert_eq(quiet_tick.damage_to_player, 0.0)
	assert_false(quiet_tick.did_cast)


# --- WarlockBolt ---


func test_a_bolt_keeps_its_id_position_and_velocity() -> void:
	var bolt := WarlockBolt.create(3, Vector2(10.0, 20.0), Vector2(30.0, 40.0))

	assert_eq(bolt.id, 3)
	assert_eq(bolt.position, Vector2(10.0, 20.0))
	assert_eq(bolt.velocity, Vector2(30.0, 40.0))


func test_a_bolt_moves_by_its_velocity_times_the_time() -> void:
	var bolt := WarlockBolt.create(1, Vector2(10.0, 20.0), Vector2(60.0, 80.0))

	bolt.advance(0.5)

	assert_almost_eq(bolt.position.x, 40.0, 0.0001)
	assert_almost_eq(bolt.position.y, 60.0, 0.0001)
	assert_eq(bolt.velocity, Vector2(60.0, 80.0), "die Richtung ändert sich nie")


func test_the_rotation_is_the_flight_angle_plus_the_offset() -> void:
	# Die Nadel steht im Bild senkrecht: Flug nach rechts (Winkel 0) plus 90° = PI / 2, Flug nach
	# unten (PI / 2) plus 90° = PI, Flug nach links (PI) plus 90° = 3 PI / 2.
	var right := WarlockBolt.create(1, Vector2.ZERO, Vector2(100.0, 0.0))
	var down := WarlockBolt.create(2, Vector2.ZERO, Vector2(0.0, 100.0))
	var left := WarlockBolt.create(3, Vector2.ZERO, Vector2(-100.0, 0.0))

	assert_almost_eq(right.get_rotation_rad(90.0), PI / 2.0, 0.000001)
	assert_almost_eq(down.get_rotation_rad(90.0), PI, 0.000001)
	assert_almost_eq(left.get_rotation_rad(90.0), 3.0 * PI / 2.0, 0.000001)


func test_the_rotation_follows_the_offset_of_the_config() -> void:
	var right := WarlockBolt.create(1, Vector2.ZERO, Vector2(100.0, 0.0))

	assert_almost_eq(right.get_rotation_rad(0.0), 0.0, 0.000001)
	assert_almost_eq(right.get_rotation_rad(180.0), PI, 0.000001)
