extends WarlockBossTestCase

# Portiert aus `updateVisual` und `updateWarlockBossSprite` (warlock.behavior.ts,
# warlock.visuals.ts, TheIdle), ohne TS-Test (die Referenz hat keinen). Körper und Lebensleiste der
# Boss-Szene: Sie folgen dem Boss, zeigen seinen Animationszustand und sein Leben; Anfang, Schaden,
# Heilung und Overlay in `test_warlock_boss.gd`. Der Boss steht anfangs bei (900, 506).

# --- Körper ---


func test_the_body_follows_the_boss_when_it_moves() -> void:
	var boss := build_boss(WarlockBossFixture.wandering_gameplay_config())

	boss.advance(1000.0, far_player(), ARENA_SIZE)

	assert_ne(body_of(boss).position, START)
	assert_eq(body_of(boss).position, boss.get_hitbox().center)


func test_the_bar_follows_the_boss_when_it_moves() -> void:
	var boss := build_boss(WarlockBossFixture.wandering_gameplay_config())

	boss.advance(1000.0, far_player(), ARENA_SIZE)

	assert_eq(bar_of(boss).position, body_of(boss).position)


func test_a_standing_boss_holds_the_first_walk_frame() -> void:
	var boss := build_quiet_boss()

	step(boss)

	assert_eq(body_of(boss).get_animation_name(), &"walk")
	assert_eq(body_of(boss).get_frame(), 0)
	assert_false((body_of(boss).get_node("%Sprite") as AnimatedSprite2D).is_playing())


func test_a_walking_boss_plays_the_walk_clip() -> void:
	var boss := build_boss(WarlockBossFixture.wandering_gameplay_config())

	boss.advance(1000.0, far_player(), ARENA_SIZE)

	assert_eq(body_of(boss).get_animation_name(), &"walk")
	assert_true((body_of(boss).get_node("%Sprite") as AnimatedSprite2D).is_playing())


func test_an_orb_makes_the_body_cast() -> void:
	var boss := build_boss(WarlockBossFixture.shooting_gameplay_config())

	steps(boss, 10)

	assert_eq(body_of(boss).get_animation_name(), &"cast")


func test_the_body_goes_back_to_walking_after_the_cast() -> void:
	var boss := build_boss(WarlockBossFixture.shooting_gameplay_config())
	steps(boss, 10)

	steps(boss, 5)

	assert_eq(body_of(boss).get_animation_name(), &"walk")


func test_a_hit_makes_the_body_react_in_the_next_frame() -> void:
	var boss := build_quiet_boss()
	step(boss)

	boss.take_damage(1.0)
	step(boss)

	assert_eq(body_of(boss).get_animation_name(), &"hurt")


func test_the_body_looks_left_when_the_boss_drives_left() -> void:
	# Seed 1: Ziel links oben.
	var boss := build_boss(WarlockBossFixture.wandering_gameplay_config())

	boss.advance(1000.0, far_player(), ARENA_SIZE)

	assert_false(body_of(boss).is_facing_right())


func test_the_body_looks_at_the_player_while_casting() -> void:
	var boss := build_boss(WarlockBossFixture.shooting_gameplay_config())
	var player := player_at(Vector2(1700.0, 506.0))

	steps(boss, 10, player)

	assert_eq(body_of(boss).get_animation_name(), &"cast")
	assert_true(body_of(boss).is_facing_right())


func test_a_second_cast_while_casting_restarts_the_body_clip() -> void:
	# Die Feuerwand lässt den Körper zaubern; das Bild steht schon bei Bild 4. Der Eintritt in die Wut
	# zaubert noch einmal (mitten im Cast): Das Bild beginnt von vorn.
	var gameplay := WarlockBossFixture.quiet_gameplay_config()
	gameplay.sweep_wall.enabled = true
	gameplay.sweep_wall.min_phase = 1
	gameplay.sweep_wall.cooldown_s = 0.1
	var boss := build_boss(gameplay)
	step(boss)
	assert_eq(body_of(boss).get_animation_name(), &"cast")
	(body_of(boss).get_node("%Sprite") as AnimatedSprite2D).set_frame_and_progress(3, 0.0)

	boss.take_damage(75.0)
	step(boss)

	assert_true(boss.get_state().is_enraged())
	assert_eq(body_of(boss).get_animation_name(), &"cast")
	assert_eq(body_of(boss).get_frame(), 0)


# --- Lebensleiste ---


func test_the_bar_shows_the_health_of_the_boss() -> void:
	var boss := build_quiet_boss()

	boss.take_damage(30.0)
	step(boss)

	assert_almost_eq(bar_of(boss).get_fraction(), 0.7, 0.0001)


func test_the_bar_is_empty_when_the_boss_is_defeated() -> void:
	var boss := build_quiet_boss()

	boss.take_damage(100.0)

	assert_eq(bar_of(boss).get_fraction(), 0.0)


func test_the_bar_gets_the_health_bar_config_of_the_visual_config() -> void:
	var visual := WarlockFixture.build_visual_config()
	visual.health_bar.width = 120.0

	var boss := build_boss(null, visual)

	assert_eq(bar_of(boss).get_bar_rect().size.x, 120.0)
