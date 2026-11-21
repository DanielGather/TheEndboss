extends GutTest

# Config-Test nach Regel 8 für den echten Dungeon (`crypt.tres`): Director-Pool, Ereignisse und
# Endbedingung. Die Ablehnungsfälle stehen in `test_dungeon_def_validation.gd`.

const DUNGEON_DIRECTORY: String = "res://src/config/dungeon/dungeons"
const CRYPT_PATH: String = "res://src/config/dungeon/dungeons/crypt.tres"

# Die Ereignisse der Krypta (feste Wellen zusätzlich zum Director): Startzeit in Sekunden, dann je
# Eintrag Gegner-ID, Anzahl, Intervall in ms. Die Krypta läuft als `HYBRID`; die Mengen der Gegner
# kommen sonst vom Director aus dem Pool (docs/migration/NOTES.md).
const EXPECTED_EVENTS: Array = [
	[210.0, [["skeleton_melee", 100, 100.0]]],
	[255.0, [["skeleton_melee", 100, 100.0]]],
]

var _dungeon: DungeonDef


func before_all() -> void:
	_dungeon = load(CRYPT_PATH) as DungeonDef


func test_all_dungeon_files_are_valid() -> void:
	var all_dungeons := ResourceScan.load_all_of_class(DUNGEON_DIRECTORY, DungeonDef)

	assert_gt(all_dungeons.size(), 0, "Keine DungeonDef-.tres unter %s" % DUNGEON_DIRECTORY)
	for dungeon in all_dungeons:
		assert_eq((dungeon as DungeonDef).validate(), [] as Array[String], dungeon.resource_path)


func test_the_crypt_has_tiers_without_end_with_more_loot_each() -> void:
	# Wunsch von Daniel vom 21.11.2026: Dungeons lassen sich ohne Ende hochstufen (vorher 4 Stufen,
	# PRD Balancing-Leiter 6). Die Drop-Chancen steigen bis Stufe 10 auf höchstens 40 %.
	assert_eq(_dungeon.id, "crypt")
	assert_eq(_dungeon.display_name, "Krypta")
	assert_eq(_dungeon.min_tier, 1)
	assert_eq(_dungeon.max_tier, 0, "0 = unbegrenzt")
	assert_true(_dungeon.has_tier(5))
	assert_true(_dungeon.has_tier(500))
	assert_eq(_dungeon.drop_chance_max_percent, 40.0)
	assert_eq(_dungeon.drop_chance_max_tier, 10)


func test_a_drop_limit_outside_0_to_100_or_a_limit_tier_below_2_is_rejected() -> void:
	var dungeon := _dungeon.duplicate() as DungeonDef
	dungeon.drop_chance_max_percent = 120.0
	dungeon.drop_chance_max_tier = 1

	var problems := dungeon.validate()

	assert_true(
		problems.has("drop_chance_max_percent muss zwischen 0.0 und 100.0 liegen (ist 120.0)."),
		str(problems)
	)
	assert_true(problems.has("drop_chance_max_tier muss mindestens 2 sein (ist 1)."), str(problems))


func test_the_crypt_runs_the_director_with_events_on_top() -> void:
	assert_eq(_dungeon.spawn_mode, DungeonDef.SpawnMode.HYBRID)
	assert_true(_dungeon.uses_director())
	assert_true(_dungeon.uses_scripted_waves())


func test_the_events_are_the_waves_with_their_enemies_counts_and_intervals() -> void:
	assert_eq(_dungeon.scripted_waves.size(), EXPECTED_EVENTS.size())
	for event_index in EXPECTED_EVENTS.size():
		var expected_event: Array = EXPECTED_EVENTS[event_index]
		var expected_entries: Array = expected_event[1]
		var wave := _dungeon.scripted_waves[event_index]
		assert_eq(wave.start_at_sec, expected_event[0], "Ereignis %d" % event_index)
		assert_eq(wave.spawns.size(), expected_entries.size(), "Ereignis %d" % event_index)
		for entry_index in expected_entries.size():
			var expected_entry: Array = expected_entries[entry_index]
			var label := "Ereignis %d, Eintrag %d" % [event_index, entry_index]
			assert_eq(wave.spawns[entry_index].enemy_id, expected_entry[0], label)
			assert_eq(wave.spawns[entry_index].count, expected_entry[1], label)
			assert_eq(wave.spawns[entry_index].interval_ms, expected_entry[2], label)


func test_the_pool_has_the_three_enemies_with_their_availability_and_limits() -> void:
	var pool := _dungeon.enemy_pool

	assert_eq(pool.size(), 3)
	assert_eq(
		[pool[0].enemy_id, pool[0].weight, pool[0].pack_min, pool[0].pack_max],
		["skeleton_melee", 10.0, 2, 5]
	)
	assert_eq(
		[pool[1].enemy_id, pool[1].available_from_sec, pool[1].max_alive],
		["goblin_ranged", 30.0, 8]
	)
	assert_eq(
		[pool[2].enemy_id, pool[2].available_from_sec, pool[2].max_alive], ["cultist_mage", 90.0, 3]
	)
	assert_not_null(pool[2].weight_per_minute, "Magier werden mit der Zeit häufiger")


func test_the_run_ends_after_300_seconds_because_the_director_never_stops_spawning() -> void:
	assert_true(_dungeon.end_condition is SurvivalTimerEndCondition)
	assert_eq((_dungeon.end_condition as SurvivalTimerEndCondition).duration_sec, 300.0)
