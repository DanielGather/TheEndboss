extends GutTest

# Zu `updateFrostbolts` im Zusammenspiel mit `update` (warlock.behavior.ts, TheIdle) gibt es in der
# Referenz keinen Test; alle Tests sind neu, die Erwartung von Hand gerechnet. Das Geschoss selbst
# prüft `test_warlock_bolt_ability.gd` genau; hier die Verdrahtung im Boss: Er schießt in jeder
# Phase im Takt, vom Boss aus auf die Figur, der Schaden kommt aus `advance` zurück, der Generator
# würfelt nur beim Abschuss. Der Boss steht praktisch still (siehe
# `WarlockBossFixture.still_gameplay_config`) bei (900, 506), schießt jede Sekunde mit Tempo 550;
# Schritte zu 100 ms.

const START: Vector2 = WarlockBossFixture.START
const STEP_MS: float = 100.0


func _boss() -> WarlockBossState:
	return WarlockBossFixture.build(WarlockBossFixture.still_gameplay_config())


## Zehn Schritte zu 100 ms (eine Sekunde) mit dieser Figur; gibt den Schaden aller Schritte zurück.
func _run_one_second(boss: WarlockBossState, player: CircleHitbox) -> float:
	var damage := 0.0
	for step in 10:
		damage += WarlockBossFixture.step(boss, STEP_MS, player)
	return damage


func test_the_boss_shoots_after_the_first_interval() -> void:
	var boss := _boss()
	var far_player := BossMoverFixture.far_player()

	for step in 9:
		WarlockBossFixture.step(boss, STEP_MS, far_player)
	assert_eq(boss.get_bolt_ability().get_bolts().size(), 0, "nach 900 ms noch kein Geschoss")

	WarlockBossFixture.step(boss, STEP_MS, far_player)
	assert_eq(boss.get_bolt_ability().get_bolts().size(), 1, "nach 1000 ms eins")


func test_the_first_interval_is_rolled_once_when_the_boss_is_created() -> void:
	var rng := BossMoverFixture.seeded(1)
	var twin := BossMoverFixture.seeded(1)
	twin.randf()

	WarlockBossState.create(
		WarlockBossFixture.still_gameplay_config(), WarlockFixture.build_visual_config(), START, rng
	)

	assert_eq(rng.randf(), twin.randf())


func test_the_time_to_the_next_bolt_is_readable() -> void:
	var boss := _boss()
	assert_eq(boss.get_bolt_ability().get_ms_until_next_bolt(), 1000.0)

	WarlockBossFixture.step(boss, 300.0)

	assert_eq(boss.get_bolt_ability().get_ms_until_next_bolt(), 700.0)


func test_the_bolt_starts_at_the_boss_and_flies_at_the_player() -> void:
	# Figur rechts bei (1500, 506): Das Geschoss startet auf dem Boss, fliegt nach rechts mit 550
	# und ist im Schritt des Abschusses schon 55 weit.
	var boss := _boss()
	var player := WarlockBossFixture.player_at(Vector2(1500.0, 506.0))

	_run_one_second(boss, player)

	var bolt := boss.get_bolt_ability().get_bolts()[0]
	assert_almost_eq(bolt.position.x, 955.0, 0.001)
	assert_almost_eq(bolt.position.y, 506.0, 0.001)
	assert_almost_eq(bolt.velocity.x, 550.0, 0.001)


func test_a_bolt_that_hits_the_player_returns_its_damage_from_the_step() -> void:
	# Figur bei (960, 506) mit Radius 18: Das Geschoss liegt nach dem Abschuss bei 955, 5 entfernt:
	# Treffer mit 5 Schaden.
	var boss := _boss()
	var player := WarlockBossFixture.player_at(Vector2(960.0, 506.0))

	var damage := _run_one_second(boss, player)

	assert_eq(damage, 5.0)
	assert_eq(boss.get_bolt_ability().get_bolts().size(), 0)


func test_no_damage_comes_back_while_nothing_hits() -> void:
	var boss := _boss()

	var damage := _run_one_second(boss, BossMoverFixture.far_player())

	assert_eq(damage, 0.0)


func test_the_boss_keeps_shooting_in_every_phase() -> void:
	# Phase 1: erstes Geschoss; nach 80 Schaden (Phase 3) schießt er weiter im selben Takt.
	var boss := _boss()
	var far_player := BossMoverFixture.far_player()
	_run_one_second(boss, far_player)
	assert_eq(boss.get_bolt_ability().get_bolts().size(), 1)

	boss.take_damage(80.0)
	_run_one_second(boss, far_player)

	assert_eq(boss.get_phase(), BossPhase.Phase.THREE)
	assert_eq(boss.get_bolt_ability().get_bolts().size(), 2)


func test_the_next_interval_is_rolled_with_the_generator_of_the_step() -> void:
	# Der erste Schritt würfelt das Wanderziel (zwei Würfe: bei Seed 1 gilt der erste Versuch, siehe
	# test_warlock_boss_movement.gd), der Abschuss im zehnten Schritt genau einen Abstand dazu.
	var far_player := BossMoverFixture.far_player()
	var boss := _boss()
	var rng := BossMoverFixture.seeded(1)
	var twin := BossMoverFixture.seeded(1)
	twin.randf()
	twin.randf()
	for step in 9:
		boss.advance(STEP_MS, far_player, WarlockBossFixture.ARENA_SIZE, rng)
	assert_eq(rng.randf(), twin.randf(), "vor dem Abschuss nur das Ziel: zwei Würfe")

	boss = _boss()
	rng = BossMoverFixture.seeded(1)
	twin = BossMoverFixture.seeded(1)
	for roll in 3:
		twin.randf()
	for step in 10:
		boss.advance(STEP_MS, far_player, WarlockBossFixture.ARENA_SIZE, rng)
	assert_eq(rng.randf(), twin.randf(), "ein Abschuss, ein Wurf dazu")


func test_the_bolt_speed_comes_from_the_config() -> void:
	var gameplay := WarlockBossFixture.still_gameplay_config()
	gameplay.bolt.speed = 100.0
	var boss := WarlockBossFixture.build(gameplay)
	var player := WarlockBossFixture.player_at(Vector2(1500.0, 506.0))

	_run_one_second(boss, player)

	assert_almost_eq(boss.get_bolt_ability().get_bolts()[0].velocity.x, 100.0, 0.001)


func test_the_bolt_damage_comes_from_the_config() -> void:
	var gameplay := WarlockBossFixture.still_gameplay_config()
	gameplay.bolt.damage = 9.0
	var boss := WarlockBossFixture.build(gameplay)
	var player := WarlockBossFixture.player_at(Vector2(960.0, 506.0))

	assert_eq(_run_one_second(boss, player), 9.0)
