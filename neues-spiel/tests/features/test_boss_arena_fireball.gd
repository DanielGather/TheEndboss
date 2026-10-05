extends ArenaCombatTestCase

# Portiert aus `BossGame.tryFireAtAim`, `handlePointerDown` und `update` (TheIdle): Die Action
# `fire` (linke Maustaste), gehalten, feuert Dauerfeuer in Richtung des Zielpunkts (die
# Mausposition in der Arena). Der Feuerball startet an der Stabspitze und fliegt von dort gerade
# auf den Zielpunkt (`Aim.launch_angle_rad`); die Abklingzeit startet beim Befehl, die
# Cast-Animation spielt, die Figur schaut zum Ziel. Die Referenz hat dazu keinen Test, alle Tests
# sind neu. Treffer, Schadenszahlen und das Übungsziel: test_boss_arena_hits.gd; Zielcursor:
# test_boss_arena_aim.gd. Regel 9: Schaden und Abklingzeit aus den Endwerten:
# test_boss_arena_stats.gd.


func test_holding_fire_launches_a_fireball_at_the_muzzle() -> void:
	var arena := build_arena()
	Input.action_press(&"fire")

	arena.run_frame_with_aim(FRAME_S, Vector2(1272.0, 902.0))

	var projectiles := weapon_of(arena).get_projectiles()
	assert_eq(projectiles.size(), 1)
	assert_eq(projectiles[0].position, MUZZLE_RIGHT)


func test_without_fire_nothing_is_launched() -> void:
	var arena := build_arena()

	run_frames(arena, 40, Vector2(1272.0, 902.0))

	assert_eq(weapon_of(arena).get_projectiles().size(), 0)


func test_the_fireball_flies_straight_from_the_muzzle_to_the_aim_point() -> void:
	# Ziel genau über der Figur (900, 100): Von der Stabspitze (972, 902) aus, nicht von der
	# Körpermitte (der Feuerball liefe sonst 72 Einheiten daneben). Die Richtung ist die zum Ziel,
	# die Geschwindigkeit 700.
	var arena := build_arena()
	Input.action_press(&"fire")
	var aim_point := Vector2(900.0, 100.0)

	arena.run_frame_with_aim(FRAME_S, aim_point)

	var velocity := weapon_of(arena).get_projectiles()[0].flight.velocity
	var expected_direction := (aim_point - MUZZLE_RIGHT).normalized()
	assert_almost_eq(velocity.x, expected_direction.x * 700.0, 0.01)
	assert_almost_eq(velocity.y, expected_direction.y * 700.0, 0.01)


func test_an_aim_point_to_the_left_launches_from_the_mirrored_muzzle() -> void:
	# Die Figur dreht sich zum Ziel; die Stabspitze (72 und 9) spiegelt mit: (828, 902).
	var arena := build_arena()
	Input.action_press(&"fire")

	arena.run_frame_with_aim(FRAME_S, Vector2(100.0, 902.0))

	assert_eq(player_of(arena).facing, PlayerMovement.Facing.LEFT)
	assert_eq(weapon_of(arena).get_projectiles()[0].position, Vector2(828.0, 902.0))


func test_the_figure_plays_the_cast_when_it_fires() -> void:
	var arena := build_arena()
	Input.action_press(&"fire")

	arena.run_frame_with_aim(FRAME_S, Vector2(1272.0, 902.0))

	assert_eq(player_of(arena).get_animation_name(), &"cast")


func test_the_cooldown_starts_at_the_command() -> void:
	var arena := build_arena()
	Input.action_press(&"fire")

	arena.run_frame_with_aim(FRAME_S, Vector2(1272.0, 902.0))

	assert_false(weapon_of(arena).can_throw())


