extends GutTest

# Zu `DungeonWave` und `DungeonWaveSpawnEntry` (waveTypes.ts, TheIdle) gibt es in der Referenz
# keinen Test; alle Tests sind neu. Eine Welle hat Start, optional ein Ende und die
# Spawn-Einträge; ein Eintrag nennt Gegner-ID, Anzahl, Intervall und optional eine Obergrenze
# lebender Gegner. Wo die Referenz "weggelassen" schreibt, gelten hier Sonderwerte mit Tooltip:
# `end_at_sec` INF = bis zum Dungeon-Ende, `max_alive` 0 = unbegrenzt. Ob der Gegner existiert,
# prüft `DungeonContent`.


func _build_entry(enemy_id: String = "skeleton_melee") -> WaveSpawnEntryDef:
	var entry := WaveSpawnEntryDef.new()
	entry.enemy_id = enemy_id
	entry.count = 15
	entry.interval_ms = 100.0
	return entry


func _build_wave() -> DungeonWaveDef:
	var wave := DungeonWaveDef.new()
	wave.start_at_sec = 30.0
	wave.end_at_sec = 60.0
	wave.spawns = [_build_entry()] as Array[WaveSpawnEntryDef]
	return wave


func _problems_of(resource: Resource) -> String:
	return " ".join(resource.validate())


func test_a_complete_spawn_entry_is_valid() -> void:
	assert_eq(_build_entry().validate(), [] as Array[String])


func test_a_fresh_spawn_entry_is_invalid() -> void:
	assert_false(WaveSpawnEntryDef.new().validate().is_empty())


func test_a_spawn_entry_needs_an_enemy_a_count_and_an_interval() -> void:
	var entry := _build_entry("")
	assert_string_contains(_problems_of(entry), "enemy_id")

	entry = _build_entry()
	entry.count = -1
	assert_string_contains(_problems_of(entry), "count")

	for invalid_interval: float in [0.0, -1.0, NAN, INF]:
		entry = _build_entry()
		entry.interval_ms = invalid_interval
		assert_string_contains(_problems_of(entry), "interval_ms", "%s" % invalid_interval)


func test_max_alive_is_unlimited_at_zero_and_must_not_be_negative() -> void:
	var entry := _build_entry()
	assert_eq(entry.max_alive, 0)
	assert_false(entry.has_alive_limit())

	entry.max_alive = 8
	assert_true(entry.has_alive_limit())
	assert_eq(entry.validate(), [] as Array[String])

	entry.max_alive = -1
	assert_string_contains(_problems_of(entry), "max_alive")


func test_a_complete_wave_is_valid() -> void:
	assert_eq(_build_wave().validate(), [] as Array[String])


func test_a_wave_without_an_end_runs_to_the_end_of_the_dungeon() -> void:
	var wave := _build_wave()
	wave.end_at_sec = INF

	assert_eq(wave.validate(), [] as Array[String])
	assert_false(wave.has_end())
	assert_true(_build_wave().has_end())


func test_a_wave_start_below_zero_or_not_finite_is_rejected() -> void:
	for invalid_start: float in [-1.0, NAN, INF]:
		var wave := _build_wave()
		wave.start_at_sec = invalid_start

		assert_string_contains(_problems_of(wave), "start_at_sec", "%s" % invalid_start)


func test_a_wave_must_end_after_its_start() -> void:
	var wave := _build_wave()
	wave.end_at_sec = wave.start_at_sec
	assert_string_contains(_problems_of(wave), "end_at_sec")

	wave.end_at_sec = wave.start_at_sec - 1.0
	assert_string_contains(_problems_of(wave), "end_at_sec")

	wave.end_at_sec = NAN
	assert_string_contains(_problems_of(wave), "end_at_sec")


func test_a_wave_needs_at_least_one_spawn_entry() -> void:
	var wave := _build_wave()
	wave.spawns = [] as Array[WaveSpawnEntryDef]

	assert_string_contains(_problems_of(wave), "spawns")


func test_a_problem_of_a_spawn_entry_is_reported_with_its_position() -> void:
	var wave := _build_wave()
	var broken_entry := _build_entry()
	broken_entry.count = -1
	wave.spawns = [_build_entry(), broken_entry] as Array[WaveSpawnEntryDef]

	assert_string_contains(_problems_of(wave), "spawns[1]: count")


func test_a_missing_spawn_entry_is_reported() -> void:
	var wave := _build_wave()
	wave.spawns = [null] as Array[WaveSpawnEntryDef]

	assert_string_contains(_problems_of(wave), "spawns[0]")


func test_a_count_of_zero_switches_the_entry_off_and_is_valid() -> void:
	var entry := _build_entry()
	entry.count = 0

	assert_eq(entry.validate(), [] as Array[String])
