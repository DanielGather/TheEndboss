extends WarlockBoltTestCase

# Zu `updateFrostbolts` (warlock.behavior.ts, TheIdle) gibt es in der Referenz keinen Test; alle
# Tests sind neu, die Erwartung von Hand gerechnet. Hier: Treffer, Verlassen der Arena und mehrere
# Geschosse; Takt und Flug stehen in `test_warlock_bolt_ability.gd`. Hilfen und Zahlen: siehe
# `WarlockBoltTestCase`.

# --- Treffer ---


func test_a_bolt_that_reaches_the_player_hits_for_the_damage_of_the_config() -> void:
	# Figur (200, 100): Das Geschoss fliegt in 1 s von 100 auf 200 und liegt auf ihr.
	var ability := WarlockBoltAbility.create(_config(), BossMoverFixture.seeded(1))

	var tick := _advance(ability, 1000.0, _player_at(Vector2(200.0, 100.0)))

	assert_eq(tick.damage_to_player, 5.0)
	assert_true(tick.did_cast)


func test_a_hit_removes_the_bolt_and_it_does_not_hit_again() -> void:
	var ability := WarlockBoltAbility.create(_config(), BossMoverFixture.seeded(1))
	_advance(ability, 1000.0, _player_at(Vector2(200.0, 100.0)))

	var next_tick := _advance(ability, 10.0, _player_at(Vector2(200.0, 100.0)))

	assert_eq(ability.get_bolts().size(), 0)
	assert_eq(next_tick.damage_to_player, 0.0)


func test_a_player_just_within_the_sum_of_the_radii_is_hit() -> void:
	# Das Geschoss fliegt auf die Figur bei (220, 100) zu und liegt nach 1 s bei (200, 100). Radien
	# 10 + 10 = 20: Die Figur wird gerade berührt (Abstand 20, `<=`).
	var ability := WarlockBoltAbility.create(_config(), BossMoverFixture.seeded(1))

	var tick := _advance(ability, 1000.0, _player_at(Vector2(220.0, 100.0)))

	assert_eq(tick.damage_to_player, 5.0)


func test_a_player_just_beyond_the_sum_of_the_radii_is_missed() -> void:
	# Dieselbe Bahn, die Figur bei (220,5; 100) ist 20,5 vom Geschoss entfernt.
	var ability := WarlockBoltAbility.create(_config(), BossMoverFixture.seeded(1))

	var tick := _advance(ability, 1000.0, _player_at(Vector2(220.5, 100.0)))

	assert_eq(tick.damage_to_player, 0.0)
	assert_eq(ability.get_bolts().size(), 1)


func test_the_radius_of_the_player_counts_for_the_hit() -> void:
	# Radius der Figur 30: Radien 10 + 30 = 40, die Figur bei (240, 100) wird berührt.
	var ability := WarlockBoltAbility.create(_config(), BossMoverFixture.seeded(1))

	var tick := _advance(ability, 1000.0, _player_at(Vector2(240.0, 100.0), 30.0))

	assert_eq(tick.damage_to_player, 5.0)


func test_the_hit_radius_of_the_config_decides() -> void:
	var config := _config()
	config.hit_radius = 40.0
	var ability := WarlockBoltAbility.create(config, BossMoverFixture.seeded(1))

	# Radien 40 + 10 = 50: Eine Figur 49 neben dem Geschoss wird getroffen.
	var tick := _advance(ability, 1000.0, _player_at(Vector2(249.0, 100.0)))

	assert_eq(tick.damage_to_player, 5.0)


func test_a_bolt_that_misses_the_player_flies_on() -> void:
	# Das erste Geschoss fliegt nach rechts; die Figur steht weit darunter. Der zweite Schritt löst
	# bei festem Takt von 1 s ein zweites Geschoss aus: Beide fliegen, keins trifft.
	var ability := WarlockBoltAbility.create(_config(), BossMoverFixture.seeded(1))
	_advance(ability, 1000.0, _player_at(Vector2(700.0, 100.0)))

	var tick := _advance(ability, 1000.0, _player_at(Vector2(300.0, 500.0)))

	assert_eq(tick.damage_to_player, 0.0)
	assert_eq(ability.get_bolts().size(), 2)


# --- Verlassen der Arena ---


