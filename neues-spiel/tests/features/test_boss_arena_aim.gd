extends ArenaCombatTestCase

# Portiert aus `updateAimVisual` und `mount` in BossGame.ts und aus aimCursor.visuals.ts (TheIdle):
# Das Fadenkreuz folgt dem Zielpunkt, die Ziellinie führt von der Spielfigur dorthin, es ist weiß,
# wenn der Feuerball bereit ist, und grau während der Abklingzeit. Das Fadenkreuz liegt höchstens am
# Rand der Arena, geschossen wird auf den echten Zielpunkt. Der Mauszeiger des Betriebssystems ist
# versteckt, solange die Arena offen ist. Die Referenz hat dazu keinen Test, alle Tests sind neu.
# Der Zielcursor selbst: test_aim_cursor.gd.


func test_the_crosshair_follows_the_aim_point() -> void:
	var arena := build_arena()

	arena.run_frame_with_aim(FRAME_S, Vector2(640.0, 480.0))

	assert_eq(cursor_of(arena).get_crosshair_position(), Vector2(640.0, 480.0))


func test_the_aim_line_starts_at_the_figure() -> void:
	var arena := build_arena()
	player_of(arena).place_at(Vector2(300.0, 400.0))

	arena.run_frame_with_aim(FRAME_S, Vector2(640.0, 480.0))

	assert_eq(cursor_of(arena).get_player_position(), Vector2(300.0, 400.0))


func test_the_crosshair_stays_inside_the_arena_but_the_shot_goes_to_the_real_point() -> void:
	# Der Zeiger steht außerhalb (in der Randfarbe neben der Arena): Das Fadenkreuz klemmt am Rand
	# der Arena, die Linie beginnt trotzdem an der Figur.
	var arena := build_arena()
	Input.action_press(&"fire")

	arena.run_frame_with_aim(FRAME_S, Vector2(2500.0, -300.0))

	assert_eq(cursor_of(arena).get_crosshair_position(), Vector2(1800.0, 0.0))
	var velocity := weapon_of(arena).get_projectiles()[0].flight.velocity
	var expected_direction := (Vector2(2500.0, -300.0) - MUZZLE_RIGHT).normalized()
	assert_almost_eq(velocity.x, expected_direction.x * 700.0, 0.01)
	assert_almost_eq(velocity.y, expected_direction.y * 700.0, 0.01)


func test_the_crosshair_is_clamped_on_every_side() -> void:
	var arena := build_arena()

	arena.run_frame_with_aim(FRAME_S, Vector2(-50.0, 2000.0))

	assert_eq(cursor_of(arena).get_crosshair_position(), Vector2(0.0, 1013.0))


func test_the_crosshair_is_white_while_the_fireball_is_ready_and_gray_in_the_cooldown() -> void:
	var arena := build_arena()
	arena.run_frame_with_aim(FRAME_S, Vector2(640.0, 480.0))
	assert_eq(cursor_of(arena).get_crosshair_color(), Color8(0xff, 0xff, 0xff))

	Input.action_press(&"fire")
	arena.run_frame_with_aim(FRAME_S, Vector2(640.0, 480.0))
	assert_eq(cursor_of(arena).get_crosshair_color(), Color8(0x77, 0x77, 0x77))


func test_the_crosshair_turns_white_again_when_the_cooldown_is_over() -> void:
	var arena := build_arena()
	Input.action_press(&"fire")
	arena.run_frame_with_aim(FRAME_S, Vector2(100.0, 902.0))
	Input.action_release(&"fire")

	run_frames(arena, 32, Vector2(100.0, 902.0))

	assert_eq(cursor_of(arena).get_crosshair_color(), Color8(0xff, 0xff, 0xff))


func test_the_system_cursor_is_hidden_while_the_arena_is_open() -> void:
	build_arena()

	assert_eq(fake_cursor.hide_count, 1)
	assert_eq(fake_cursor.show_count, 0)


func test_the_system_cursor_is_shown_again_when_the_arena_closes() -> void:
	var arena := build_arena()

	remove_child(arena)

	assert_eq(fake_cursor.show_count, 1)
	add_child(arena)


func test_the_aim_cursor_lies_above_the_figure_and_the_fireballs() -> void:
	# Als letztes Kind der Welt: über allem, was darunter gezeichnet wird.
	var arena := build_arena()
	var world := arena.get_node("World")

	assert_eq(cursor_of(arena).get_index(), world.get_child_count() - 1)
	assert_gt(cursor_of(arena).get_index(), weapon_of(arena).get_index())
	assert_gt(weapon_of(arena).get_index(), player_of(arena).get_index())
