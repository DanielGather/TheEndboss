extends GutTest

# Die Prüfungen von `DungeonDef.validate()` (Regel 8) an einem kleinen, gültigen Dungeon aus
# `DungeonConfigFixture`, den ein Test gezielt kaputt macht. Wellen und Endbedingung waren bis
# PRD_Dungeon_Skalierung Teil der `DungeonConfig`; ihre Prüfungen sind unverändert hierher gezogen.
# Die Werte des echten Dungeons prüft `test_dungeon_def.gd`.


func _problems_of(dungeon: DungeonDef) -> String:
	return " ".join(dungeon.validate())


func test_a_small_valid_dungeon_has_no_problems() -> void:
	assert_eq(DungeonConfigFixture.build_dungeon().validate(), [] as Array[String])


func test_a_fresh_dungeon_is_invalid() -> void:
	assert_false(DungeonDef.new().validate().is_empty())


func test_waves_are_required_and_a_problem_of_a_wave_is_reported_with_its_position() -> void:
	var dungeon := DungeonConfigFixture.build_dungeon()
	dungeon.scripted_waves = [] as Array[DungeonWaveDef]
	assert_string_contains(_problems_of(dungeon), "scripted_waves")

	dungeon = DungeonConfigFixture.build_dungeon()
	var broken_wave := DungeonConfigFixture.build_wave(30.0, 60.0)
	broken_wave.spawns = [] as Array[WaveSpawnEntryDef]
	dungeon.scripted_waves = (
		[DungeonConfigFixture.build_wave(0.0, 30.0), broken_wave] as Array[DungeonWaveDef]
	)
	assert_string_contains(_problems_of(dungeon), "scripted_waves[1]: spawns")

	dungeon.scripted_waves = [null] as Array[DungeonWaveDef]
	assert_string_contains(_problems_of(dungeon), "scripted_waves[0]")


func test_an_end_condition_is_required_and_its_problems_are_reported() -> void:
	var dungeon := DungeonConfigFixture.build_dungeon()
	dungeon.end_condition = null
	assert_string_contains(_problems_of(dungeon), "end_condition")

	dungeon.end_condition = DefeatAllEnemiesEndCondition.new()
	assert_string_contains(_problems_of(dungeon), "end_condition: last_wave_ends_at_sec")


func test_defeat_all_must_not_end_before_the_last_wave_ends() -> void:
	var dungeon := DungeonConfigFixture.build_dungeon()
	var condition := DefeatAllEnemiesEndCondition.new()
	condition.last_wave_ends_at_sec = 59.0
	dungeon.end_condition = condition

	assert_string_contains(_problems_of(dungeon), "end_condition")

	condition.last_wave_ends_at_sec = 60.0
	assert_eq(dungeon.validate(), [] as Array[String])


func test_defeat_all_needs_waves_with_an_end() -> void:
	var dungeon := DungeonConfigFixture.build_dungeon()
	var endless_wave := DungeonConfigFixture.build_wave(0.0, INF)
	dungeon.scripted_waves = [endless_wave] as Array[DungeonWaveDef]

	assert_string_contains(_problems_of(dungeon), "end_condition")


func test_other_end_conditions_do_not_care_about_the_wave_ends() -> void:
	var dungeon := DungeonConfigFixture.build_dungeon()
	var timer := SurvivalTimerEndCondition.new()
	timer.duration_sec = 10.0
	dungeon.end_condition = timer
	assert_eq(dungeon.validate(), [] as Array[String])

	dungeon.end_condition = PlayerDeathEndCondition.new()
	assert_eq(dungeon.validate(), [] as Array[String])
