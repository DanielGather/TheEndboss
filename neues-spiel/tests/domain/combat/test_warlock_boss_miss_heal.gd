extends GutTest

# Zu `healOnPlayerMiss` (warlock.behavior.ts, TheIdle) gibt es in der Referenz keinen Test; alle
# Tests sind neu, die Erwartung von Hand gerechnet. Jeder Feuerball, der die Arena verlässt, ohne zu
# treffen, heilt den Boss um `healPercentOfMaxHp` (2 %) seines vollen Lebens: bei 100 Leben 2 Leben
# je Fehlschuss, mehrere im selben Frame summieren sich, nie über das Maximum, nie bei einem
# besiegten Boss.


func _damaged_boss(damage: float, gameplay: WarlockGameplayConfig = null) -> WarlockBossState:
	var boss := WarlockBossFixture.build(gameplay)
	boss.take_damage(damage)
	return boss


func test_one_miss_heals_two_percent_of_the_maximum_health() -> void:
	var boss := _damaged_boss(50.0)

	boss.heal_on_player_miss(1)

	assert_almost_eq(boss.get_hp(), 52.0, 0.0001)


func test_several_misses_in_the_same_frame_add_up() -> void:
	var boss := _damaged_boss(50.0)

	boss.heal_on_player_miss(3)

	assert_almost_eq(boss.get_hp(), 56.0, 0.0001)


func test_no_miss_heals_nothing() -> void:
	var boss := _damaged_boss(50.0)

	boss.heal_on_player_miss(0)

	assert_eq(boss.get_hp(), 50.0)


func test_a_negative_count_heals_nothing() -> void:
	var boss := _damaged_boss(50.0)

	boss.heal_on_player_miss(-2)

	assert_eq(boss.get_hp(), 50.0)


func test_the_heal_is_a_percentage_of_the_maximum_not_of_the_current_health() -> void:
	# 250 Leben, 2 %: 5 je Fehlschuss, egal wie viel schon fehlt.
	var gameplay := WarlockFixture.build_gameplay_config()
	gameplay.max_hp = 250.0
	var boss := _damaged_boss(200.0, gameplay)

	boss.heal_on_player_miss(1)

	assert_almost_eq(boss.get_hp(), 55.0, 0.0001)


func test_the_percentage_comes_from_the_config() -> void:
	var gameplay := WarlockFixture.build_gameplay_config()
	gameplay.miss_heal_percent_of_max_hp = 10.0
	var boss := _damaged_boss(50.0, gameplay)

	boss.heal_on_player_miss(2)

	assert_almost_eq(boss.get_hp(), 70.0, 0.0001)


func test_a_miss_heals_at_most_up_to_the_maximum() -> void:
	var boss := _damaged_boss(1.0)

	boss.heal_on_player_miss(5)

	assert_eq(boss.get_hp(), 100.0)


func test_a_defeated_boss_is_not_healed_by_a_miss() -> void:
	var boss := _damaged_boss(100.0)

	boss.heal_on_player_miss(3)

	assert_eq(boss.get_hp(), 0.0)
	assert_true(boss.is_defeated())


func test_a_miss_heals_in_every_phase() -> void:
	# In Phase 3 (25 Leben) heilt ein Fehlschuss genauso.
	var boss := _damaged_boss(75.0)
	WarlockBossFixture.step(boss, 16.0)
	assert_eq(boss.get_phase(), BossPhase.Phase.THREE)

	boss.heal_on_player_miss(1)

	assert_almost_eq(boss.get_hp(), 27.0, 0.0001)


func test_healing_never_takes_the_boss_back_to_an_earlier_phase() -> void:
	var boss := _damaged_boss(75.0)
	WarlockBossFixture.step(boss, 16.0)
	boss.heal_on_player_miss(50)
	assert_eq(boss.get_hp(), 100.0)

	WarlockBossFixture.step(boss, 16.0)

	assert_eq(boss.get_phase(), BossPhase.Phase.THREE)
