extends WarlockWaveTestCase

# Zu `updateWaterWaves` und `spawnWaterWave` (warlock.behavior.ts, TheIdle) gibt es in der Referenz
# keinen Test; alle Tests sind neu, die Erwartung von Hand gerechnet. Hier: Takt, Auslösen und Reise
# der Welle; Treffer in `test_warlock_wave_ability_hits.gd`. Zahlen und Arena: siehe
# `WarlockWaveTestCase` (Boss in der Ecke (0, 0), weiteste Ecke 1000 entfernt, Tempo 100, Takt 3 s).

# --- Takt ---


func test_a_new_ability_has_no_wave() -> void:
	assert_eq(_ability().get_waves().size(), 0)


func test_the_first_wave_comes_right_away() -> void:
	# Der Takt beginnt bei 0: Schon der erste Schritt löst die erste Welle aus (der Auftritt von
	# Phase 2).
	var ability := _ability()

	var tick := _advance(ability, 16.0)

	assert_eq(ability.get_waves().size(), 1)
	assert_true(tick.did_cast)


func test_the_next_wave_comes_after_the_interval() -> void:
	# Der Takt startet beim Auslösen neu (die 16 ms des ersten Schritts zählen nicht mit).
	var ability := _ability()
	_advance(ability, 16.0)

	var early_tick := _advance(ability, 2999.0)
	assert_eq(ability.get_waves().size(), 1, "kurz vor Ablauf noch keine neue Welle")
	assert_false(early_tick.did_cast)

	var tick := _advance(ability, 1.0)
	assert_eq(ability.get_waves().size(), 2)
	assert_true(tick.did_cast)


func test_the_interval_is_exact_at_the_end() -> void:
	var ability := _ability()
	_advance(ability, 16.0)

	_advance(ability, 3000.0)

	assert_eq(ability.get_waves().size(), 2)


func test_the_divisor_shortens_the_interval_after_a_wave() -> void:
	# Wut: Teiler 2, aus 3 s werden 1,5 s.
	var ability := _ability()
	_advance(ability, 16.0, null, BOSS_IN_CORNER, 2.0)

	_advance(ability, 1499.0, null, BOSS_IN_CORNER, 2.0)
	assert_eq(ability.get_waves().size(), 1)

	_advance(ability, 1.0, null, BOSS_IN_CORNER, 2.0)
	assert_eq(ability.get_waves().size(), 2)


func test_the_interval_comes_from_the_config() -> void:
	var config := _wave_config()
	config.interval_s = 1.0
	var ability := _ability(config)
	_advance(ability, 16.0)

	_advance(ability, 1000.0)

	assert_eq(ability.get_waves().size(), 2)


func test_the_cast_flag_is_set_only_in_the_step_that_launches_a_wave() -> void:
	var ability := _ability()

	assert_true(_advance(ability, 16.0).did_cast)
	assert_false(_advance(ability, 16.0).did_cast)


# --- Auslösen ---


func test_a_wave_starts_at_the_boss_and_travels_toward_the_player() -> void:
	# Boss (0, 0), Figur (300, 400): Winkel atan2(400, 300) = 0,9273 (cos 0,6; sin 0,8).
	var ability := _ability()

	_advance(ability, 1000.0, _player_at(Vector2(300.0, 400.0)))

	var wave := ability.get_waves()[0]
	assert_eq(wave.origin, BOSS_IN_CORNER)
	assert_almost_eq(wave.travel_angle_rad, atan2(400.0, 300.0), 0.000001)


func test_the_angle_is_fixed_when_the_wave_is_launched() -> void:
	var ability := _ability()
	_advance(ability, 16.0, _player_at(Vector2(300.0, 0.0)))

	_advance(ability, 16.0, _player_at(Vector2(0.0, 700.0)))

	assert_almost_eq(ability.get_waves()[0].travel_angle_rad, 0.0, 0.000001)


func test_a_wave_launched_from_elsewhere_starts_at_that_boss_position() -> void:
	var ability := _ability()

	_advance(ability, 16.0, _player_at(Vector2(500.0, 600.0)), Vector2(200.0, 600.0))

	assert_eq(ability.get_waves()[0].origin, Vector2(200.0, 600.0))
	assert_almost_eq(ability.get_waves()[0].travel_angle_rad, 0.0, 0.000001)


func test_the_wave_already_travels_in_the_step_that_launches_it() -> void:
	# Referenz: Spawn vor der Bewegung, die neue Welle fliegt im selben Schritt. 1 s mal Tempo 100.
	var ability := _ability()

	_advance(ability, 1000.0, _player_at(Vector2(300.0, 0.0)))

	var wave := ability.get_waves()[0]
	assert_almost_eq(wave.current_radius, 100.0, 0.0001)
	assert_eq(wave.elapsed_ms, 1000.0)


func test_the_start_radius_comes_from_the_config() -> void:
	var config := _wave_config()
	config.start_radius = 40.0
	var ability := _ability(config)

	_advance(ability, 1000.0)

	assert_almost_eq(ability.get_waves()[0].current_radius, 140.0, 0.0001)


func test_the_speed_comes_from_the_config() -> void:
	var config := _wave_config()
	config.speed = 225.0
	var ability := _ability(config)

	_advance(ability, 1000.0)

	assert_almost_eq(ability.get_waves()[0].current_radius, 225.0, 0.0001)


func test_the_reach_is_the_distance_to_the_farthest_corner() -> void:
	# Vom Boss in (0, 0) ist die Ecke (600, 800) am weitesten weg: 1000.
	var ability := _ability()
	_advance(ability, 16.0)

	assert_almost_eq(ability.get_waves()[0].max_radius, 1000.0, 0.0001)


func test_the_reach_depends_on_where_the_boss_stood_when_it_cast() -> void:
	# Boss in der Mitte (300, 400): alle Ecken 500 entfernt.
	var ability := _ability()
	_advance(ability, 16.0, null, Vector2(300.0, 400.0))

	assert_almost_eq(ability.get_waves()[0].max_radius, 500.0, 0.0001)


func test_the_reach_percent_shortens_the_reach() -> void:
	var config := _wave_config()
	config.reach_percent = 40.0
	var ability := _ability(config)
	_advance(ability, 16.0)

	assert_almost_eq(ability.get_waves()[0].max_radius, 400.0, 0.0001)
