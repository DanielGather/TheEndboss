extends GutTest

# Neu (PRD Balancing-Leiter 7): Die Stufe des Kampfs gibt den Boss-Zuständen einen Faktor auf das
# Leben (Gepanzert, Leben-Kurve) und auf die Heilung bei Fehlschuss (Zäh). Ohne Faktor bleibt alles
# wie bisher (Warlock und Deathknight 100 Leben, 2 % Heilung je Fehlschuss; Seelenhirte 300).


func _warlock(hp_multiplier: float, miss_heal_multiplier: float = 1.0) -> WarlockBossState:
	return WarlockBossState.create(
		WarlockFixture.build_gameplay_config(),
		WarlockFixture.build_visual_config(),
		WarlockBossFixture.START,
		hp_multiplier,
		miss_heal_multiplier
	)


func _deathknight(hp_multiplier: float, miss_heal_multiplier: float = 1.0) -> DeathknightState:
	var config := DeathknightFixture.still_config()
	config.max_hp = 100.0
	config.miss_heal_percent_of_max_hp = 2.0
	config.shield = BossShieldConfig.new()
	config.shield.max_shield = 0.0
	config.shield.start_shield = 0.0
	config.area_cast = AreaCastConfig.new()
	return DeathknightState.create(config, Vector2.ZERO, hp_multiplier, miss_heal_multiplier)


func test_the_warlock_gets_more_life_and_heals_more_on_a_miss() -> void:
	var boss := _warlock(1.5, 2.0)

	assert_eq(boss.get_max_hp(), 150.0)
	assert_eq(boss.get_hp_fraction(), 1.0)
	boss.take_damage(50.0)
	boss.heal_on_player_miss(1)
	# 2 % von 150 mal 2 = 6
	assert_almost_eq(boss.get_hp(), 106.0, 0.0001)


func test_the_deathknight_gets_more_life_and_heals_more_on_a_miss() -> void:
	var boss := _deathknight(2.0, 2.0)

	assert_eq(boss.get_max_hp(), 200.0)
	boss.take_damage(100.0)
	boss.heal_on_player_miss(1)
	# 2 % von 200 mal 2 = 8
	assert_almost_eq(boss.get_hp(), 108.0, 0.0001)


func test_the_soul_shepherd_gets_more_life() -> void:
	var state := SoulShepherdState.create(
		SoulShepherdFixture.still_gameplay_config(),
		SoulShepherdFixture.visual_config(),
		SoulShepherdFixture.START,
		SoulShepherdFixture.naked_profile(),
		1.4
	)

	assert_almost_eq(state.get_max_hp(), 420.0, 0.0001)
	assert_eq(state.get_hp_fraction(), 1.0)


func test_without_a_factor_everything_stays_as_before() -> void:
	assert_eq(_warlock(1.0).get_max_hp(), 100.0)
	assert_eq(_deathknight(1.0).get_max_hp(), 100.0)
	assert_eq(SoulShepherdFixture.build().get_max_hp(), 300.0)
