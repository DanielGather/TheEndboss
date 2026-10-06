extends GutTest

# Neu (die Referenz hat keine Tests zu DungeonWorld.ts): `buildSpawnStates` und `updateSpawning`.
# Je Eintrag einer Welle: sofort bereit, sobald die Welle aktiv ist, dann je Intervall einer, bis
# die Anzahl erreicht ist; nicht vor dem Start, nicht nach dem Ende der Welle; nicht über die
# Obergrenze aller Gegner oder `max_alive` des Eintrags.


func _entry(
	enemy_id: String, count: int, interval_ms: float, max_alive: int = 0
) -> WaveSpawnEntryDef:
	var entry := WaveSpawnEntryDef.new()
	entry.enemy_id = enemy_id
	entry.count = count
	entry.interval_ms = interval_ms
	entry.max_alive = max_alive
	return entry


func _wave(start_s: float, end_s: float, entries: Array[WaveSpawnEntryDef]) -> DungeonWaveDef:
	var wave := DungeonWaveDef.new()
	wave.start_at_sec = start_s
	wave.end_at_sec = end_s
	wave.spawns = entries
	return wave


func _schedule(waves: Array[DungeonWaveDef]) -> SpawnSchedule:
	return SpawnSchedule.create(waves)


func _advance(
	schedule: SpawnSchedule,
	elapsed_s: float,
	delta_ms: float,
	alive: Dictionary[String, int] = {},
	max_total: int = 150
) -> Array[String]:
	return schedule.advance(elapsed_s, delta_ms, alive, max_total)


func test_an_active_entry_spawns_its_first_enemy_at_once() -> void:
	var schedule := _schedule([_wave(0.0, 30.0, [_entry("a", 3, 1000.0)])])

	assert_eq(_advance(schedule, 0.016, 16.0), ["a"] as Array[String])


func test_then_one_per_interval() -> void:
	var schedule := _schedule([_wave(0.0, 30.0, [_entry("a", 3, 1000.0)])])
	_advance(schedule, 0.016, 16.0)

	assert_eq(_advance(schedule, 1.0, 983.0), [] as Array[String])
	assert_eq(_advance(schedule, 1.001, 1.0), ["a"] as Array[String])


func test_a_long_step_spawns_several_but_never_more_than_the_count() -> void:
	var schedule := _schedule([_wave(0.0, 30.0, [_entry("a", 3, 100.0)])])

	assert_eq(_advance(schedule, 0.25, 250.0), ["a", "a", "a"] as Array[String])
	assert_eq(_advance(schedule, 1.0, 1000.0), [] as Array[String])


func test_the_interval_comes_from_the_entry() -> void:
	var schedule := _schedule([_wave(0.0, 30.0, [_entry("a", 5, 300.0)])])

	assert_eq(_advance(schedule, 0.7, 700.0).size(), 3, "bereit, 300, 600")


func test_nothing_spawns_before_the_wave_starts() -> void:
	var schedule := _schedule([_wave(30.0, 60.0, [_entry("a", 3, 1000.0)])])

	assert_eq(_advance(schedule, 29.99, 16.0), [] as Array[String])
	assert_eq(_advance(schedule, 30.0, 16.0), ["a"] as Array[String])


func test_nothing_spawns_after_the_wave_ended_but_its_end_still_counts() -> void:
	var schedule := _schedule([_wave(0.0, 30.0, [_entry("a", 10, 10000.0)])])
	_advance(schedule, 0.0, 16.0)

	assert_eq(_advance(schedule, 30.0, 10000.0), ["a"] as Array[String], "genau am Ende")
	assert_eq(_advance(schedule, 30.01, 10000.0), [] as Array[String])


func test_a_wave_without_end_spawns_until_its_count() -> void:
	var schedule := _schedule([_wave(0.0, INF, [_entry("a", 2, 1000.0)])])
	_advance(schedule, 0.0, 16.0)

	assert_eq(_advance(schedule, 1000.0, 1000.0), ["a"] as Array[String])


func test_the_total_limit_holds_back_and_the_entry_catches_up_later() -> void:
	var schedule := _schedule([_wave(0.0, 30.0, [_entry("a", 3, 100.0)])])
	var alive: Dictionary[String, int] = {"a": 0, "b": 4}

	assert_eq(_advance(schedule, 0.3, 300.0, alive, 5), ["a"] as Array[String], "4 + 1 = 5")
	assert_eq(_advance(schedule, 0.4, 100.0, {"a": 1, "b": 4}, 5), [] as Array[String])
	assert_eq(
		_advance(schedule, 0.5, 100.0, {"b": 0}, 5), ["a", "a"] as Array[String], "Zeit gesammelt"
	)


func test_max_alive_of_an_entry_counts_only_its_own_enemy() -> void:
	var schedule := _schedule([_wave(0.0, 30.0, [_entry("a", 5, 100.0, 2)])])
	var alive: Dictionary[String, int] = {"a": 1, "b": 10}

	assert_eq(_advance(schedule, 0.5, 500.0, alive), ["a"] as Array[String])


func test_entries_of_overlapping_waves_spawn_in_the_order_of_the_config() -> void:
	var schedule := _schedule(
		[
			_wave(0.0, 30.0, [_entry("a", 1, 100.0), _entry("b", 1, 100.0)]),
			_wave(0.0, 30.0, [_entry("c", 1, 100.0)]),
		]
	)

	assert_eq(_advance(schedule, 0.016, 16.0), ["a", "b", "c"] as Array[String])


func test_the_schedule_knows_when_everything_has_spawned() -> void:
	var schedule := _schedule([_wave(0.0, 30.0, [_entry("a", 2, 100.0)])])
	assert_false(schedule.has_spawned_everything())

	_advance(schedule, 0.1, 100.0)

	assert_true(schedule.has_spawned_everything())


func test_the_alive_counts_of_the_caller_stay_unchanged() -> void:
	var schedule := _schedule([_wave(0.0, 30.0, [_entry("a", 3, 100.0)])])
	var alive: Dictionary[String, int] = {"a": 0}

	_advance(schedule, 0.3, 300.0, alive)

	assert_eq(alive, {"a": 0} as Dictionary[String, int])
