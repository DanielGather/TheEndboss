extends GutTest

# Zu `enrageAbilitySpeedMultiplier` und `enrageMovementSpeedMultiplier` (warlock.behavior.ts,
# TheIdle) gibt es in der Referenz keinen Test; alle Tests sind neu, die Erwartung von Hand
# gerechnet. Die Wut gilt ab `enrage_hp_ratio` (Phase 3, hier 25 %): Die Abklingzeiten der Angriffe
# werden mit `enrage_cooldown_multiplier` multipliziert, die Geschwindigkeit der Bewegung mit
# `enrage_movement_speed_multiplier` (2,5) und das Tempo des Zaubers mit
# `enrage_cast_speed_multiplier`; alle unabhängig voneinander. Der Faktor der Abklingzeit wirkt beim
# nächsten Neuansetzen eines Takts (der erste Abstand bleibt, wie er war). Eine Eigenheit der
# Referenz: Im Frame, der die Wut beginnt, läuft die Bewegung noch mit dem Tempo davor (sie kommt
# vor dem Phasenwechsel), die Angriffe schon mit der Wut.
#
# Aufbau: Der Boss wird mit einem Schritt von 0 ms "vorbereitet": Er wechselt in die gewünschte
# Phase und wählt sein Ziel, ohne dass Zeit vergeht. Dazu kommen Schritte zu 100 ms. Seed 1: Ziel
# (625,59; 322,64), Wunschrichtung (-0,8315; -0,5557).

const STEP_MS: float = 100.0


func _gameplay() -> WarlockGameplayConfig:
	var config := WarlockBossFixture.shooting_gameplay_config()
	return config


## Ein Boss, der durch 75 Schaden (Wut) oder 50 (Phase 2) vorbereitet ist (siehe oben).
func _prepared_boss(damage: float, gameplay: WarlockGameplayConfig = null) -> WarlockBossState:
	var boss := WarlockBossFixture.build(gameplay if gameplay != null else _gameplay())
	boss.take_damage(damage)
	WarlockBossFixture.step(boss, 0.0)
	return boss


func _steps(boss: WarlockBossState, count: int) -> void:
	for step in count:
		WarlockBossFixture.step(boss, STEP_MS)


# --- Bewegung ---


func test_in_the_enrage_the_boss_moves_2_5_times_as_fast() -> void:
	# Ein Schritt von 1000 ms bringt jede Achse auf die Wunschgeschwindigkeit: 500 statt 200 in der
	# Länge (Richtung (-0,8315; -0,5557)).
	var boss := _prepared_boss(75.0)
	assert_eq(boss.get_phase(), BossPhase.Phase.THREE)

	WarlockBossFixture.step(boss, 1000.0)

	assert_almost_eq(boss.get_velocity().length(), 500.0, 0.5)


func test_in_phase_two_the_boss_moves_at_the_normal_speed() -> void:
	var boss := _prepared_boss(50.0)
	assert_eq(boss.get_phase(), BossPhase.Phase.TWO)

	WarlockBossFixture.step(boss, 1000.0)

	assert_almost_eq(boss.get_velocity().length(), 200.0, 0.5)


func test_the_acceleration_scales_with_the_speed_in_the_enrage() -> void:
	# Grenze je Achse und Schritt zu 100 ms: 500 / 0,3 * 0,1 = 166,67 (normal: 66,67).
	var boss := _prepared_boss(75.0)

	WarlockBossFixture.step(boss, STEP_MS)

	assert_almost_eq(boss.get_velocity().x, -166.667, 0.01)
	assert_almost_eq(boss.get_velocity().y, -166.667, 0.01)


func test_the_movement_factor_comes_from_the_config() -> void:
	var gameplay := _gameplay()
	gameplay.phases.enrage_movement_speed_multiplier = 1.5
	var boss := _prepared_boss(75.0, gameplay)

	WarlockBossFixture.step(boss, 1000.0)

	assert_almost_eq(boss.get_velocity().length(), 300.0, 0.5)


func test_the_frame_that_enters_the_enrage_still_moves_at_the_old_speed() -> void:
	# Ohne Vorbereitung: Der erste Schritt (1000 ms) bewegt mit Tempo 200 (Phase 1), danach ist die
	# Phase 3; erst der zweite Schritt fährt mit 500. Der Boss schießt nicht (sonst bremste er für
	# den Schuss).
	var boss := WarlockBossFixture.build(WarlockBossFixture.wandering_gameplay_config())
	boss.take_damage(75.0)

	WarlockBossFixture.step(boss, 1000.0)
	assert_eq(boss.get_phase(), BossPhase.Phase.THREE)
	assert_almost_eq(boss.get_velocity().length(), 200.0, 0.5)

	WarlockBossFixture.step(boss, 1000.0)
	assert_almost_eq(boss.get_velocity().length(), 500.0, 0.5)


