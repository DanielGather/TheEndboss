extends GutTest

# Zu `advancePhase` (warlock.behavior.ts, TheIdle) gibt es in der Referenz keinen Test; alle Tests
# sind neu, die Erwartung von Hand gerechnet. Der Phasenwechsel nach Leben: Schwellen 1, 0,75 und
# 0,3 bei 100 Leben (Phase 3 ist die Wut), "höchste erreichte Phase", der Wechsel erst in
# `advance`. Leben, Schaden und Heilung in `test_warlock_boss_state.gd`.


func _boss() -> WarlockBossState:
	return WarlockBossFixture.build()


func _step(boss: WarlockBossState) -> void:
	WarlockBossFixture.step(boss, 16.0)


# --- Phasenwechsel ---


func test_the_phase_stays_one_above_the_second_threshold() -> void:
	var boss := _boss()
	boss.take_damage(24.0)

	_step(boss)

	assert_eq(boss.get_phase(), BossPhase.Phase.ONE)


func test_the_phase_becomes_two_at_exactly_75_percent() -> void:
	var boss := _boss()
	boss.take_damage(25.0)

	_step(boss)

	assert_eq(boss.get_phase(), BossPhase.Phase.TWO)


func test_the_phase_stays_two_just_above_the_third_threshold() -> void:
	var boss := _boss()
	boss.take_damage(69.0)

	_step(boss)

	assert_eq(boss.get_phase(), BossPhase.Phase.TWO)


func test_the_phase_becomes_three_at_exactly_25_percent() -> void:
	var boss := _boss()
	boss.take_damage(75.0)

	_step(boss)

	assert_eq(boss.get_phase(), BossPhase.Phase.THREE)


func test_a_big_hit_skips_phase_two() -> void:
	# 100 auf 20 Leben in einem Treffer: gleich Phase 3.
	var boss := _boss()
	boss.take_damage(80.0)

	_step(boss)

	assert_eq(boss.get_phase(), BossPhase.Phase.THREE)


func test_the_phase_only_changes_when_the_boss_advances_not_with_the_damage() -> void:
	var boss := _boss()

	boss.take_damage(80.0)

	assert_eq(boss.get_phase(), BossPhase.Phase.ONE)


func test_a_reached_phase_is_kept_when_the_boss_heals() -> void:
	var boss := _boss()
	boss.take_damage(80.0)
	_step(boss)
	assert_eq(boss.get_phase(), BossPhase.Phase.THREE)

	boss.heal(70.0)
	_step(boss)

	assert_eq(boss.get_hp_fraction(), 0.9)
	assert_eq(boss.get_phase(), BossPhase.Phase.THREE)


func test_the_phases_follow_the_thresholds_of_the_config() -> void:
	var gameplay := WarlockFixture.build_gameplay_config()
	gameplay.phases.phase2_hp_ratio = 0.9
	gameplay.phases.enrage_hp_ratio = 0.6
	var boss := WarlockBossFixture.build(gameplay)
	boss.take_damage(10.0)
	_step(boss)
	assert_eq(boss.get_phase(), BossPhase.Phase.TWO)

	boss.take_damage(30.0)
	_step(boss)

	assert_eq(boss.get_phase(), BossPhase.Phase.THREE)


func test_the_thresholds_are_fractions_of_the_maximum_health() -> void:
	# 250 Leben: 75 % sind 187,5, also 62,5 Schaden.
	var gameplay := WarlockFixture.build_gameplay_config()
	gameplay.max_hp = 250.0
	var boss := WarlockBossFixture.build(gameplay)
	boss.take_damage(62.0)
	_step(boss)
	assert_eq(boss.get_phase(), BossPhase.Phase.ONE)

	boss.take_damage(0.5)
	_step(boss)

	assert_eq(boss.get_phase(), BossPhase.Phase.TWO)
