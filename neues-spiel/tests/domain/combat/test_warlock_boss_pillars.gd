extends GutTest

# Zu `updateBlizzard` im Zusammenspiel mit `update` und `advancePhase` (warlock.behavior.ts,
# TheIdle) gibt es in der Referenz keinen Test; alle Tests sind neu, die Erwartung von Hand
# gerechnet. Die Feuersäulen selbst prüfen `test_warlock_pillar_*.gd` genau; hier die Verdrahtung im
# Boss: Sie gehören zu Phase 3 (ab 25 % Leben), die erste kommt im Schritt des Phasenwechsels
# sofort, der Schaden kommt aus `advance` zurück, und der Ort wird mit dem Generator des Schritts
# gewürfelt. Der Boss steht praktisch still bei (900, 506) und schießt nicht
# (`quiet_gameplay_config`); die Welle (ab Phase 2) macht hier keinen Schaden, damit nur die Säulen
# zählen. Schritte zu 100 ms.

const STEP_MS: float = 100.0


func _gameplay() -> WarlockGameplayConfig:
	var config := WarlockBossFixture.quiet_gameplay_config()
	config.wave.damage = 0.0
	# Die Wut (Phase 3) hat eigene Tests (`test_warlock_boss_enrage.gd`): Hier gilt der Takt ohne
	# sie.
	config.phases.enrage_cooldown_multiplier = 1.0
	config.phases.enrage_movement_speed_multiplier = 1.0
	return config


func _phase_three_boss(gameplay: WarlockGameplayConfig = null) -> WarlockBossState:
	var boss := WarlockBossFixture.build(gameplay if gameplay != null else _gameplay())
	boss.take_damage(75.0)
	return boss


func _steps(boss: WarlockBossState, count: int, player: CircleHitbox = null) -> float:
	var damage := 0.0
	for step in count:
		damage += WarlockBossFixture.step(boss, STEP_MS, player)
	return damage


func test_there_are_no_pillars_in_phase_one_or_two() -> void:
	var boss := WarlockBossFixture.build(_gameplay())
	_steps(boss, 20)
	assert_eq(boss.get_pillar_ability().get_zones().size(), 0, "Phase 1")

	boss.take_damage(30.0)
	_steps(boss, 20)

	assert_eq(boss.get_phase(), BossPhase.Phase.TWO)
	assert_eq(boss.get_pillar_ability().get_zones().size(), 0, "Phase 2")


func test_the_first_pillar_comes_in_the_step_that_enters_phase_three() -> void:
	var boss := _phase_three_boss()

	_steps(boss, 1)

	assert_eq(boss.get_phase(), BossPhase.Phase.THREE)
	assert_eq(boss.get_pillar_ability().get_zones().size(), 1)


func test_pillars_come_when_the_boss_skips_straight_to_phase_three() -> void:
	var boss := WarlockBossFixture.build(_gameplay())
	boss.take_damage(80.0)

	_steps(boss, 1)

	assert_eq(boss.get_pillar_ability().get_zones().size(), 1)


func test_more_pillars_follow_every_quarter_second_up_to_the_limit() -> void:
	# Takt 0,25 s: Die zweite kommt im 4. Schritt (Zähler 250, 150, 50, -50), Obergrenze 10.
	var boss := _phase_three_boss()
	_steps(boss, 3)
	assert_eq(boss.get_pillar_ability().get_zones().size(), 1)

	_steps(boss, 1)
	assert_eq(boss.get_pillar_ability().get_zones().size(), 2)

	_steps(boss, 60)
	assert_eq(boss.get_pillar_ability().get_zones().size(), 10)


func test_a_pillar_is_placed_with_the_rolls_after_the_target_of_the_boss() -> void:
	# Im ersten Schritt würfelt der Boss sein Wanderziel (Seed 1: zwei Würfe, der erste Versuch
	# gilt), danach die Säule: x = 60 + dritter Wurf * 1680, y = 60 + vierter Wurf * 893.
	var twin := BossMoverFixture.seeded(1)
	twin.randf()
	twin.randf()
	var expected_x := 60.0 + twin.randf() * 1680.0
	var expected_y := 60.0 + twin.randf() * 893.0
	var boss := _phase_three_boss()

	_steps(boss, 1)

	var zone := boss.get_pillar_ability().get_zones()[0]
	assert_almost_eq(zone.position.x, expected_x, 0.01)
	assert_almost_eq(zone.position.y, expected_y, 0.01)


func test_a_pillar_that_turns_active_returns_its_damage_from_the_step() -> void:
	# Eine große Figur steht in jeder Säule. Die erste warnt 1 s (nach dem Stellen im 1. Schritt
	# noch 900 ms), wird im 10. Schritt aktiv und trifft mit 8; vorher kein Schaden.
	var boss := _phase_three_boss()
	var big_player := WarlockBossFixture.player_at(Vector2(900.0, 506.0), 5000.0)

	var before := _steps(boss, 9, big_player)
	var in_the_tenth := _steps(boss, 1, big_player)

	assert_eq(before, 0.0)
	assert_eq(in_the_tenth, 8.0)


func test_the_pillar_damage_comes_from_the_config() -> void:
	var gameplay := _gameplay()
	gameplay.pillars.damage = 15.0
	var boss := _phase_three_boss(gameplay)
	var big_player := WarlockBossFixture.player_at(Vector2(900.0, 506.0), 5000.0)

	assert_eq(_steps(boss, 10, big_player), 15.0)


func test_the_pillar_count_comes_from_the_config() -> void:
	var gameplay := _gameplay()
	gameplay.pillars.zone_count = 3
	var boss := _phase_three_boss(gameplay)

	_steps(boss, 40)

	assert_eq(boss.get_pillar_ability().get_zones().size(), 3)


func test_an_ended_pillar_leaves_a_fade_out_the_boss_can_show() -> void:
	# Warnung und Aktivzeit je 0,1 s, nur eine Säule, Schritte zu 50 ms: gestellt im 1. Schritt,
	# aktiv im 2., zu Ende im 4. (Rest 100, 50, 0): Das Ausklingen läuft 50 ms.
	var gameplay := _gameplay()
	gameplay.pillars.warning_duration_s = 0.1
	gameplay.pillars.active_duration_s = 0.1
	gameplay.pillars.zone_count = 1
	gameplay.pillars.spawn_interval_s = 100000.0
	var boss := _phase_three_boss(gameplay)

	for step in 4:
		WarlockBossFixture.step(boss, 50.0)

	assert_eq(boss.get_pillar_ability().get_zones().size(), 0)
	assert_eq(boss.get_pillar_ability().get_fade_outs().size(), 1)


func test_the_ellipse_of_a_pillar_is_readable_for_the_overlay() -> void:
	var boss := _phase_three_boss()
	_steps(boss, 1)
	var zone := boss.get_pillar_ability().get_zones()[0]

	var ellipse := boss.get_pillar_ability().get_ellipse_of(zone)

	assert_eq(ellipse.center, zone.position)
	assert_eq(ellipse.radius_x, 42.0)
	assert_eq(ellipse.radius_y, 15.0)
