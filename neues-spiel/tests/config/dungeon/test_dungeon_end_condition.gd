extends GutTest

# Zu `DungeonEndCondition` (waveTypes.ts, TheIdle: Union aus `survivalTimer`, `playerDeath` und
# `defeatAllEnemies`) und `checkEndCondition` (DungeonWorld.ts) gibt es in der Referenz keinen
# Test; alle Tests sind neu. Die Union ist hier eine abstrakte Basis mit einer Klasse je Art
# (Regel 4); die Frage "ist der Lauf zu Ende?" ist eine Methode, kein Vergleich des Typ-Texts. Die
# Config nutzt heute nur `DefeatAllEnemiesEndCondition`. Der Tod der Figur beendet jeden Lauf, das
# entscheidet der Lauf selbst (`beginDeath` in der Referenz), nicht die Endbedingung.


func _survival_timer(duration_sec: float) -> SurvivalTimerEndCondition:
	var condition := SurvivalTimerEndCondition.new()
	condition.duration_sec = duration_sec
	return condition


func _defeat_all(last_wave_ends_at_sec: float) -> DefeatAllEnemiesEndCondition:
	var condition := DefeatAllEnemiesEndCondition.new()
	condition.last_wave_ends_at_sec = last_wave_ends_at_sec
	return condition


func test_a_fresh_timer_and_defeat_all_condition_are_invalid() -> void:
	assert_false(SurvivalTimerEndCondition.new().validate().is_empty())
	assert_false(DefeatAllEnemiesEndCondition.new().validate().is_empty())


func test_the_player_death_condition_has_nothing_to_set_and_is_valid() -> void:
	assert_eq(PlayerDeathEndCondition.new().validate(), [] as Array[String])


func test_a_timer_or_defeat_all_condition_needs_a_time_above_zero() -> void:
	for invalid_time: float in [0.0, -1.0, NAN, INF]:
		assert_string_contains(
			" ".join(_survival_timer(invalid_time).validate()), "duration_sec", "%s" % invalid_time
		)
		assert_string_contains(
			" ".join(_defeat_all(invalid_time).validate()),
			"last_wave_ends_at_sec",
			"%s" % invalid_time
		)

	assert_eq(_survival_timer(300.0).validate(), [] as Array[String])
	assert_eq(_defeat_all(300.0).validate(), [] as Array[String])


func test_the_timer_ends_the_run_at_its_duration() -> void:
	var condition := _survival_timer(300.0)

	assert_false(condition.is_met(299.9, 5))
	assert_true(condition.is_met(300.0, 5))
	assert_true(condition.is_met(301.0, 0))


func test_defeat_all_waits_for_the_last_wave_to_end_before_it_looks_at_the_enemies() -> void:
	var condition := _defeat_all(300.0)

	assert_false(condition.is_met(100.0, 0), "vor dem Ende der letzten Welle")
	assert_false(condition.is_met(299.9, 0))
	assert_true(condition.is_met(300.0, 0))


func test_defeat_all_needs_no_enemy_alive() -> void:
	var condition := _defeat_all(300.0)

	assert_false(condition.is_met(300.0, 1))
	assert_false(condition.is_met(500.0, 12))
	assert_true(condition.is_met(500.0, 0))


func test_the_player_death_condition_is_never_met_by_time_or_enemies() -> void:
	var condition := PlayerDeathEndCondition.new()

	assert_false(condition.is_met(10000.0, 0))
	assert_false(condition.is_met(0.0, 99))


func _wave_ending_at(end_sec: float) -> DungeonWaveDef:
	var wave := DungeonWaveDef.new()
	wave.start_at_sec = 0.0
	wave.end_at_sec = end_sec
	return wave


func test_defeat_all_wants_every_wave_to_end_by_its_last_wave_time() -> void:
	var condition := _defeat_all(60.0)

	assert_eq(
		condition.find_wave_problems([_wave_ending_at(30.0), _wave_ending_at(60.0)]),
		[] as Array[String]
	)

	var problems := condition.find_wave_problems([_wave_ending_at(30.0), _wave_ending_at(61.0)])
	assert_eq(problems.size(), 1)
	assert_string_contains(problems[0], "waves[1]")


func test_defeat_all_does_not_accept_a_wave_without_an_end() -> void:
	var problems := _defeat_all(60.0).find_wave_problems([_wave_ending_at(INF)])

	assert_eq(problems.size(), 1)
	assert_string_contains(problems[0], "waves[0] hat kein Ende")


func test_the_other_conditions_have_no_wish_for_the_waves() -> void:
	var waves: Array[DungeonWaveDef] = [_wave_ending_at(INF), _wave_ending_at(1000.0)]

	assert_eq(_survival_timer(10.0).find_wave_problems(waves), [] as Array[String])
	assert_eq(PlayerDeathEndCondition.new().find_wave_problems(waves), [] as Array[String])
