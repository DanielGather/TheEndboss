extends GutTest

# Zu getPhaseByHpPercent (bossPhase.utils.ts, TheIdle) gibt es in der Referenz keinen Test; alle
# Tests sind neu, die Erwartung ist von Hand aus den Schwellen des Warlock gerechnet: Phase 1 ab
# 1,0, Phase 2 ab 0,7, Phase 3 ab 0,25 (`hp / max_hp <= Schwelle`, höchste passende Phase gewinnt).


func _warlock_phases() -> Array[HpThresholdPhase]:
	var phases: Array[HpThresholdPhase] = [
		HpThresholdPhase.create(BossPhase.Phase.ONE, 1.0),
		HpThresholdPhase.create(BossPhase.Phase.TWO, 0.7),
		HpThresholdPhase.create(BossPhase.Phase.THREE, 0.25),
	]
	return phases


func test_full_health_is_phase_one() -> void:
	assert_eq(BossPhase.get_phase_by_hp_percent(1.0, _warlock_phases()), BossPhase.Phase.ONE)


func test_just_above_the_second_threshold_is_still_phase_one() -> void:
	assert_eq(BossPhase.get_phase_by_hp_percent(0.71, _warlock_phases()), BossPhase.Phase.ONE)


func test_exactly_on_the_second_threshold_is_phase_two() -> void:
	assert_eq(BossPhase.get_phase_by_hp_percent(0.7, _warlock_phases()), BossPhase.Phase.TWO)


func test_between_the_thresholds_is_phase_two() -> void:
	assert_eq(BossPhase.get_phase_by_hp_percent(0.5, _warlock_phases()), BossPhase.Phase.TWO)
	assert_eq(BossPhase.get_phase_by_hp_percent(0.26, _warlock_phases()), BossPhase.Phase.TWO)


func test_exactly_on_the_third_threshold_is_phase_three() -> void:
	assert_eq(BossPhase.get_phase_by_hp_percent(0.25, _warlock_phases()), BossPhase.Phase.THREE)


func test_low_and_no_health_are_phase_three() -> void:
	assert_eq(BossPhase.get_phase_by_hp_percent(0.1, _warlock_phases()), BossPhase.Phase.THREE)
	assert_eq(BossPhase.get_phase_by_hp_percent(0.0, _warlock_phases()), BossPhase.Phase.THREE)


func test_the_order_of_the_list_does_not_matter() -> void:
	var shuffled: Array[HpThresholdPhase] = [
		HpThresholdPhase.create(BossPhase.Phase.THREE, 0.25),
		HpThresholdPhase.create(BossPhase.Phase.ONE, 1.0),
		HpThresholdPhase.create(BossPhase.Phase.TWO, 0.7),
	]

	assert_eq(BossPhase.get_phase_by_hp_percent(0.9, shuffled), BossPhase.Phase.ONE)
	assert_eq(BossPhase.get_phase_by_hp_percent(0.5, shuffled), BossPhase.Phase.TWO)
	assert_eq(BossPhase.get_phase_by_hp_percent(0.2, shuffled), BossPhase.Phase.THREE)


func test_the_list_is_not_reordered() -> void:
	var shuffled: Array[HpThresholdPhase] = [
		HpThresholdPhase.create(BossPhase.Phase.THREE, 0.25),
		HpThresholdPhase.create(BossPhase.Phase.ONE, 1.0),
	]

	BossPhase.get_phase_by_hp_percent(0.5, shuffled)

	assert_eq(shuffled[0].phase, BossPhase.Phase.THREE)
	assert_eq(shuffled[1].phase, BossPhase.Phase.ONE)


func test_above_every_threshold_the_lowest_listed_phase_applies() -> void:
	# Wie die Referenz (`byPhaseDescending[last]?.phase`): Die Liste kennt Phase 1 nicht, also gilt
	# bei 90 % Leben die niedrigste genannte Phase, Phase 2.
	var without_phase_one: Array[HpThresholdPhase] = [
		HpThresholdPhase.create(BossPhase.Phase.TWO, 0.7),
		HpThresholdPhase.create(BossPhase.Phase.THREE, 0.25),
	]

	assert_eq(BossPhase.get_phase_by_hp_percent(0.9, without_phase_one), BossPhase.Phase.TWO)


func test_an_empty_list_is_phase_one() -> void:
	var no_phases: Array[HpThresholdPhase] = []

	assert_eq(BossPhase.get_phase_by_hp_percent(0.5, no_phases), BossPhase.Phase.ONE)


func test_phases_use_their_own_thresholds_not_fixed_numbers() -> void:
	var tougher: Array[HpThresholdPhase] = [
		HpThresholdPhase.create(BossPhase.Phase.ONE, 1.0),
		HpThresholdPhase.create(BossPhase.Phase.TWO, 0.9),
		HpThresholdPhase.create(BossPhase.Phase.THREE, 0.6),
	]

	assert_eq(BossPhase.get_phase_by_hp_percent(0.85, tougher), BossPhase.Phase.TWO)
	assert_eq(BossPhase.get_phase_by_hp_percent(0.6, tougher), BossPhase.Phase.THREE)


# --- Höchste erreichte Phase ---


func test_the_boss_keeps_a_phase_it_has_reached_when_it_heals() -> void:
	# Phase 3 erreicht, dann auf 80 % geheilt: Der Leben-Bruchteil allein gäbe Phase 1.
	var reached := BossPhase.advance(BossPhase.Phase.THREE, 0.8, _warlock_phases())

	assert_eq(reached, BossPhase.Phase.THREE)


func test_the_boss_moves_up_when_the_health_drops() -> void:
	assert_eq(BossPhase.advance(BossPhase.Phase.ONE, 0.7, _warlock_phases()), BossPhase.Phase.TWO)
	assert_eq(
		BossPhase.advance(BossPhase.Phase.TWO, 0.25, _warlock_phases()), BossPhase.Phase.THREE
	)


func test_a_big_hit_skips_a_phase_without_stopping_at_it() -> void:
	# Von 100 % auf 20 % in einem Schritt: gleich Phase 3.
	assert_eq(BossPhase.advance(BossPhase.Phase.ONE, 0.2, _warlock_phases()), BossPhase.Phase.THREE)


func test_the_phase_stays_when_the_health_is_unchanged() -> void:
	assert_eq(BossPhase.advance(BossPhase.Phase.TWO, 0.5, _warlock_phases()), BossPhase.Phase.TWO)


func test_the_threshold_keeps_its_phase_and_value() -> void:
	var threshold := HpThresholdPhase.create(BossPhase.Phase.TWO, 0.7)

	assert_eq(threshold.phase, BossPhase.Phase.TWO)
	assert_eq(threshold.hp_threshold, 0.7)
