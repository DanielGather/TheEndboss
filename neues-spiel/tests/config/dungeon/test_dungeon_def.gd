extends GutTest

# Config-Test nach Regel 8 für den echten Dungeon (`crypt.tres`): Die Wellen und die Endbedingung
# stammen aus dem bisherigen `dungeon.config.ts` (TheIdle) und sind unverändert aus der
# `DungeonConfig` hierher gezogen (PRD_Dungeon_Skalierung, Migration in 7.5). Die Ablehnungsfälle
# stehen in `test_dungeon_def_validation.gd`.

const DUNGEON_DIRECTORY: String = "res://src/config/dungeon/dungeons"
const CRYPT_PATH: String = "res://src/config/dungeon/dungeons/crypt.tres"

# Die zehn Wellen (je 30 s): Gegner-ID, Anzahl, Intervall in ms. Bewusst anders als die Referenz:
# Daniel hat sie für mehr Gegner eingestellt (docs/migration/NOTES.md). Anzahl 0 heißt, dass der
# Eintrag nicht spawnt.
const EXPECTED_WAVES: Array = [
	[["skeleton_melee", 75, 200.0], ["goblin_ranged", 0, 3000.0], ["cultist_mage", 0, 2000.0]],
	[["skeleton_melee", 125, 300.0], ["goblin_ranged", 0, 3000.0]],
	[["goblin_ranged", 10, 2500.0], ["skeleton_melee", 75, 300.0]],
	[["cultist_mage", 3, 6000.0], ["skeleton_melee", 75, 400.0]],
	[["goblin_ranged", 10, 2200.0], ["cultist_mage", 3, 6000.0], ["skeleton_melee", 100, 250.0]],
	[["skeleton_melee", 80, 300.0], ["goblin_ranged", 8, 1000.0]],
	[["cultist_mage", 5, 4500.0], ["goblin_ranged", 8, 2200.0]],
	[["skeleton_melee", 75, 300.0], ["cultist_mage", 3, 3000.0]],
	[["goblin_ranged", 12, 2000.0], ["cultist_mage", 5, 4500.0], ["skeleton_melee", 45, 800.0]],
	[["skeleton_melee", 350, 100.0], ["goblin_ranged", 5, 500.0], ["cultist_mage", 10, 1000.0]],
]

var _dungeon: DungeonDef


func before_all() -> void:
	_dungeon = load(CRYPT_PATH) as DungeonDef


func test_all_dungeon_files_are_valid() -> void:
	var all_dungeons := ResourceScan.load_all_of_class(DUNGEON_DIRECTORY, DungeonDef)

	assert_gt(all_dungeons.size(), 0, "Keine DungeonDef-.tres unter %s" % DUNGEON_DIRECTORY)
	for dungeon in all_dungeons:
		assert_eq((dungeon as DungeonDef).validate(), [] as Array[String], dungeon.resource_path)


func test_the_crypt_is_the_migrated_dungeon_with_unlimited_tiers() -> void:
	assert_eq(_dungeon.id, "crypt")
	assert_eq(_dungeon.display_name, "Krypta")
	assert_eq(_dungeon.min_tier, 1)
	assert_eq(_dungeon.max_tier, 0, "0 = unbegrenzt")


func test_there_are_ten_waves_of_thirty_seconds_in_a_row() -> void:
	assert_eq(_dungeon.scripted_waves.size(), 10)
	for wave_index in _dungeon.scripted_waves.size():
		assert_eq(
			_dungeon.scripted_waves[wave_index].start_at_sec,
			30.0 * wave_index,
			"Welle %d" % wave_index
		)
		assert_eq(
			_dungeon.scripted_waves[wave_index].end_at_sec,
			30.0 * (wave_index + 1),
			"Welle %d" % wave_index
		)


func test_every_wave_spawns_the_enemies_counts_and_intervals_of_the_reference() -> void:
	for wave_index in EXPECTED_WAVES.size():
		var expected_entries: Array = EXPECTED_WAVES[wave_index]
		var wave := _dungeon.scripted_waves[wave_index]
		assert_eq(wave.spawns.size(), expected_entries.size(), "Welle %d" % wave_index)
		for entry_index in expected_entries.size():
			var expected_entry: Array = expected_entries[entry_index]
			var entry := wave.spawns[entry_index]
			var label := "Welle %d, Eintrag %d" % [wave_index, entry_index]
			assert_eq(entry.enemy_id, expected_entry[0], label)
			assert_eq(entry.count, expected_entry[1], label)
			assert_eq(entry.interval_ms, expected_entry[2], label)
			assert_false(entry.has_alive_limit(), label)


func test_the_run_ends_when_the_last_wave_has_ended_and_no_enemy_is_left() -> void:
	# endCondition: defeatAllEnemies, lastWaveEndsAtSec = MAX_WAVES * WAVE_DURATION_SEC = 300.
	assert_true(_dungeon.end_condition is DefeatAllEnemiesEndCondition)
	assert_eq((_dungeon.end_condition as DefeatAllEnemiesEndCondition).last_wave_ends_at_sec, 300.0)
