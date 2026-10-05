extends GutTest

# Zu `updateWaterWaves` im Zusammenspiel mit `update` und `advancePhase` (warlock.behavior.ts,
# TheIdle) gibt es in der Referenz keinen Test; alle Tests sind neu, die Erwartung von Hand
# gerechnet. Die Welle selbst prüft `test_warlock_wave_ability*.gd` genau; hier die Verdrahtung im
# Boss: Sie gehört zu Phase 2 (ab 70 % Leben) und bleibt danach; die erste kommt im Schritt des
# Phasenwechsels sofort; der Schaden kommt aus `advance` zurück. Der Boss steht praktisch still bei
# (900, 506) und schießt nicht (`quiet_gameplay_config`); Schritte zu 100 ms, Wellentempo 225,
# Schaden 20.

const START: Vector2 = WarlockBossFixture.START
const STEP_MS: float = 100.0


func _boss() -> WarlockBossState:
	return WarlockBossFixture.build(WarlockBossFixture.quiet_gameplay_config())


func _phase_two_boss() -> WarlockBossState:
	var boss := _boss()
	boss.take_damage(30.0)
	return boss


func _steps(boss: WarlockBossState, count: int, player: CircleHitbox = null) -> float:
	var damage := 0.0
	for step in count:
		damage += WarlockBossFixture.step(boss, STEP_MS, player)
	return damage


func test_there_is_no_wave_in_phase_one() -> void:
	var boss := _boss()

	_steps(boss, 50)

	assert_eq(boss.get_phase(), BossPhase.Phase.ONE)
	assert_eq(boss.get_wave_ability().get_waves().size(), 0)


func test_the_first_wave_comes_in_the_step_that_enters_phase_two() -> void:
	var boss := _phase_two_boss()

	_steps(boss, 1)

	assert_eq(boss.get_phase(), BossPhase.Phase.TWO)
	assert_eq(boss.get_wave_ability().get_waves().size(), 1)


func test_a_wave_comes_when_phase_two_is_skipped_too() -> void:
	# 100 auf 20 Leben: gleich Phase 3, die Welle gehört dazu.
	var boss := _boss()
	boss.take_damage(80.0)

	_steps(boss, 1)

	assert_eq(boss.get_phase(), BossPhase.Phase.THREE)
	assert_eq(boss.get_wave_ability().get_waves().size(), 1)


func test_the_waves_keep_coming_every_three_seconds() -> void:
	# Takt 3 s: Die erste im 1. Schritt, die zweite im 31. (30 Schritte zu 100 ms später).
	var boss := _phase_two_boss()
	_steps(boss, 30)
	assert_eq(boss.get_wave_ability().get_waves().size(), 1)

	_steps(boss, 1)

	assert_eq(boss.get_wave_ability().get_waves().size(), 2)


func test_the_waves_keep_coming_after_the_boss_enters_phase_three() -> void:
	var boss := _phase_two_boss()
	_steps(boss, 1)

	boss.take_damage(50.0)
	_steps(boss, 1)

	assert_eq(boss.get_phase(), BossPhase.Phase.THREE)
	assert_eq(boss.get_wave_ability().get_waves().size(), 1, "die Welle von Phase 2 läuft weiter")
	_steps(boss, 30)
	assert_eq(boss.get_wave_ability().get_waves().size(), 2)


func test_a_wave_starts_at_the_boss_and_travels_toward_the_player() -> void:
	var boss := _phase_two_boss()
	var player := WarlockBossFixture.player_at(Vector2(1500.0, 506.0))

	_steps(boss, 1, player)

	var wave := boss.get_wave_ability().get_waves()[0]
	assert_almost_eq(wave.origin.x, 900.0, 0.01)
	assert_almost_eq(wave.origin.y, 506.0, 0.01)
	assert_almost_eq(wave.travel_angle_rad, 0.0, 0.0001)


func test_a_wave_that_reaches_the_player_returns_its_damage_once() -> void:
	# Figur bei (1100, 506), Radius 18: Die Welle liegt nach n Schritten bei 900 + 22,5 n; die Dicke
	# (halbe Dicke 4,5) und der Radius reichen 22,5 weit: Ab x = 1077,5, also im 8. Schritt (x =
	# 1080).
	var boss := _phase_two_boss()
	var player := WarlockBossFixture.player_at(Vector2(1100.0, 506.0))

	var first_seven := _steps(boss, 7, player)
	var eighth := _steps(boss, 1, player)
	var later := _steps(boss, 10, player)

	assert_eq(first_seven, 0.0)
	assert_eq(eighth, 20.0)
	assert_eq(later, 0.0)


func test_the_wave_damage_comes_from_the_config() -> void:
	var gameplay := WarlockBossFixture.quiet_gameplay_config()
	gameplay.wave.damage = 35.0
	var boss := WarlockBossFixture.build(gameplay)
	boss.take_damage(30.0)
	var player := WarlockBossFixture.player_at(Vector2(1100.0, 506.0))

	assert_eq(_steps(boss, 8, player), 35.0)


func test_the_damage_of_all_abilities_adds_up() -> void:
	# Takt des Geschosses 0,1 s: Im ersten Schritt (Phase 2) schießt der Boss und löst eine Welle
	# aus; die große Figur (Radius 2000) wird von beiden getroffen: 5 + 20.
	var gameplay := WarlockBossFixture.quiet_gameplay_config()
	gameplay.bolt.min_interval_s = 0.1
	gameplay.bolt.max_interval_s = 0.1
	var boss := WarlockBossFixture.build(gameplay)
	boss.take_damage(30.0)
	var big_player := WarlockBossFixture.player_at(Vector2(900.0, 700.0), 2000.0)

	var damage := _steps(boss, 1, big_player)

	assert_eq(damage, 25.0)


func test_the_box_of_a_wave_is_readable_for_the_overlay() -> void:
	var boss := _phase_two_boss()
	_steps(boss, 1, WarlockBossFixture.player_at(Vector2(1500.0, 506.0)))

	var box := boss.get_wave_ability().get_box_of(boss.get_wave_ability().get_waves()[0])

	# Nach 100 ms: Mitte bei 900 + 22,5, Länge 60 + 540 * 0,04 = 81,6 (halbe 40,8), halbe Dicke 4,5.
	assert_almost_eq(box.center.x, 922.5, 0.01)
	assert_almost_eq(box.half_length_px, 40.8, 0.01)
	assert_almost_eq(box.half_thickness_px, 4.5, 0.0001)
