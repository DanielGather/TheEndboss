extends GutTest

# Zur Feuerwand im Zusammenspiel mit dem Boss (PRD Warlock-Mechaniken, Abschnitte 5, 6 und 10) gibt
# es keine Referenz in TheIdle: alle Tests sind neu, die Erwartung von Hand gerechnet. Der Boss
# steht praktisch still bei (900, 506) und greift sonst nicht an (`quiet_gameplay_config`); Wand und
# Kugel haben eine Abklingzeit von 1 s, die Vorwarnung der Wand dauert 1,2 s, die Fahrt 27 Schritte
# (siehe test_sweep_wall_ability_hits.gd). Schritte zu 100 ms: Beide wollen im 10. Schritt starten.
# Phase 2 (Fixture: bei 70 % Leben) erreicht der Boss mit 40 Schaden.

const STEP_MS: float = 100.0


func _gameplay() -> WarlockGameplayConfig:
	var config := WarlockBossFixture.quiet_gameplay_config()
	config.sweep_wall.enabled = true
	config.sweep_wall.cooldown_s = 1.0
	config.arcane_orb.enabled = true
	config.arcane_orb.cooldown_s = 1.0
	return config


func _boss(damage: float, gameplay: WarlockGameplayConfig = null) -> WarlockBossState:
	var boss := WarlockBossFixture.build(gameplay if gameplay != null else _gameplay())
	boss.take_damage(damage)
	WarlockBossFixture.step(boss, 0.0)
	return boss


func _steps(boss: WarlockBossState, count: int, player: CircleHitbox = null) -> float:
	var damage := 0.0
	for step in count:
		damage += WarlockBossFixture.step(boss, STEP_MS, player)
	return damage


func test_in_phase_one_there_is_no_wall() -> void:
	var boss := _boss(0.0)

	_steps(boss, 40)

	assert_eq(boss.get_attacks().wall.get_state(), SweepWallAbility.State.IDLE)
	assert_gt(boss.get_attacks().orbs.get_orbs().size(), 0, "die Kugel schon")


func test_in_phase_two_the_wall_comes_and_the_boss_casts() -> void:
	var boss := _boss(40.0)
	assert_eq(boss.get_phase(), BossPhase.Phase.TWO)

	_steps(boss, 10)

	assert_eq(boss.get_attacks().wall.get_state(), SweepWallAbility.State.TELEGRAPH)
	assert_eq(boss.get_animation().state, WarlockAnimation.State.CAST)


func test_no_orb_starts_during_the_telegraph_and_the_sweep() -> void:
	# Die Wand startet im 10. Schritt, im selben Schritt wäre auch die Kugel fällig. Solange die
	# Wand läuft (Schritt 10 bis 48, im 49. ist sie weg), entsteht keine Kugel.
	var boss := _boss(40.0)

	for step in 38:
		_steps(boss, 1)
		assert_eq(boss.get_attacks().orbs.get_orbs().size(), 0, "Schritt %d" % (step + 1))
		assert_false(boss.get_attacks().orbs.is_casting())


func test_the_orb_starts_as_soon_as_the_wall_is_gone() -> void:
	var boss := _boss(40.0)
	_steps(boss, 48)
	assert_eq(boss.get_attacks().wall.get_state(), SweepWallAbility.State.SWEEPING)
	_steps(boss, 1)
	assert_eq(boss.get_attacks().wall.get_state(), SweepWallAbility.State.IDLE)

	_steps(boss, 1)

	assert_true(
		boss.get_attacks().orbs.is_casting() or boss.get_attacks().orbs.get_orbs().size() > 0
	)


func test_orbs_already_in_the_air_keep_flying_while_the_wall_runs() -> void:
	# Die Kugel ist schon unterwegs, die Figur steht weit weg: Die Wand startet und die Kugel fliegt
	# weiter (mehr als eine Sekunde).
	var gameplay := _gameplay()
	gameplay.sweep_wall.cooldown_s = 1.3
	var boss := _boss(40.0, gameplay)
	var far_player := WarlockBossFixture.player_at(Vector2(1700.0, 900.0))
	_steps(boss, 12, far_player)
	var first_orb := boss.get_attacks().orbs.get_orbs()[0]
	var position_before := first_orb.position

	_steps(boss, 3, far_player)

	assert_eq(boss.get_attacks().wall.get_state(), SweepWallAbility.State.TELEGRAPH)
	assert_ne(first_orb.position, position_before)


