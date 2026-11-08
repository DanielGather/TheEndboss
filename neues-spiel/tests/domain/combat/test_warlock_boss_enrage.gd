extends GutTest

# Zu `enrageAbilitySpeedMultiplier` und `enrageMovementSpeedMultiplier` (warlock.behavior.ts,
# TheIdle) gibt es in der Referenz keinen Test; alle Tests sind neu, die Erwartung von Hand
# gerechnet. Die Wut gilt ab Phase 3: Alle Abstände der Fähigkeiten werden durch
# `enrage_cooldown_multiplier` (hier 0,5) geteilt, die Geschwindigkeit der Bewegung wird mit
# `enrage_movement_speed_multiplier` (2,5) multipliziert; beide unabhängig. Der Abstand wirkt beim
# nächsten Neuansetzen eines Takts (der erste Abstand bleibt, wie er war). Eine Eigenheit der
# Referenz: Im Frame, der Phase 3 beginnt, läuft die Bewegung noch mit dem Tempo von Phase 2 (sie
# kommt vor dem Phasenwechsel), die Fähigkeiten schon mit der Wut.
#
# Aufbau: Der Boss wird mit einem Schritt von 0 ms "vorbereitet": Er wechselt in die gewünschte
# Phase, wählt sein Ziel, und die Welle (Phase 2) und die erste Säule (Phase 3) werden gleich
# ausgelöst, ohne dass Zeit vergeht. Dazu kommen Schritte zu 100 ms. Seed 1: Ziel (625,59; 322,64),
# Wunschrichtung (-0,8315; -0,5557).

const STEP_MS: float = 100.0


func _gameplay() -> WarlockGameplayConfig:
	var config := WarlockBossFixture.shooting_gameplay_config()
	config.wave.damage = 0.0
	return config


## Ein Boss, der durch 75 Schaden (Phase 3) oder 50 (Phase 2) vorbereitet ist (siehe oben).
func _prepared_boss(damage: float, gameplay: WarlockGameplayConfig = null) -> WarlockBossState:
	var boss := WarlockBossFixture.build(gameplay if gameplay != null else _gameplay())
	boss.take_damage(damage)
	WarlockBossFixture.step(boss, 0.0)
	return boss


func _steps(boss: WarlockBossState, count: int) -> void:
	for step in count:
		WarlockBossFixture.step(boss, STEP_MS)


# --- Bewegung ---


func test_in_phase_three_the_boss_moves_2_5_times_as_fast() -> void:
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


func test_the_acceleration_scales_with_the_speed_in_phase_three() -> void:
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


func test_the_frame_that_enters_phase_three_still_moves_at_the_old_speed() -> void:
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


func test_the_ability_factor_does_not_change_the_movement() -> void:
	var gameplay := _gameplay()
	gameplay.phases.enrage_cooldown_multiplier = 0.25
	gameplay.phases.enrage_movement_speed_multiplier = 1.0
	var boss := _prepared_boss(75.0, gameplay)

	WarlockBossFixture.step(boss, 1000.0)

	assert_almost_eq(boss.get_velocity().length(), 200.0, 0.5)


# --- Geschoss ---


func test_in_phase_three_the_next_bolt_comes_after_half_the_interval() -> void:
	# Takt 1 s: Der erste Abstand bleibt 1000 ms, nach dem ersten Schuss (10. Schritt) ist der
	# nächste 1000 / 2 = 500 ms.
	var boss := _prepared_boss(75.0)
	assert_eq(
		boss.get_bolt_ability().get_ms_until_next_bolt(),
		1000.0,
		"der erste Abstand gilt unverändert"
	)

	_steps(boss, 10)

	assert_eq(boss.get_bolt_ability().get_ms_until_next_bolt(), 500.0)


func test_before_phase_three_the_bolt_interval_is_not_shortened() -> void:
	var boss := _prepared_boss(50.0)

	_steps(boss, 10)

	assert_eq(boss.get_bolt_ability().get_ms_until_next_bolt(), 1000.0)


func test_the_ability_factor_comes_from_the_config_for_bolts() -> void:
	var gameplay := _gameplay()
	gameplay.phases.enrage_cooldown_multiplier = 0.25
	var boss := _prepared_boss(75.0, gameplay)

	_steps(boss, 10)

	assert_eq(boss.get_bolt_ability().get_ms_until_next_bolt(), 250.0)


# --- Welle ---


func test_in_phase_three_the_waves_come_every_one_and_a_half_seconds() -> void:
	# Die Welle des Vorbereitens (Phase 3, Schritt 0 ms) setzt den Takt auf 3000 / 2 = 1500 ms: 14
	# Schritte lassen noch 100, der 15. löst die zweite Welle aus.
	var boss := _prepared_boss(75.0)
	assert_eq(boss.get_wave_ability().get_waves().size(), 1)

	_steps(boss, 14)
	assert_eq(boss.get_wave_ability().get_waves().size(), 1)

	_steps(boss, 1)
	assert_eq(boss.get_wave_ability().get_waves().size(), 2)


func test_in_phase_two_the_waves_come_every_three_seconds() -> void:
	var boss := _prepared_boss(50.0)
	assert_eq(boss.get_wave_ability().get_waves().size(), 1)

	_steps(boss, 29)
	assert_eq(boss.get_wave_ability().get_waves().size(), 1)

	_steps(boss, 1)
	assert_eq(boss.get_wave_ability().get_waves().size(), 2)


# --- Säulen ---


func test_in_phase_three_the_pillars_come_every_125_ms() -> void:
	# Takt 0,25 s geteilt durch 2: Nach der ersten Säule (Vorbereiten) bleiben 125 ms: Der erste
	# Schritt zu 100 ms lässt 25, der zweite löst die nächste Säule aus (ohne Wut erst der dritte:
	# 250, 150, 50, -50).
	var boss := _prepared_boss(75.0)
	assert_eq(boss.get_pillar_ability().get_zones().size(), 1)

	_steps(boss, 1)
	assert_eq(boss.get_pillar_ability().get_zones().size(), 1)

	_steps(boss, 1)
	assert_eq(boss.get_pillar_ability().get_zones().size(), 2)


func test_the_ability_factor_comes_from_the_config_for_pillars() -> void:
	# Faktor 1: wie ohne Wut, die zweite Säule im dritten Schritt (Zähler 250, 150, 50, -50).
	var gameplay := _gameplay()
	gameplay.phases.enrage_cooldown_multiplier = 1.0
	var boss := _prepared_boss(75.0, gameplay)

	_steps(boss, 2)
	assert_eq(boss.get_pillar_ability().get_zones().size(), 1)

	_steps(boss, 1)
	assert_eq(boss.get_pillar_ability().get_zones().size(), 2)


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
