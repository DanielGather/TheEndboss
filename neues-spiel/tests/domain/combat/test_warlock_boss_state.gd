extends GutTest

# Zu `WarlockBoss` (hp, takeDamage, heal, advancePhase, warlock.behavior.ts, TheIdle) gibt es in der
# Referenz keinen Test; alle Tests sind neu, die Erwartung von Hand gerechnet. Hier: Leben, Schaden,
# Heilung und Hitbox (Schwellen 1, 0,7 und 0,25 bei 100 Leben,
# "höchste erreichte Phase", jeder Wechsel genau einmal). Heilung bei Fehlschuss, Geschoss,
# Bewegung, Welle, Säulen, Wut und Animation haben eigene Testdateien.


func _boss() -> WarlockBossState:
	return WarlockBossFixture.build()


func _step(boss: WarlockBossState) -> void:
	WarlockBossFixture.step(boss, 16.0)


# --- Leben ---


func test_a_new_boss_has_full_health_in_phase_one() -> void:
	var boss := _boss()

	assert_eq(boss.get_hp(), 100.0)
	assert_eq(boss.get_max_hp(), 100.0)
	assert_eq(boss.get_hp_fraction(), 1.0)
	assert_eq(boss.get_phase(), BossPhase.Phase.ONE)
	assert_false(boss.is_defeated())


func test_the_maximum_comes_from_the_config() -> void:
	var gameplay := WarlockFixture.build_gameplay_config()
	gameplay.max_hp = 250.0

	var boss := WarlockBossFixture.build(gameplay)

	assert_eq(boss.get_hp(), 250.0)
	assert_eq(boss.get_max_hp(), 250.0)


func test_a_new_boss_stands_where_it_was_put() -> void:
	var boss := WarlockBossFixture.build(null, null, 1, Vector2(300.0, 400.0))

	assert_eq(boss.get_position(), Vector2(300.0, 400.0))


func test_the_hitbox_is_a_circle_of_55_around_the_position() -> void:
	var hitbox := _boss().get_hitbox()

	assert_eq(hitbox.center, WarlockBossFixture.START)
	assert_eq(hitbox.radius, 55.0)


func test_the_hitbox_follows_the_visual_config() -> void:
	var visual := WarlockFixture.build_visual_config()
	visual.hitbox_radius_px = 20.0

	var boss := WarlockBossFixture.build(null, visual)

	assert_eq(boss.get_hitbox().radius, 100.0)


# --- Schaden ---


func test_damage_lowers_the_health() -> void:
	var boss := _boss()

	boss.take_damage(30.0)

	assert_eq(boss.get_hp(), 70.0)
	assert_eq(boss.get_hp_fraction(), 0.7)


func test_damage_adds_up() -> void:
	var boss := _boss()

	boss.take_damage(30.0)
	boss.take_damage(25.0)

	assert_eq(boss.get_hp(), 45.0)


func test_damage_cannot_push_the_health_below_zero() -> void:
	var boss := _boss()

	boss.take_damage(250.0)

	assert_eq(boss.get_hp(), 0.0)
	assert_eq(boss.get_hp_fraction(), 0.0)


func test_the_boss_is_defeated_at_zero_health_and_not_before() -> void:
	var boss := _boss()

	boss.take_damage(99.5)
	assert_false(boss.is_defeated())

	boss.take_damage(0.5)
	assert_true(boss.is_defeated())


# --- Heilung ---


func test_healing_raises_the_health() -> void:
	var boss := _boss()
	boss.take_damage(50.0)

	boss.heal(20.0)

	assert_eq(boss.get_hp(), 70.0)


func test_healing_stops_at_the_maximum() -> void:
	var boss := _boss()
	boss.take_damage(10.0)

	boss.heal(500.0)

	assert_eq(boss.get_hp(), 100.0)


func test_a_defeated_boss_is_not_healed() -> void:
	var boss := _boss()
	boss.take_damage(100.0)

	boss.heal(50.0)

	assert_eq(boss.get_hp(), 0.0)
	assert_true(boss.is_defeated())
