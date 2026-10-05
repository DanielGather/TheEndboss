extends WarlockWaveTestCase

# Zu `updateWaterWaves` (warlock.behavior.ts, TheIdle) gibt es in der Referenz keinen Test; alle
# Tests sind neu, die Erwartung von Hand gerechnet. Hier: Reise der Welle (Tempo, Reichweite,
# mehrere Wellen, Rechteck); Takt und Auslösen in `test_warlock_wave_ability.gd`, Treffer in
# `test_warlock_wave_ability_hits.gd`. Zahlen und Arena: siehe `WarlockWaveTestCase`.

# --- Reise ---


func test_the_wave_keeps_travelling_every_step() -> void:
	var ability := _ability()
	_advance(ability, 1000.0)

	_advance(ability, 500.0)

	var wave := ability.get_waves()[0]
	assert_almost_eq(wave.current_radius, 150.0, 0.0001)
	assert_eq(wave.elapsed_ms, 1500.0)


func test_a_wave_is_gone_only_beyond_its_reach() -> void:
	# Intervall 1000 s: Es gibt nur die erste Welle. Reichweite 1000, Tempo 100: Nach 10 s liegt sie
	# genau auf der Reichweite (bleibt), danach ist sie weg.
	var config := _wave_config()
	config.interval_s = 1000.0
	var ability := _ability(config)
	for step in 10:
		_advance(ability, 1000.0)
	assert_eq(ability.get_waves().size(), 1, "genau auf der Reichweite bleibt sie")

	_advance(ability, 1.0)

	assert_eq(ability.get_waves().size(), 0)


func test_a_shorter_reach_ends_the_wave_sooner() -> void:
	var config := _wave_config()
	config.interval_s = 1000.0
	config.reach_percent = 50.0
	var ability := _ability(config)
	for step in 5:
		_advance(ability, 1000.0)
	assert_eq(ability.get_waves().size(), 1)

	_advance(ability, 1.0)

	assert_eq(ability.get_waves().size(), 0)


func test_several_waves_travel_at_the_same_time_with_rising_ids() -> void:
	var ability := _ability()

	_advance(ability, 1000.0)
	_advance(ability, 3000.0)
	_advance(ability, 3000.0)

	var waves := ability.get_waves()
	assert_eq(waves.size(), 3)
	assert_eq(waves[0].id, 1)
	assert_eq(waves[1].id, 2)
	assert_eq(waves[2].id, 3)
	assert_almost_eq(waves[0].current_radius, 700.0, 0.0001)
	assert_almost_eq(waves[2].current_radius, 300.0, 0.0001)


func test_the_list_of_waves_is_a_copy() -> void:
	var ability := _ability()
	_advance(ability, 16.0)

	ability.get_waves().clear()

	assert_eq(ability.get_waves().size(), 1)


func test_the_box_of_a_wave_follows_its_position_and_length() -> void:
	# Nach 1 s liegt die Welle (Winkel 0) bei (100, 0), Länge 160: halbe Länge 80, halbe Dicke 5.
	var ability := _ability()
	_advance(ability, 1000.0, _player_at(Vector2(500.0, 0.0)))

	var box := ability.get_box_of(ability.get_waves()[0])

	assert_almost_eq(box.center.x, 100.0, 0.0001)
	assert_almost_eq(box.center.y, 0.0, 0.0001)
	assert_almost_eq(box.half_length_px, 80.0, 0.0001)
	assert_almost_eq(box.half_thickness_px, 5.0, 0.0001)
	assert_almost_eq(box.rotation_rad, 0.0, 0.000001)
