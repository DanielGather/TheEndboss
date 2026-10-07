extends GutTest

# Neu, ohne Vorbild in TheIdle: der Deathknight, der zweite Boss, als Entscheidung. Vorerst ein
# Kreis, der still steht: Leben, Schaden, Heilung bei Fehlschuss und Kollisionskreis. Die Zahlen
# sind die der `DeathknightConfig` (100 Leben, 2 % Heilung je Fehlschuss, Hitbox-Radius 60), hier
# mit einer eigenen Config nachgestellt, und zwar ohne Schild (`max_shield` 0), damit es hier nur um
# das Leben geht; das Schild: test_deathknight_state_shield.gd. Erwartet wird von Hand gerechnet.

const START: Vector2 = Vector2(900.0, 506.5)


func _config(max_hp: float = 100.0, miss_heal_percent: float = 2.0) -> DeathknightConfig:
	var config := DeathknightConfig.new()
	config.max_hp = max_hp
	config.miss_heal_percent_of_max_hp = miss_heal_percent
	config.hitbox_radius = 60.0
	config.shield = BossShieldConfig.new()
	config.shield.max_shield = 0.0
	config.shield.start_shield = 0.0
	config.area_cast = AreaCastConfig.new()
	return config


func _boss(max_hp: float = 100.0, miss_heal_percent: float = 2.0) -> DeathknightState:
	return DeathknightState.create(_config(max_hp, miss_heal_percent), START)


func test_a_new_boss_has_full_life_and_stands_on_its_start_position() -> void:
	var boss := _boss()

	assert_eq(boss.get_hp(), 100.0)
	assert_eq(boss.get_max_hp(), 100.0)
	assert_eq(boss.get_hp_fraction(), 1.0)
	assert_eq(boss.get_position(), START)
	assert_false(boss.is_defeated())


func test_the_hitbox_is_the_circle_around_the_body_center() -> void:
	var hitbox := _boss().get_hitbox()

	assert_eq(hitbox.center, START)
	assert_eq(hitbox.radius, 60.0)


func test_damage_lowers_the_life_by_exactly_that_much() -> void:
	var boss := _boss()

	boss.take_damage(30.0)

	assert_eq(boss.get_hp(), 70.0)
	assert_eq(boss.get_hp_fraction(), 0.7)


func test_the_life_never_drops_below_zero_and_zero_life_is_defeated() -> void:
	var boss := _boss()

	boss.take_damage(250.0)

	assert_eq(boss.get_hp(), 0.0)
	assert_true(boss.is_defeated())


func test_one_point_of_life_left_is_not_defeated() -> void:
	var boss := _boss()

	boss.take_damage(99.0)

	assert_false(boss.is_defeated())


func test_the_boss_does_not_move_when_hit() -> void:
	var boss := _boss()

	boss.take_damage(10.0)

	assert_eq(boss.get_position(), START)
	assert_eq(boss.get_hitbox().center, START)


func test_healing_stops_at_the_full_life() -> void:
	var boss := _boss()
	boss.take_damage(5.0)

	boss.heal(50.0)

	assert_eq(boss.get_hp(), 100.0)


func test_a_defeated_boss_is_not_healed() -> void:
	var boss := _boss()
	boss.take_damage(100.0)

	boss.heal(50.0)

	assert_eq(boss.get_hp(), 0.0)
	assert_true(boss.is_defeated())


func test_each_miss_heals_the_percentage_of_the_full_life() -> void:
	var boss := _boss(200.0, 2.0)
	boss.take_damage(100.0)

	boss.heal_on_player_miss(1)

	assert_eq(boss.get_hp(), 104.0, "2 % von 200")


func test_several_misses_add_up() -> void:
	var boss := _boss(100.0, 2.0)
	boss.take_damage(50.0)

	boss.heal_on_player_miss(3)

	assert_eq(boss.get_hp(), 56.0)


func test_no_misses_or_a_negative_count_heal_nothing() -> void:
	var boss := _boss()
	boss.take_damage(50.0)

	boss.heal_on_player_miss(0)
	boss.heal_on_player_miss(-2)

	assert_eq(boss.get_hp(), 50.0)


func test_a_boss_with_no_miss_heal_percentage_is_not_healed_by_misses() -> void:
	var boss := _boss(100.0, 0.0)
	boss.take_damage(50.0)

	boss.heal_on_player_miss(5)

	assert_eq(boss.get_hp(), 50.0)


func test_a_defeated_boss_is_not_healed_by_a_miss() -> void:
	var boss := _boss()
	boss.take_damage(100.0)

	boss.heal_on_player_miss(4)

	assert_true(boss.is_defeated())