# --- Abklingzeiten der Angriffe ---


## Ein Boss mit allen drei Angriffen (Abklingzeit 1 s) und dem Faktor 0,6 der Wut.
func _boss_with_all_attacks(damage: float) -> WarlockBossState:
	var gameplay := _gameplay()
	gameplay.phases.enrage_cooldown_multiplier = 0.6
	gameplay.sweep_wall.enabled = true
	gameplay.sweep_wall.cooldown_s = 1.0
	gameplay.rotating_beams.enabled = true
	gameplay.rotating_beams.cooldown_s = 1.0
	return _prepared_boss(damage, gameplay)


func test_in_the_enrage_the_cooldown_of_the_orb_is_multiplied_after_its_cast() -> void:
	var gameplay := _gameplay()
	gameplay.phases.enrage_cooldown_multiplier = 0.6
	var boss := _prepared_boss(75.0, gameplay)

	_steps(boss, 10)

	assert_almost_eq(boss.get_attacks().orbs.get_ms_until_next_cast(), 600.0, 0.001)


func test_before_the_enrage_the_cooldown_of_the_orb_is_not_shortened() -> void:
	var gameplay := _gameplay()
	gameplay.phases.enrage_cooldown_multiplier = 0.6
	var boss := _prepared_boss(50.0, gameplay)

	_steps(boss, 10)

	assert_eq(boss.get_attacks().orbs.get_ms_until_next_cast(), 1000.0)


func test_in_the_enrage_the_cooldown_of_the_wall_is_multiplied_after_its_cast() -> void:
	# Die Wand beginnt im 10. Schritt (sie hat Vorrang vor der Kugel).
	var boss := _boss_with_all_attacks(75.0)

	_steps(boss, 10)

	assert_almost_eq(boss.get_attacks().wall.get_ms_until_next_cast(), 600.0, 0.001)


func test_in_the_enrage_the_cooldown_of_the_beams_is_multiplied_after_their_cast() -> void:
	# Die Wand startet zuerst, das Strahlenkreuz wartet; nach der Wand (49. Schritt, Vorwarnung 1,2 s
	# und Fahrt 27 Schritte) beginnt es im nächsten Schritt, die Uhr stand schon auf 0.
	var gameplay := _gameplay()
	gameplay.phases.enrage_cooldown_multiplier = 0.6
	gameplay.rotating_beams.enabled = true
	gameplay.rotating_beams.cooldown_s = 1.0
	var boss := _prepared_boss(75.0, gameplay)

	_steps(boss, 10)

	assert_almost_eq(boss.get_attacks().beams.get_ms_until_next_cast(), 600.0, 0.001)


func test_the_cooldown_factor_does_not_change_the_movement() -> void:
	var gameplay := _gameplay()
	gameplay.phases.enrage_cooldown_multiplier = 0.25
	gameplay.phases.enrage_movement_speed_multiplier = 1.0
	var boss := _prepared_boss(75.0, gameplay)

	WarlockBossFixture.step(boss, 1000.0)

	assert_almost_eq(boss.get_velocity().length(), 200.0, 0.5)


# --- Faktoren der neuen Wut (PRD Abschnitt 5) ---


func test_the_enrage_starts_exactly_at_the_enrage_ratio_and_stays() -> void:
	var boss := WarlockBossFixture.build(_gameplay())
	boss.take_damage(74.0)
	WarlockBossFixture.step(boss, 16.0)
	assert_false(boss.is_enraged())

	boss.take_damage(1.0)
	WarlockBossFixture.step(boss, 16.0)
	assert_true(boss.is_enraged())

	boss.heal(90.0)
	WarlockBossFixture.step(boss, 16.0)
	assert_true(boss.is_enraged())


func test_the_cast_animation_ends_sooner_in_the_enrage() -> void:
	# Bei Faktor 2 ist der Cast nach der halben Dauer vorbei; 0,6 der Dauer reichen in der Wut,
	# ohne Wut läuft er noch.
	var gameplay := _gameplay()
	gameplay.phases.enrage_cast_speed_multiplier = 2.0
	var visual := WarlockFixture.build_visual_config()
	var cast_ms := visual.get_cast_duration_ms()
	var calm := WarlockBossFixture.build(_gameplay(), visual)
	var enraged := WarlockBossFixture.build(gameplay, visual)
	enraged.take_damage(75.0)
	WarlockBossFixture.step(enraged, 0.0)
	calm.get_animation().trigger_cast()
	enraged.get_animation().trigger_cast()

	WarlockBossFixture.step(calm, cast_ms * 0.6)
	WarlockBossFixture.step(enraged, cast_ms * 0.6)

	assert_eq(calm.get_animation().state, WarlockAnimation.State.CAST)
	assert_eq(enraged.get_animation().state, WarlockAnimation.State.WALK)
