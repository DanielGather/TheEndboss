extends GutTest

# Zu `triggerCast`, `triggerHurt`, `advanceWarlockState`, `advancePhase` und `updateVisual`
# (warlock.behavior.ts, TheIdle) gibt es in der Referenz keinen Test; alle Tests sind neu, die
# Erwartung von Hand gerechnet. Die Zustände selbst prüft `test_warlock_animation*.gd`; hier die
# Verdrahtung im Boss: Er zaubert, wenn eine Arkankugel oder die Feuerwand beginnt, und einmal
# beim Eintritt in die Wut; ein Treffer löst die Reaktion aus; der Blick folgt der Bewegung, beim
# Zaubern der Figur. Cast 500 ms, Reaktion 285,7 ms, Mindestabstand 600 ms, Schritte zu 100 ms.

const STEP_MS: float = 100.0
const RIGHT_OF_BOSS: Vector2 = Vector2(1700.0, 506.0)
const LEFT_OF_BOSS: Vector2 = Vector2(100.0, 506.0)


## Ein Boss, der still steht und alle Sekunde eine Arkankugel zaubert (Zauber im 10. Schritt).
func _still_boss() -> WarlockBossState:
	var gameplay := WarlockBossFixture.shooting_gameplay_config()
	gameplay.movement.speed = 0.0001
	return WarlockBossFixture.build(gameplay)


## Ein Boss, der still steht und nichts zaubert. Die Wut zaubert schneller
## (`enrage_cast_speed_multiplier`, eigener Test in `test_warlock_boss_enrage.gd`); hier zählen die
## Schritte der Referenz.
func _quiet_boss() -> WarlockBossState:
	var gameplay := WarlockBossFixture.quiet_gameplay_config()
	gameplay.phases.enrage_cast_speed_multiplier = 1.0
	return WarlockBossFixture.build(gameplay)


## Ein Boss, dessen Feuerwand sofort beginnt (Abklingzeit 0,1 s): Sie zaubert im ersten Schritt.
func _wall_boss(visual: WarlockVisualConfig = null) -> WarlockBossState:
	var gameplay := WarlockBossFixture.quiet_gameplay_config()
	gameplay.sweep_wall.enabled = true
	gameplay.sweep_wall.min_phase = 1
	gameplay.sweep_wall.cooldown_s = 0.1
	return WarlockBossFixture.build(gameplay, visual)


func _steps(boss: WarlockBossState, count: int, player: CircleHitbox = null) -> void:
	for step in count:
		WarlockBossFixture.step(boss, STEP_MS, player)


# --- Start ---


func test_a_new_boss_walks_looks_right_and_holds_the_first_frame() -> void:
	var boss := _still_boss()

	assert_eq(boss.get_animation().state, WarlockAnimation.State.WALK)
	assert_true(boss.get_animation().facing_right)
	assert_true(boss.is_holding_first_frame())
	assert_false(boss.get_animation().consume_restart())


func test_a_moving_boss_does_not_hold_the_first_frame() -> void:
	var boss := WarlockBossFixture.build(WarlockBossFixture.wandering_gameplay_config())

	WarlockBossFixture.step(boss, 1000.0)

	assert_eq(boss.get_animation().state, WarlockAnimation.State.WALK)
	assert_false(boss.is_holding_first_frame())


# --- Cast ---


func test_an_orb_makes_the_boss_cast() -> void:
	var boss := _still_boss()

	_steps(boss, 9)
	assert_eq(boss.get_animation().state, WarlockAnimation.State.WALK)
	assert_false(boss.get_animation().consume_restart())

	_steps(boss, 1)
	assert_eq(boss.get_animation().state, WarlockAnimation.State.CAST)
	assert_true(boss.get_animation().consume_restart())
	assert_false(boss.get_animation().consume_restart())


func test_a_cast_triggered_by_an_ability_lasts_the_cast_duration() -> void:
	# Der Zauber beginnt nach der Uhr des Zustands: Sie steht bei 0 und läuft ab dem nächsten Schritt.
	var boss := _still_boss()
	_steps(boss, 10)

	_steps(boss, 4)
	assert_eq(boss.get_animation().state, WarlockAnimation.State.CAST, "400 ms")

	_steps(boss, 1)
	assert_eq(boss.get_animation().state, WarlockAnimation.State.WALK, "500 ms")


