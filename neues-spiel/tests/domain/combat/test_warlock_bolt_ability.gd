extends WarlockBoltTestCase

# Zu `updateFrostbolts` und `spawnFrostbolt` (warlock.behavior.ts, TheIdle) gibt es in der Referenz
# keinen Test; alle Tests sind neu, die Erwartung von Hand gerechnet. Das Geschoss: Takt zufällig
# zwischen den Grenzen (hier meist fest 1 s), fliegt von der Boss-Mitte gerade auf die Stelle, an
# der die Figur beim Abschuss stand; ein neues Geschoss fliegt im selben Schritt schon (Referenz:
# Spawn vor der Bewegung). Arena 1000 x 800, Tempo 100, Schaden 5, Trefferradius 10, Rand 30.

# --- Takt ---


func test_the_first_interval_is_rolled_between_the_limits_when_the_ability_is_created() -> void:
	# Seed 1: erster Wurf 0,3295590877533: (1 + 0,32956 * 1,5) * 1000 = 1494,34 ms.
	var config := _config()
	config.min_interval_s = 1.0
	config.max_interval_s = 2.5

	var ability := WarlockBoltAbility.create(config, BossMoverFixture.seeded(1))

	assert_almost_eq(ability.get_ms_until_next_bolt(), 1494.34, 0.01)


func test_creating_the_ability_uses_exactly_one_random_number() -> void:
	var rng := BossMoverFixture.seeded(7)
	var twin := BossMoverFixture.seeded(7)
	twin.randf()

	WarlockBoltAbility.create(_config(), rng)

	assert_eq(rng.randf(), twin.randf())


func test_a_new_ability_has_no_bolt_in_the_air() -> void:
	var ability := WarlockBoltAbility.create(_config(), BossMoverFixture.seeded(1))

	assert_eq(ability.get_bolts().size(), 0)


func test_the_timer_counts_down_without_a_shot() -> void:
	var ability := WarlockBoltAbility.create(_config(), BossMoverFixture.seeded(1))

	var tick := _advance(ability, 400.0)

	assert_eq(ability.get_ms_until_next_bolt(), 600.0)
	assert_eq(ability.get_bolts().size(), 0)
	assert_false(tick.did_cast)
	assert_eq(tick.damage_to_player, 0.0)


func test_the_bolt_is_shot_when_the_timer_runs_out_exactly() -> void:
	var ability := WarlockBoltAbility.create(_config(), BossMoverFixture.seeded(1))

	var tick := _advance(ability, 1000.0)

	assert_eq(ability.get_bolts().size(), 1)
	assert_true(tick.did_cast)


func test_just_before_the_timer_runs_out_nothing_is_shot() -> void:
	var ability := WarlockBoltAbility.create(_config(), BossMoverFixture.seeded(1))

	var tick := _advance(ability, 999.0)

	assert_eq(ability.get_bolts().size(), 0)
	assert_false(tick.did_cast)


func test_after_a_shot_a_new_interval_is_rolled() -> void:
	var ability := WarlockBoltAbility.create(_config(2.0), BossMoverFixture.seeded(1))

	_advance(ability, 2000.0)

	assert_eq(ability.get_ms_until_next_bolt(), 2000.0)


func test_the_divisor_shortens_only_the_interval_after_a_shot() -> void:
	# Die Wut teilt den Abstand: aus 2000 ms mit Teiler 2 werden 1000 ms.
	var ability := WarlockBoltAbility.create(_config(2.0), BossMoverFixture.seeded(1))

	_advance(ability, 2000.0, null, BOSS, 2.0)

	assert_eq(ability.get_ms_until_next_bolt(), 1000.0)


func test_a_shot_uses_exactly_one_random_number_and_a_quiet_step_none() -> void:
	var rng := BossMoverFixture.seeded(5)
	var twin := BossMoverFixture.seeded(5)
	var ability := WarlockBoltAbility.create(_config(), BossMoverFixture.seeded(1))

	_advance(ability, 400.0, null, BOSS, 1.0, rng)
	assert_eq(rng.randf(), twin.randf(), "ein ruhiger Schritt würfelt nicht")

	rng = BossMoverFixture.seeded(5)
	twin = BossMoverFixture.seeded(5)
	twin.randf()
	_advance(ability, 600.0, null, BOSS, 1.0, rng)
	assert_eq(rng.randf(), twin.randf(), "ein Schuss würfelt genau einen Abstand")


# --- Flug ---


func test_the_bolt_starts_at_the_boss_and_flies_straight_at_the_player() -> void:
	# Boss (100, 100), Figur (400, 500): Richtung (0,6; 0,8), Tempo 100 = (60; 80). Es startet auf
	# dem Boss und fliegt im selben Schritt schon 1 s: (160; 180).
	var ability := WarlockBoltAbility.create(_config(), BossMoverFixture.seeded(1))

	_advance(ability, 1000.0, _player_at(Vector2(400.0, 500.0)))

	var bolt := ability.get_bolts()[0]
	assert_almost_eq(bolt.velocity.x, 60.0, 0.0001)
	assert_almost_eq(bolt.velocity.y, 80.0, 0.0001)
	assert_almost_eq(bolt.position.x, 160.0, 0.0001)
	assert_almost_eq(bolt.position.y, 180.0, 0.0001)


func test_the_bolt_keeps_flying_straight_in_the_next_steps() -> void:
	var ability := WarlockBoltAbility.create(_config(), BossMoverFixture.seeded(1))
	_advance(ability, 1000.0, _player_at(Vector2(400.0, 500.0)))

	_advance(ability, 500.0, _player_at(Vector2(400.0, 500.0)))

	var bolt := ability.get_bolts()[0]
	assert_almost_eq(bolt.position.x, 190.0, 0.0001)
	assert_almost_eq(bolt.position.y, 220.0, 0.0001)


func test_the_aim_is_the_position_of_the_player_when_the_bolt_is_shot() -> void:
	# Die Figur steht beim Abschuss rechts vom Boss (Flug nach rechts), danach weit oben: Das
	# Geschoss ändert seine Richtung nicht.
	var ability := WarlockBoltAbility.create(_config(), BossMoverFixture.seeded(1))
	_advance(ability, 1000.0, _player_at(Vector2(700.0, 100.0)))

	_advance(ability, 100.0, _player_at(Vector2(100.0, 700.0)))

	var bolt := ability.get_bolts()[0]
	assert_almost_eq(bolt.velocity.x, 100.0, 0.0001)
	assert_almost_eq(bolt.velocity.y, 0.0, 0.0001)


func test_the_speed_comes_from_the_config() -> void:
	var config := _config()
	config.speed = 250.0
	var ability := WarlockBoltAbility.create(config, BossMoverFixture.seeded(1))

	_advance(ability, 1000.0, _player_at(Vector2(700.0, 100.0)))

	assert_almost_eq(ability.get_bolts()[0].velocity.x, 250.0, 0.0001)


func test_a_player_exactly_on_the_boss_gives_a_bolt_that_does_not_move() -> void:
	# Abstand 0: keine Richtung (Referenz: Abstand `|| 1`, also Geschwindigkeit 0). Das Geschoss
	# liegt auf der Figur und trifft sie sofort.
	var ability := WarlockBoltAbility.create(_config(), BossMoverFixture.seeded(1))

	var tick := _advance(ability, 1000.0, _player_at(BOSS))

	assert_eq(tick.damage_to_player, 5.0)
	assert_eq(ability.get_bolts().size(), 0)
