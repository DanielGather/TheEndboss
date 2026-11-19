extends GutTest

# Neu, ohne Vorbild in TheIdle: der Deathknight als Szene, der zweite Boss (PRD Boss2). Bis zum
# Sprite ist er ein Kreis: Er hat Leben und einen Kollisionskreis, läuft der Figur nach, nimmt
# Schaden und Heilung an und meldet seinen Tod einmal. Die Domain:
# tests/domain/combat/test_deathknight_state.gd; die Arena mit ihm: test_boss_arena_deathknight.gd.
#
# Zahlen der Config: 100 Leben, Hitbox-Radius 60, Heilung 2 % je Fehlschuss, Start (900, 506,5).
# Die Tests hier laufen ohne Schild (die Config der Szene mit `max_shield` 0), damit es um Leben und
# Körper geht; das Schild mit seinen Leisten: test_deathknight_boss_shield.gd.

const DeathknightBossScene = preload("res://src/features/boss_arena/deathknight_boss.tscn")
const START: Vector2 = Vector2(900.0, 506.5)
const ARENA_SIZE: Vector2 = Vector2(1800.0, 1013.0)


func _config_without_shield() -> DeathknightConfig:
	var config := load("res://src/config/deathknight_config.tres").duplicate() as DeathknightConfig
	DeathknightFixture.keep_first_values(config)
	config.shield = BossShieldConfig.new()
	config.shield.max_shield = 0.0
	config.shield.start_shield = 0.0
	return config


func _build_boss(begin: bool = true) -> DeathknightBoss:
	var boss := DeathknightBossScene.instantiate() as DeathknightBoss
	boss.config = _config_without_shield()
	add_child_autofree(boss)
	if begin:
		boss.begin(START)
	return boss


func _far_player() -> CircleHitbox:
	return CircleHitbox.create(Vector2(100.0, 900.0), 18.0)


func test_the_scene_is_a_boss_character() -> void:
	var boss := _build_boss()

	assert_true(boss is BossCharacter)


func test_a_new_boss_has_full_life_and_a_hitbox_around_its_start() -> void:
	var boss := _build_boss()

	assert_true(boss.has_begun())
	assert_eq(boss.get_hp_fraction(), 1.0)
	assert_eq(boss.get_max_hp(), 100.0)
	assert_eq(boss.get_hitbox().center, START)
	assert_eq(boss.get_hitbox().radius, 60.0)
	assert_false(boss.is_defeated())


func test_before_the_start_the_boss_has_not_begun_and_damage_does_nothing() -> void:
	var boss := _build_boss(false)

	boss.take_damage(10.0)
	boss.heal_on_player_miss(1)

	assert_false(boss.has_begun())
	assert_false(boss.is_defeated())


func test_the_body_and_the_bar_sit_on_the_start_position() -> void:
	var boss := _build_boss()

	assert_eq(boss.get_body().position, START)
	assert_eq((boss.get_node("%HealthBar") as EntityHealthBar).position, START)


func test_the_boss_walks_toward_the_player_with_body_and_bar() -> void:
	# PRD Boss2 3.1: Er läuft der Figur nach (Tempo 150); Schaden macht er selbst keinen, die
	# Berührung wendet die Arena an.
	var boss := _build_boss()
	var player := CircleHitbox.create(START + Vector2(600.0, 0.0), 18.0)

	var total_damage := 0.0
	for frame in 20:
		total_damage += boss.advance(100.0, player, ARENA_SIZE)

	assert_eq(total_damage, 0.0)
	assert_gt(boss.get_hitbox().center.x, START.x + 200.0, "nach 2 s gut 250 weiter rechts")
	assert_almost_eq(boss.get_hitbox().center.y, START.y, 0.0001)
	assert_eq(boss.get_body().position, boss.get_hitbox().center)
	assert_eq((boss.get_node("%HealthBar") as EntityHealthBar).position, boss.get_hitbox().center)


func test_damage_lowers_the_life_and_the_bar_follows() -> void:
	var boss := _build_boss()

	boss.take_damage(25.0)

	assert_eq(boss.get_hp_fraction(), 0.75)
	assert_eq(boss.get_state().get_hp(), 75.0)
	assert_eq((boss.get_node("%HealthBar") as EntityHealthBar).get_fraction(), 0.75)


func test_a_miss_heals_two_percent_and_the_bar_follows() -> void:
	var boss := _build_boss()
	boss.take_damage(25.0)

	boss.heal_on_player_miss(1)

	assert_eq(boss.get_state().get_hp(), 77.0)
	assert_eq((boss.get_node("%HealthBar") as EntityHealthBar).get_fraction(), 0.77)


func test_zero_life_defeats_the_boss_and_announces_it_once() -> void:
	var boss := _build_boss()
	watch_signals(boss)

	boss.take_damage(60.0)
	assert_signal_not_emitted(boss, "defeated")
	boss.take_damage(60.0)
	boss.take_damage(60.0)

	assert_true(boss.is_defeated())
	assert_signal_emit_count(boss, "defeated", 1)


func test_a_defeated_boss_dies_and_his_bar_disappears() -> void:
	# Der Ritter bleibt liegen (Clip `death`), die Leiste verschwindet.
	var boss := _build_boss()

	boss.take_damage(100.0)

	assert_true(boss.get_body().visible)
	assert_eq(boss.get_body().get_animation_name(), DeathknightLook.CLIP_DEATH)
	assert_false((boss.get_node("%HealthBar") as EntityHealthBar).visible)


func test_a_defeated_boss_is_not_healed_by_a_miss() -> void:
	var boss := _build_boss()
	boss.take_damage(100.0)

	boss.heal_on_player_miss(3)

	assert_true(boss.is_defeated())
	assert_eq(boss.get_hp_fraction(), 0.0)


func test_the_hitbox_ring_shows_with_the_debug_switch() -> void:
	var boss := _build_boss()
	assert_false(boss.is_debug_visible())

	boss.set_debug_visible(true)
	assert_true(boss.is_debug_visible())
	assert_true(boss.get_body().is_hitbox_visible())

	boss.set_debug_visible(false)
	assert_false(boss.get_body().is_hitbox_visible())


func test_the_boss_does_not_need_its_random_source_but_has_one_for_later() -> void:
	# Die Basis bietet jedem Boss einen Generator (Fähigkeiten kommen später); der Deathknight würfelt
	# vorerst nicht, ein gesetzter Generator ändert nichts.
	var boss := _build_boss(false)
	boss.rng = RandomNumberGenerator.new()
	boss.begin(START)

	assert_eq(boss.get_hitbox().center, START)
	assert_eq(boss.advance(16.0, _far_player(), ARENA_SIZE), 0.0)