func test_the_wall_makes_the_boss_cast_when_its_warning_begins() -> void:
	var boss := _wall_boss()

	_steps(boss, 1)

	assert_eq(boss.get_animation().state, WarlockAnimation.State.CAST)
	assert_true(boss.get_animation().consume_restart())


func test_entering_the_enrage_makes_the_boss_cast_once() -> void:
	# Phase 1 bis 25 % Leben: kein Zauber. Dann die Wut: Der Eintritt zaubert einmal.
	var boss := _quiet_boss()
	_steps(boss, 3)
	assert_eq(boss.get_animation().state, WarlockAnimation.State.WALK)
	boss.get_animation().consume_restart()

	boss.take_damage(75.0)
	_steps(boss, 1)
	assert_true(boss.is_enraged())
	assert_eq(boss.get_animation().state, WarlockAnimation.State.CAST, "Eintritt in die Wut")
	assert_true(boss.get_animation().consume_restart())

	_steps(boss, 20)
	assert_eq(boss.get_animation().state, WarlockAnimation.State.WALK)
	assert_false(boss.get_animation().consume_restart())


func test_the_cast_of_the_enrage_counts_the_step_it_started_in() -> void:
	# Referenz: `advancePhase` löst den Cast aus, danach läuft `advanceWarlockState` im selben
	# Frame: Nach dem Eintritt (100 ms) und drei weiteren Schritten sind 400 ms um, nach vier 500
	# ms.
	var boss := _quiet_boss()
	boss.take_damage(75.0)
	_steps(boss, 1)

	_steps(boss, 3)
	assert_eq(boss.get_animation().state, WarlockAnimation.State.CAST, "400 ms")

	_steps(boss, 1)
	assert_eq(boss.get_animation().state, WarlockAnimation.State.WALK, "500 ms")


func test_skipping_phase_two_still_casts_when_the_enrage_begins() -> void:
	var boss := _quiet_boss()
	boss.take_damage(80.0)

	_steps(boss, 1)

	assert_eq(boss.get_animation().state, WarlockAnimation.State.CAST)


func test_the_cast_duration_follows_the_cast_clip_of_the_config() -> void:
	# 6 Bilder bei 6 fps = 1000 ms. Die Feuerwand löst den Zauber aus (die nächste erst nach 14 s).
	var visual := WarlockFixture.build_visual_config()
	visual.cast.fps = 6.0
	var boss := _wall_boss(visual)
	_steps(boss, 1)
	assert_eq(boss.get_animation().state, WarlockAnimation.State.CAST)

	_steps(boss, 9)
	assert_eq(boss.get_animation().state, WarlockAnimation.State.CAST, "900 ms")

	_steps(boss, 1)
	assert_eq(boss.get_animation().state, WarlockAnimation.State.WALK, "1000 ms")


# --- Treffer-Reaktion ---


func test_a_hit_makes_the_boss_react() -> void:
	var boss := _still_boss()

	boss.take_damage(1.0)

	assert_eq(boss.get_animation().state, WarlockAnimation.State.HURT)
	assert_true(boss.get_animation().consume_restart())


func test_the_hurt_reaction_lasts_285_milliseconds() -> void:
	var boss := _still_boss()
	boss.take_damage(1.0)

	_steps(boss, 2)
	assert_eq(boss.get_animation().state, WarlockAnimation.State.HURT, "200 ms")

	_steps(boss, 1)
	assert_eq(boss.get_animation().state, WarlockAnimation.State.WALK, "300 ms")


func test_a_hit_during_a_cast_does_not_interrupt_it() -> void:
	var boss := _still_boss()
	_steps(boss, 10)
	boss.get_animation().consume_restart()

	boss.take_damage(1.0)

	assert_eq(boss.get_animation().state, WarlockAnimation.State.CAST)
	assert_false(boss.get_animation().consume_restart())