func test_a_bolt_is_gone_beyond_the_margin_at_each_of_the_four_edges() -> void:
	# Je Kante startet der Boss 10 innerhalb und die Figur liegt weit außerhalb. Nach 0,4 s (40
	# weiter) liegt das Geschoss genau 30 außerhalb, auf dem Rand: Es bleibt. 5 ms später ist es
	# 30,5 außerhalb und weg.
	var cases: Array[Array] = [
		[Vector2(10.0, 400.0), Vector2(-5000.0, 400.0)],
		[Vector2(990.0, 400.0), Vector2(5000.0, 400.0)],
		[Vector2(500.0, 10.0), Vector2(500.0, -5000.0)],
		[Vector2(500.0, 790.0), Vector2(500.0, 5000.0)],
	]
	for edge_case in cases:
		var ability := WarlockBoltAbility.create(_config(0.4), BossMoverFixture.seeded(1))
		var player := _player_at(edge_case[1])

		_advance(ability, 400.0, player, edge_case[0])
		assert_eq(ability.get_bolts().size(), 1, "genau auf dem Rand bleibt es: %s" % edge_case[0])

		_advance(ability, 5.0, player, edge_case[0])
		assert_eq(ability.get_bolts().size(), 0, "weiter draußen ist es weg: %s" % edge_case[0])


func test_the_exit_margin_of_the_config_decides() -> void:
	var config := _config(0.5)
	config.arena_exit_margin = 100.0
	var ability := WarlockBoltAbility.create(config, BossMoverFixture.seeded(1))

	_advance(ability, 500.0, _player_at(Vector2(5000.0, 400.0)), Vector2(990.0, 400.0))

	assert_eq(
		ability.get_bolts().size(), 1, "1040 liegt innerhalb des Rands von 100 (nicht von 30)"
	)


# --- Mehrere Geschosse ---


func test_several_bolts_fly_at_the_same_time_with_rising_ids() -> void:
	var ability := WarlockBoltAbility.create(_config(), BossMoverFixture.seeded(1))
	var boss := Vector2(500.0, 100.0)
	var player := _player_at(Vector2(500.0, 700.0))

	for step in 3:
		_advance(ability, 1000.0, player, boss)

	var bolts := ability.get_bolts()
	assert_eq(bolts.size(), 3)
	assert_eq(bolts[0].id, 1)
	assert_eq(bolts[1].id, 2)
	assert_eq(bolts[2].id, 3)
	assert_almost_eq(bolts[0].position.y, 400.0, 0.0001)
	assert_almost_eq(bolts[2].position.y, 200.0, 0.0001)


func test_the_list_of_bolts_is_a_copy() -> void:
	var ability := WarlockBoltAbility.create(_config(), BossMoverFixture.seeded(1))
	_advance(ability, 1000.0, _player_at(Vector2(700.0, 100.0)))

	ability.get_bolts().clear()

	assert_eq(ability.get_bolts().size(), 1)


func test_a_hit_removes_only_the_bolt_that_hit() -> void:
	# Zwei Geschosse auf der Linie y = 100 (Tempo 100, Takt 0,5 s): Nach dem zweiten Schritt liegt
	# das ältere bei x = 200, das jüngere bei x = 150. Eine Figur mit Radius 12 bei (222, 100) ist
	# vom älteren 22 entfernt (22 <= 10 + 12: Treffer), vom jüngeren 72 (kein Treffer).
	var ability := WarlockBoltAbility.create(_config(0.5), BossMoverFixture.seeded(1))
	var far_target := _player_at(Vector2(1000.0, 100.0))
	_advance(ability, 500.0, far_target)
	_advance(ability, 500.0, far_target)
	assert_eq(ability.get_bolts().size(), 2)

	var tick := _advance(ability, 0.0, _player_at(Vector2(222.0, 100.0), 12.0))

	assert_eq(tick.damage_to_player, 5.0)
	assert_eq(ability.get_bolts().size(), 1)
	assert_almost_eq(ability.get_bolts()[0].position.x, 150.0, 0.0001)


func test_two_bolts_hitting_in_one_step_add_up() -> void:
	# Dieselbe Bahn, eine große Figur (Radius 200) bei (300, 100) umfasst beide Geschosse (Abstand
	# 100 und 150, Radien 10 + 200): Der Schaden addiert sich, beide sind weg.
	var ability := WarlockBoltAbility.create(_config(0.5), BossMoverFixture.seeded(1))
	var far_target := _player_at(Vector2(1000.0, 100.0))
	_advance(ability, 500.0, far_target)
	_advance(ability, 500.0, far_target)

	var tick := _advance(ability, 0.0, _player_at(Vector2(300.0, 100.0), 200.0))

	assert_eq(tick.damage_to_player, 10.0)
	assert_eq(ability.get_bolts().size(), 0)
