extends GutTest

# Neu (PRD Damage-Meter, Etappe 4): Im Boss-Kampf misst der `BossDamageRecorder` am getroffenen Ziel
# vor und nach dem Treffer das Leben und was sein Schild bisher geschluckt hat (`TargetHealth`).
# Effektiv ist das verlorene Leben plus der geschluckte Schild (E4, E12), Overkill der Rest des
# Schadens (über das Restleben hinaus oder an einer Phasengrenze verpufft). Ein Schild, das im
# selben Schlag wiederkommt (Deathknight), versteckt den Treffer nicht; ein Ziel, das nach dem Tod
# wieder voll ist (Übungsziel), auch nicht.

const TOLERANCE: float = 0.0001


func _between(before: TargetHealth, after: TargetHealth, dealt: float) -> DamageTaken:
	return TargetHealth.damage_between(before, after, dealt)


func test_life_lost_is_effective_without_overkill() -> void:
	var taken := _between(
		TargetHealth.create(100.0, 0.0, 0), TargetHealth.create(70.0, 0.0, 0), 30.0
	)

	assert_true(taken.landed)
	assert_eq(taken.life_lost, 30.0)
	assert_eq(taken.shield_absorbed, 0.0)
	assert_eq(taken.overkill, 0.0)
	assert_false(taken.killed)


func test_a_kill_counts_the_rest_life_and_the_overkill() -> void:
	var taken := _between(TargetHealth.create(20.0, 0.0, 0), TargetHealth.create(0.0, 0.0, 1), 50.0)

	assert_eq(taken.get_effective(), 20.0)
	assert_eq(taken.overkill, 30.0)
	assert_true(taken.killed)


func test_the_shield_counts_as_effective() -> void:
	var taken := _between(
		TargetHealth.create(100.0, 10.0, 0), TargetHealth.create(80.0, 60.0, 0), 70.0
	)

	assert_eq(taken.shield_absorbed, 50.0)
	assert_eq(taken.life_lost, 20.0)
	assert_eq(taken.get_effective(), 70.0)
	assert_eq(taken.overkill, 0.0)


func test_a_shield_that_returns_in_the_same_hit_still_counts_what_it_absorbed() -> void:
	# Das volle Schild (50) bricht, das Leben fällt von 100 auf 70 (Schwelle), das Schild kommt voll
	# wieder: Es steht wie vorher, geschluckt hat es trotzdem 50.
	var taken := _between(
		TargetHealth.create(100.0, 0.0, 0), TargetHealth.create(70.0, 50.0, 0), 80.0
	)

	assert_eq(taken.shield_absorbed, 50.0)
	assert_eq(taken.life_lost, 30.0)
	assert_eq(taken.overkill, 0.0)


func test_a_target_that_refills_after_its_death_counts_the_rest_life() -> void:
	# Übungsziel: 10 Leben übrig, ein Treffer mit 30 besiegt es, danach ist es wieder voll (100).
	var taken := _between(
		TargetHealth.create(10.0, 0.0, 2), TargetHealth.create(100.0, 0.0, 3), 30.0
	)

	assert_true(taken.killed)
	assert_eq(taken.life_lost, 10.0)
	assert_eq(taken.overkill, 20.0)


func test_a_vanished_target_lost_its_rest_life_without_a_kill() -> void:
	# Ein Kettenglied mit 15 Leben reißt (es ist danach kein Ziel mehr), ein Kill ist es nicht.
	var taken := _between(TargetHealth.create(15.0, 0.0, 0), TargetHealth.create(0.0, 0.0, 0), 40.0)

	assert_false(taken.killed)
	assert_eq(taken.life_lost, 15.0)
	assert_eq(taken.overkill, 25.0)


func test_damage_lost_at_a_phase_floor_is_overkill() -> void:
	# Das Leben sinkt höchstens bis zur Schwelle (60), der Rest des Treffers verpufft.
	var taken := _between(
		TargetHealth.create(70.0, 0.0, 0), TargetHealth.create(60.0, 0.0, 0), 50.0
	)

	assert_eq(taken.get_effective(), 10.0)
	assert_eq(taken.overkill, 40.0)


func test_a_hit_that_changes_nothing_did_not_land() -> void:
	var taken := _between(
		TargetHealth.create(60.0, 0.0, 0), TargetHealth.create(60.0, 0.0, 0), 50.0
	)

	assert_false(taken.landed)
	assert_eq(taken.get_effective(), 0.0)
	assert_eq(taken.overkill, 0.0)


func test_negative_values_count_as_zero() -> void:
	var health := TargetHealth.create(-5.0, -1.0, -2)

	assert_eq(health.life, 0.0)
	assert_eq(health.shield_absorbed_total, 0.0)
	assert_eq(health.kill_count, 0)
