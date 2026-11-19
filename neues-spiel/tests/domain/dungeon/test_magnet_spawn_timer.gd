extends GutTest

# Neu (PRD_Magnet_Pickup 2.2 und 6, ohne Vorbild in TheIdle): der Takt der Magnete. Werte aus dem
# PRD (erster nach 60 s, dann alle 60 s, höchstens 1 im Feld), dazu andere Werte, damit sie sicher
# aus der Config kommen.


func _build_config(first_spawn_s: float = 60.0, interval_s: float = 60.0) -> MagnetPickupConfig:
	var config := MagnetPickupConfig.new()
	config.first_spawn_s = first_spawn_s
	config.interval_s = interval_s
	return config


func test_the_first_magnet_is_due_after_the_first_spawn_time() -> void:
	var timer := MagnetSpawnTimer.new()
	var config := _build_config()

	assert_false(timer.advance(0.0, 0, config))
	assert_false(timer.advance(59.9, 0, config))
	assert_true(timer.advance(60.0, 0, config))
	assert_false(timer.advance(60.1, 0, config), "nur einmal")


func test_after_the_first_one_a_magnet_is_due_every_interval() -> void:
	var timer := MagnetSpawnTimer.new()
	var config := _build_config()
	timer.advance(60.0, 0, config)

	assert_false(timer.advance(119.9, 0, config))
	assert_true(timer.advance(120.0, 0, config))
	assert_false(timer.advance(179.9, 0, config))
	assert_true(timer.advance(180.0, 0, config))


func test_the_times_come_from_the_config() -> void:
	var timer := MagnetSpawnTimer.new()
	var config := _build_config(10.0, 25.0)

	assert_false(timer.advance(9.9, 0, config))
	assert_true(timer.advance(10.0, 0, config))
	assert_false(timer.advance(34.9, 0, config))
	assert_true(timer.advance(35.0, 0, config))


func test_a_due_time_lapses_while_a_magnet_lies_on_the_field() -> void:
	var timer := MagnetSpawnTimer.new()
	var config := _build_config()

	assert_false(timer.advance(60.0, 1, config), "einer liegt schon")
	assert_false(timer.advance(61.0, 0, config), "kein Nachholen")
	assert_false(timer.advance(119.9, 0, config))
	assert_true(timer.advance(120.0, 0, config))


func test_more_magnets_may_lie_on_the_field_when_the_config_allows_it() -> void:
	var timer := MagnetSpawnTimer.new()
	var config := _build_config()
	config.max_on_field = 2

	assert_true(timer.advance(60.0, 1, config))
	assert_false(timer.advance(120.0, 2, config))


func test_a_step_over_several_due_times_brings_only_one_magnet() -> void:
	var timer := MagnetSpawnTimer.new()
	var config := _build_config()

	assert_true(timer.advance(185.0, 0, config), "60, 120 und 180 sind vorbei")
	assert_false(timer.advance(239.9, 0, config))
	assert_true(timer.advance(240.0, 0, config))


func test_a_disabled_magnet_never_appears() -> void:
	var timer := MagnetSpawnTimer.new()
	var config := _build_config()
	config.enabled = false

	for second in range(0, 600, 5):
		assert_false(timer.advance(float(second), 0, config), "Sekunde %d" % second)


func test_the_timer_keeps_running_over_a_long_run() -> void:
	# Endlos-Modus: Der Takt läuft weiter, auch nach einer Stunde genau auf den Zeitpunkten.
	var timer := MagnetSpawnTimer.new()
	var config := _build_config()
	var spawned := 0

	for second in range(0, 3601):
		if timer.advance(float(second), 0, config):
			spawned += 1

	assert_eq(spawned, 60, "60, 120, … 3600")