func test_holding_fire_fires_again_when_the_cooldown_is_over() -> void:
	# Basis 0,5 s: Der erste Schuss im 1. Frame, der nächste, wenn 500 ms vergangen sind (nach 32
	# Frames zu 16 ms = 512 ms, also im 33.), der dritte im 65. Gezielt wird nach links: Nach 70
	# Frames (1,12 s) ist der erste 772 Einheiten weit geflogen (bis zum Rand der Arena mit Rand
	# 30 sind es 858), alle drei sind noch in der Luft.
	var arena := build_arena()
	Input.action_press(&"fire")

	run_frames(arena, 70, Vector2(100.0, 902.0))

	assert_eq(weapon_of(arena).get_projectiles().size(), 3)


func test_it_does_not_fire_before_the_cooldown_is_over() -> void:
	var arena := build_arena()
	Input.action_press(&"fire")

	run_frames(arena, 31, Vector2(100.0, 902.0))

	assert_eq(weapon_of(arena).get_projectiles().size(), 1, "496 ms: noch nicht bereit")


func test_releasing_fire_stops_the_stream() -> void:
	var arena := build_arena()
	Input.action_press(&"fire")
	run_frames(arena, 1, Vector2(100.0, 902.0))
	Input.action_release(&"fire")

	run_frames(arena, 60, Vector2(100.0, 902.0))

	assert_eq(weapon_of(arena).get_projectiles().size(), 1)


func test_the_debug_toggle_also_shows_the_hit_circles_of_the_fireballs() -> void:
	var arena := build_arena()
	Input.action_press(&"fire")
	arena.run_frame_with_aim(FRAME_S, Vector2(100.0, 902.0))
	var projectile := weapon_of(arena).get_projectiles()[0]

	arena.toggle_debug(true)
	assert_true(projectile.is_debug_visible())
	assert_true(weapon_of(arena).is_debug_visible())
	assert_true(player_of(arena).is_debug_visible())

	arena.toggle_debug(true)
	assert_false(projectile.is_debug_visible())
	assert_false(player_of(arena).is_debug_visible())


func test_a_release_build_hides_the_hit_circles_even_if_something_switched_them_on() -> void:
	var arena := build_arena()
	weapon_of(arena).set_debug_visible(true)

	arena.apply_debug_availability(false)

	assert_false(weapon_of(arena).is_debug_visible())


func test_the_figure_keeps_walking_while_it_fires() -> void:
	var arena := build_arena()
	Input.action_press(&"fire")
	Input.action_press(&"move_right")

	arena.run_frame_with_aim(0.1, Vector2(100.0, 902.0))

	assert_almost_eq(player_of(arena).position.x, 940.0, 0.001)
	assert_eq(weapon_of(arena).get_projectiles().size(), 1)


func test_the_fireball_starts_where_the_muzzle_is_after_the_walk_of_the_frame() -> void:
	# Erst der Schritt der Figur, dann der Schuss (wie in der Referenz: `updatePlayerMovement`
	# vor `tryFireAtAim`): Die Stabspitze liegt am neuen Ort.
	var arena := build_arena()
	Input.action_press(&"fire")
	Input.action_press(&"move_up")

	arena.run_frame_with_aim(0.1, Vector2(1272.0, 600.0))

	var muzzle := player_of(arena).get_muzzle_position()
	assert_eq(weapon_of(arena).get_projectiles()[0].position, muzzle)


func test_run_frame_aims_at_the_mouse_position_of_the_arena() -> void:
	# Ohne Zielpunkt liest die Arena `get_global_mouse_position()`; die Kamera rechnet zurück.
	var arena := build_arena()
	Input.action_press(&"fire")
	var mouse_point := arena.get_global_mouse_position()

	arena.run_frame(FRAME_S)

	var muzzle := player_of(arena).get_muzzle_position()
	var expected_angle := Aim.launch_angle_rad(player_of(arena).position, muzzle, mouse_point)
	var velocity := weapon_of(arena).get_projectiles()[0].flight.velocity
	assert_almost_eq(velocity.angle(), expected_angle, 0.0001)
