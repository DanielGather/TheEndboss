extends WarlockWaveTestCase

# Zu `WaterWave` und `currentWavePose` (warlock.behavior.ts, TheIdle) gibt es in der Referenz keinen
# Test; alle Tests sind neu, die Erwartung von Hand gerechnet. Eine Welle in der Luft: Ort aus
# Ursprung, Winkel und Reise-Radius, eigene Uhr für die wachsende Länge, "aufgebraucht" jenseits der
# Reichweite. Länge von 60 auf 260 in 2 s, siehe `WarlockWaveTestCase`.


func _wave(angle_rad: float = 0.0, start_radius: float = 0.0, reach: float = 1000.0) -> WarlockWave:
	return WarlockWave.create(4, Vector2(100.0, 200.0), angle_rad, start_radius, reach)


func test_a_new_wave_keeps_its_values_and_has_not_hit_anyone() -> void:
	var wave := WarlockWave.create(4, Vector2(100.0, 200.0), 0.5, 30.0, 900.0)

	assert_eq(wave.id, 4)
	assert_eq(wave.origin, Vector2(100.0, 200.0))
	assert_eq(wave.travel_angle_rad, 0.5)
	assert_eq(wave.current_radius, 30.0)
	assert_eq(wave.max_radius, 900.0)
	assert_eq(wave.elapsed_ms, 0.0)
	assert_false(wave.has_hit_player)


func test_the_position_is_the_origin_moved_by_the_radius_along_the_angle() -> void:
	# Angle 0: nach rechts, Radius 50: (150, 200). Angle PI / 2: nach unten (y wächst): (100, 250).
	var right := _wave(0.0, 50.0)
	var down := _wave(PI / 2.0, 50.0)

	assert_almost_eq(right.get_position().x, 150.0, 0.0001)
	assert_almost_eq(right.get_position().y, 200.0, 0.0001)
	assert_almost_eq(down.get_position().x, 100.0, 0.0001)
	assert_almost_eq(down.get_position().y, 250.0, 0.0001)


func test_a_diagonal_angle_moves_both_axes() -> void:
	# Winkel mit cos 0,6 und sin 0,8 (atan2(0,8; 0,6)), Radius 100: (160, 280).
	var wave := _wave(atan2(0.8, 0.6), 100.0)

	assert_almost_eq(wave.get_position().x, 160.0, 0.001)
	assert_almost_eq(wave.get_position().y, 280.0, 0.001)


func test_a_step_grows_the_radius_by_speed_times_time_and_the_clock_by_the_time() -> void:
	var wave := _wave()

	wave.advance(500.0, 100.0)

	assert_almost_eq(wave.current_radius, 50.0, 0.0001)
	assert_eq(wave.elapsed_ms, 500.0)


func test_steps_add_up() -> void:
	var wave := _wave(0.0, 20.0)

	wave.advance(500.0, 100.0)
	wave.advance(250.0, 100.0)

	assert_almost_eq(wave.current_radius, 95.0, 0.0001)
	assert_eq(wave.elapsed_ms, 750.0)


func test_the_length_starts_at_the_start_length() -> void:
	assert_eq(_wave().get_length_px(_wave_config()), 60.0)


func test_the_length_grows_linearly_on_its_own_clock() -> void:
	# 60 + (260 - 60) * 0,5 = 160 nach 1 s, 60 + 200 * 0,25 = 110 nach 0,5 s.
	var wave := _wave()

	wave.advance(500.0, 100.0)
	assert_almost_eq(wave.get_length_px(_wave_config()), 110.0, 0.0001)

	wave.advance(500.0, 100.0)
	assert_almost_eq(wave.get_length_px(_wave_config()), 160.0, 0.0001)


func test_the_length_stays_at_the_end_length_after_the_growth_time() -> void:
	var wave := _wave()

	wave.advance(2000.0, 100.0)
	assert_eq(wave.get_length_px(_wave_config()), 260.0)

	wave.advance(5000.0, 100.0)
	assert_eq(wave.get_length_px(_wave_config()), 260.0)


func test_the_length_does_not_depend_on_the_speed_or_the_radius() -> void:
	# Die Uhr der Länge ist die Zeit, nicht die Strecke: Ein Start-Radius und ein anderes Tempo
	# ändern sie nicht.
	var slow := _wave(0.0, 400.0)
	var fast := _wave()

	slow.advance(1000.0, 10.0)
	fast.advance(1000.0, 500.0)

	assert_almost_eq(slow.get_length_px(_wave_config()), 160.0, 0.0001)
	assert_almost_eq(fast.get_length_px(_wave_config()), 160.0, 0.0001)


func test_without_growth_time_the_length_is_the_end_length_at_once() -> void:
	var config := _wave_config()
	config.growth_duration_s = 0.0

	assert_eq(_wave().get_length_px(config), 260.0)


func test_the_ease_out_curve_grows_faster_at_the_start() -> void:
	# Nach 1 s (Bruchteil 0,5): easeOut 0,75, also 60 + 200 * 0,75 = 210.
	var config := _wave_config()
	config.growth_curve = WarlockHitbox.GrowthCurve.EASE_OUT
	var wave := _wave()

	wave.advance(1000.0, 100.0)

	assert_almost_eq(wave.get_length_px(config), 210.0, 0.0001)


func test_the_length_follows_start_and_end_length_of_the_config() -> void:
	var config := _wave_config()
	config.start_length_px = 100.0
	config.end_length_px = 40.0
	var wave := _wave()

	wave.advance(1000.0, 100.0)

	assert_almost_eq(wave.get_length_px(config), 70.0, 0.0001)


func test_a_wave_is_spent_only_beyond_its_reach() -> void:
	var wave := WarlockWave.create(1, Vector2.ZERO, 0.0, 0.0, 500.0)

	wave.advance(5000.0, 100.0)
	assert_false(wave.is_spent(), "genau auf der Reichweite ist sie noch aktiv")

	wave.advance(1.0, 100.0)
	assert_true(wave.is_spent())