func test_a_second_hit_within_the_minimum_gap_is_ignored_and_one_after_it_reacts() -> void:
	var boss := _still_boss()
	boss.take_damage(1.0)
	_steps(boss, 3)
	assert_eq(boss.get_animation().state, WarlockAnimation.State.WALK)
	boss.get_animation().consume_restart()

	boss.take_damage(1.0)
	assert_eq(
		boss.get_animation().state, WarlockAnimation.State.WALK, "300 ms nach dem ersten Treffer"
	)
	assert_false(boss.get_animation().consume_restart())

	_steps(boss, 3)
	boss.take_damage(1.0)
	assert_eq(boss.get_animation().state, WarlockAnimation.State.HURT, "600 ms nach dem ersten")


func test_the_minimum_gap_comes_from_the_visual_config() -> void:
	var visual := WarlockFixture.build_visual_config()
	visual.hurt_cooldown_ms = 100.0
	var boss := WarlockBossFixture.build(WarlockBossFixture.quiet_gameplay_config(), visual)
	boss.take_damage(1.0)
	_steps(boss, 3)

	boss.take_damage(1.0)

	assert_eq(boss.get_animation().state, WarlockAnimation.State.HURT)


func test_the_damage_still_counts_when_the_hit_does_not_make_the_boss_react() -> void:
	var boss := _still_boss()
	boss.take_damage(1.0)
	_steps(boss, 3)

	boss.take_damage(5.0)

	assert_eq(boss.get_hp(), 94.0)


# --- Blick ---


func test_the_boss_looks_where_it_moves() -> void:
	# Seed 1: Ziel links oben, Geschwindigkeit (-166; -111).
	var boss := WarlockBossFixture.build(WarlockBossFixture.wandering_gameplay_config())

	WarlockBossFixture.step(boss, 1000.0)

	assert_false(boss.get_animation().facing_right)


func test_while_casting_the_boss_looks_at_the_player() -> void:
	# Fünf Schritte nach links unterwegs: Blick links. Im Schritt des Schusses (10.) zaubert er und
	# schaut zur Figur rechts, obwohl er sich (noch) nach links bewegt.
	var boss := WarlockBossFixture.build(WarlockBossFixture.shooting_gameplay_config())
	var player := WarlockBossFixture.player_at(RIGHT_OF_BOSS)
	_steps(boss, 5, player)
	assert_false(boss.get_animation().facing_right)

	_steps(boss, 5, player)

	assert_eq(boss.get_animation().state, WarlockAnimation.State.CAST)
	assert_true(boss.get_animation().facing_right)


func test_in_player_mode_the_boss_always_looks_at_the_player() -> void:
	var visual := WarlockFixture.build_visual_config()
	visual.facing = WarlockVisualConfig.FacingMode.PLAYER
	var boss := WarlockBossFixture.build(WarlockBossFixture.wandering_gameplay_config(), visual)
	var player := WarlockBossFixture.player_at(RIGHT_OF_BOSS)

	WarlockBossFixture.step(boss, 1000.0, player)

	assert_true(boss.get_animation().facing_right, "er fährt nach links und schaut nach rechts")


func test_the_stationary_threshold_comes_from_the_visual_config() -> void:
	# Schwelle 1000: Auch bei Tempo 200 gilt er als stehend, der Blick bleibt rechts, und er hält
	# das erste Bild.
	var visual := WarlockFixture.build_visual_config()
	visual.stationary_speed_threshold = 1000.0
	var boss := WarlockBossFixture.build(WarlockBossFixture.wandering_gameplay_config(), visual)

	WarlockBossFixture.step(boss, 1000.0)

	assert_true(boss.get_animation().facing_right)
	assert_true(boss.is_holding_first_frame())


func test_a_boss_that_stopped_for_the_shot_holds_the_first_frame() -> void:
	var boss := WarlockBossFixture.build(WarlockBossFixture.shooting_gameplay_config())

	_steps(boss, 9)

	assert_eq(boss.get_velocity(), Vector2.ZERO)
	assert_eq(boss.get_animation().state, WarlockAnimation.State.WALK)
	assert_true(boss.is_holding_first_frame())