func test_the_wall_waits_while_an_orb_is_being_cast() -> void:
	# Die Kugel (Abklingzeit 1 s) beginnt im 10. Schritt ihren Zauber; die Wand (1,05 s) wäre im 11.
	# Schritt fällig und wartet, bis die Kugel frei ist (250 ms nach dem Beginn).
	var gameplay := _gameplay()
	gameplay.sweep_wall.cooldown_s = 1.05
	var boss := _boss(40.0, gameplay)

	_steps(boss, 11)
	assert_true(
		boss.get_attacks().orbs.is_casting() or boss.get_attacks().orbs.get_orbs().size() > 0
	)
	assert_eq(boss.get_attacks().wall.get_state(), SweepWallAbility.State.IDLE)

	_steps(boss, 3)

	assert_eq(boss.get_attacks().wall.get_state(), SweepWallAbility.State.TELEGRAPH)


func test_in_the_enrage_the_wall_is_available_whatever_the_minimum_phase() -> void:
	var gameplay := _gameplay()
	gameplay.sweep_wall.min_phase = 9
	var calm := _boss(40.0, gameplay)
	var enraged := _boss(75.0, gameplay)

	_steps(calm, 10)
	_steps(enraged, 10)

	assert_eq(calm.get_attacks().wall.get_state(), SweepWallAbility.State.IDLE)
	assert_eq(enraged.get_attacks().wall.get_state(), SweepWallAbility.State.TELEGRAPH)


func test_the_wall_damage_reaches_the_player_through_advance() -> void:
	# Figur bei x = 600: Die Wand (von links oder rechts) erreicht sie; jede Seite trifft einmal.
	var boss := _boss(40.0)
	var player := WarlockBossFixture.player_at(Vector2(600.0, 150.0))

	var damage := _steps(boss, 49, player)

	assert_eq(damage, 30.0)


func test_the_telegraph_factor_of_the_enrage_shortens_the_warning() -> void:
	var gameplay := _gameplay()
	gameplay.phases.enrage_telegraph_multiplier = 0.5
	var boss := _boss(75.0, gameplay)

	_steps(boss, 10 + 5)
	assert_eq(boss.get_attacks().wall.get_state(), SweepWallAbility.State.TELEGRAPH)

	_steps(boss, 1)

	assert_eq(boss.get_attacks().wall.get_state(), SweepWallAbility.State.SWEEPING)


# --- Sofortstart und zweite Wand ---


func test_the_first_wall_comes_at_once_when_phase_two_begins() -> void:
	var gameplay := _gameplay()
	gameplay.sweep_wall.starts_ready = true
	var boss := WarlockBossFixture.build(gameplay)
	_steps(boss, 5)
	assert_eq(boss.get_attacks().wall.get_state(), SweepWallAbility.State.IDLE, "Phase 1")

	boss.take_damage(30.0)
	_steps(boss, 1)

	assert_eq(boss.get_phase(), BossPhase.Phase.TWO)
	assert_eq(boss.get_attacks().wall.get_state(), SweepWallAbility.State.TELEGRAPH)


func test_in_phase_two_a_second_wall_starts_two_seconds_later_from_the_other_side() -> void:
	var gameplay := _gameplay()
	gameplay.sweep_wall.second_wall_in_phase_two = true
	gameplay.sweep_wall.second_wall_delay_s = 2.0
	var boss := _boss(40.0, gameplay)
	var first_start := -1
	var second_start := -1
	var both_active := false
	for step in 150:
		_steps(boss, 1)
		var first := boss.get_attacks().wall
		var second := boss.get_attacks().wall_second
		if first_start < 0 and first.is_active():
			first_start = step
		if second_start < 0 and second.is_active():
			second_start = step
		both_active = both_active or (first.is_active() and second.is_active())

	assert_gte(first_start, 0)
	assert_eq(second_start - first_start, 20, "2 s nach dem Beginn der ersten")
	assert_true(both_active, "beide sind zugleich unterwegs")
	assert_ne(boss.get_attacks().wall.get_origin(), boss.get_attacks().wall_second.get_origin())


func test_in_the_enrage_the_wall_comes_once_per_cast() -> void:
	var gameplay := _gameplay()
	gameplay.sweep_wall.second_wall_in_phase_two = true
	gameplay.sweep_wall.cooldown_s = 100.0
	gameplay.sweep_wall.starts_ready = true
	var boss := _boss(75.0, gameplay)
	var telegraphs := 0
	var was_telegraphing := false
	for step in 150:
		_steps(boss, 1)
		var is_telegraphing := (
			boss.get_attacks().wall.get_state() == SweepWallAbility.State.TELEGRAPH
		)
		telegraphs += 1 if is_telegraphing and not was_telegraphing else 0
		was_telegraphing = is_telegraphing

	assert_eq(telegraphs, 1)
