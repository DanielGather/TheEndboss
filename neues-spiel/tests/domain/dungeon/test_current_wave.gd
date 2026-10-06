extends GutTest

# Portiert aus currentWave.test.ts (TheIdle, features/dungeon/model/), 8 Tests. Die Wellen der
# Tests haben keine Spawn-Einträge (`spawns: []` der Referenz); nur Start und Ende zählen. Eine
# Welle ohne `endAtSec` der Referenz ist hier `end_at_sec = INF`.


func _wave(start_sec: float, end_sec: float) -> DungeonWaveDef:
	var wave := DungeonWaveDef.new()
	wave.start_at_sec = start_sec
	wave.end_at_sec = end_sec
	return wave


func _three_waves() -> Array[DungeonWaveDef]:
	return [_wave(0.0, 30.0), _wave(30.0, 60.0), _wave(60.0, 90.0)]


func test_returns_0_when_no_wave_has_started_yet() -> void:
	assert_eq(CurrentWave.get_number(_three_waves(), -5.0), 0)


func test_returns_0_for_an_empty_wave_list() -> void:
	var no_waves: Array[DungeonWaveDef] = []

	assert_eq(CurrentWave.get_number(no_waves, 100.0), 0)


func test_returns_wave_1_right_at_the_runs_start() -> void:
	assert_eq(CurrentWave.get_number(_three_waves(), 0.0), 1)


func test_returns_wave_1_mid_way_through_the_first_wave() -> void:
	assert_eq(CurrentWave.get_number(_three_waves(), 15.0), 1)


func test_switches_to_wave_2_exactly_at_its_start() -> void:
	assert_eq(CurrentWave.get_number(_three_waves(), 30.0), 2)


func test_returns_the_last_wave_once_past_its_start_regardless_of_its_end() -> void:
	# Wellen dürfen sich überlappen (PRD 6.2, additiv): "aktuell" ist die zuletzt gestartete.
	assert_eq(CurrentWave.get_number(_three_waves(), 65.0), 3)


func test_keeps_returning_the_last_wave_after_the_configured_timeline_ends() -> void:
	assert_eq(CurrentWave.get_number(_three_waves(), 500.0), 3)


func test_picks_the_later_starting_wave_among_two_overlapping_waves() -> void:
	var overlapping: Array[DungeonWaveDef] = [_wave(0.0, 40.0), _wave(20.0, 60.0)]

	assert_eq(CurrentWave.get_number(overlapping, 25.0), 2)


# --- Zusätze (nicht in der Referenz) ---


func test_a_wave_just_before_its_start_is_not_current_yet() -> void:
	assert_eq(CurrentWave.get_number(_three_waves(), 29.999), 1)


func test_the_number_is_one_based_in_list_order_not_sorted_by_time() -> void:
	# Die Referenz zählt die Liste durch und nimmt die zuletzt gefundene gestartete Welle.
	var unsorted: Array[DungeonWaveDef] = [_wave(60.0, 90.0), _wave(0.0, 30.0)]

	assert_eq(CurrentWave.get_number(unsorted, 10.0), 2)
	assert_eq(CurrentWave.get_number(unsorted, 70.0), 2)
