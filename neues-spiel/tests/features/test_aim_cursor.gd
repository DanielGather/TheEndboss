extends GutTest

# Portiert aus aimCursor.visuals.ts (TheIdle, `createAimCursor` und `updateAimCursor`): Fadenkreuz
# und Ziellinie der Arena. Die Referenz hat dazu keinen Test, alle Tests sind neu. Der Cursor
# zeichnet in Arena-Koordinaten, wo er hingehört, bekommt er gesagt (Spielfigur, Fadenkreuz, ist
# der Feuerball bereit?); er rechnet nichts. Die Arme sind reine Geometrie (`get_arm_segments`),
# von Hand gerechnet: Mitte (100, 200), Arme von 4 (Lücke) bis 14 (außen).

const AimCursorScene = preload("res://src/features/boss_arena/aim_cursor.tscn")

var _cursor: AimCursor
var _fake_adapter: FakeCursorAdapter


func before_each() -> void:
	_fake_adapter = FakeCursorAdapter.new()
	_cursor = AimCursorScene.instantiate() as AimCursor
	_cursor.cursor_adapter = _fake_adapter
	add_child_autofree(_cursor)


# Die Arme


func test_the_four_arms_run_from_the_gap_to_the_outer_end() -> void:
	var segments := AimCursor.get_arm_segments(Vector2(100.0, 200.0), 14.0, 4.0)

	assert_eq(segments.size(), 8, "vier Arme, je zwei Punkte")
	# links, rechts, oben, unten (wie in der Referenz)
	assert_eq(segments[0], Vector2(86.0, 200.0))
	assert_eq(segments[1], Vector2(96.0, 200.0))
	assert_eq(segments[2], Vector2(104.0, 200.0))
	assert_eq(segments[3], Vector2(114.0, 200.0))
	assert_eq(segments[4], Vector2(100.0, 186.0))
	assert_eq(segments[5], Vector2(100.0, 196.0))
	assert_eq(segments[6], Vector2(100.0, 204.0))
	assert_eq(segments[7], Vector2(100.0, 214.0))


func test_the_arms_follow_the_center() -> void:
	var at_origin := AimCursor.get_arm_segments(Vector2.ZERO, 14.0, 4.0)
	var moved := AimCursor.get_arm_segments(Vector2(50.0, -30.0), 14.0, 4.0)

	for point_index in at_origin.size():
		assert_eq(moved[point_index], at_origin[point_index] + Vector2(50.0, -30.0))


func test_a_gap_of_zero_lets_the_arms_meet_in_the_center() -> void:
	var segments := AimCursor.get_arm_segments(Vector2(10.0, 10.0), 14.0, 0.0)

	assert_eq(segments[1], Vector2(10.0, 10.0))
	assert_eq(segments[2], Vector2(10.0, 10.0))


# Farbe und Zustand


func test_the_crosshair_is_white_when_the_fireball_is_ready_and_gray_during_the_cooldown() -> void:
	_cursor.show_aim(Vector2.ZERO, Vector2(100.0, 100.0), true)
	assert_eq(_cursor.get_crosshair_color(), Color8(0xff, 0xff, 0xff))

	_cursor.show_aim(Vector2.ZERO, Vector2(100.0, 100.0), false)
	assert_eq(_cursor.get_crosshair_color(), Color8(0x77, 0x77, 0x77))


func test_the_colors_come_from_the_config() -> void:
	var custom := _cursor.config.duplicate() as AimCursorConfig
	custom.ready_color = Color.GREEN
	custom.cooldown_color = Color.RED
	_cursor.config = custom

	_cursor.show_aim(Vector2.ZERO, Vector2.ZERO, true)
	assert_eq(_cursor.get_crosshair_color(), Color.GREEN)
	_cursor.show_aim(Vector2.ZERO, Vector2.ZERO, false)
	assert_eq(_cursor.get_crosshair_color(), Color.RED)


func test_show_aim_remembers_where_the_crosshair_is() -> void:
	_cursor.show_aim(Vector2(300.0, 400.0), Vector2(640.0, 480.0), true)

	assert_eq(_cursor.get_crosshair_position(), Vector2(640.0, 480.0))
	assert_eq(_cursor.get_player_position(), Vector2(300.0, 400.0))


# Der Mauszeiger des Betriebssystems


func test_the_system_cursor_is_hidden_while_the_aim_cursor_is_in_the_scene() -> void:
	assert_eq(_fake_adapter.hide_count, 1)
	assert_eq(_fake_adapter.show_count, 0)


func test_releasing_shows_the_system_cursor_and_hides_the_crosshair() -> void:
	# Der Ergebnis-Bildschirm bleibt in der Arena: Der Spieler braucht seinen Mauszeiger, um die
	# Knöpfe zu klicken, und das Fadenkreuz soll nicht über dem Bildschirm schweben.
	_cursor.release()

	assert_eq(_fake_adapter.show_count, 1)
	assert_false(_cursor.visible)


func test_the_cursor_is_not_released_before_it_is_asked_to() -> void:
	assert_true(_cursor.visible)
	assert_eq(_fake_adapter.show_count, 0)


func test_the_system_cursor_is_shown_again_when_the_aim_cursor_leaves_the_scene() -> void:
	remove_child(_cursor)

	assert_eq(_fake_adapter.show_count, 1)

	add_child(_cursor)
