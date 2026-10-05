extends GutTest

# Zu `resolveFacingRight` und `STATIONARY_SPEED_EPSILON` (warlock.behavior.ts, TheIdle) gibt es in
# der Referenz keinen Test; alle Tests sind neu, die Erwartung von Hand gerechnet. Blickrichtung
# (nach der Bewegung, beim Zaubern zur Figur, oder immer zur Figur) und der Stillstand (Schwelle 1:
# darunter hält der Boss Laufbild 1 und ändert den Blick nicht). Der Boss steht bei (500, 400).

const BOSS: Vector2 = Vector2(500.0, 400.0)
const LEFT_OF_BOSS: Vector2 = Vector2(100.0, 400.0)
const RIGHT_OF_BOSS: Vector2 = Vector2(900.0, 400.0)
const MOVEMENT := WarlockVisualConfig.FacingMode.MOVEMENT
const PLAYER := WarlockVisualConfig.FacingMode.PLAYER


func _face(
	animation: WarlockAnimation,
	player_position: Vector2,
	velocity_x: float,
	mode: WarlockVisualConfig.FacingMode = MOVEMENT
) -> void:
	animation.resolve_facing(BOSS, player_position, velocity_x, mode, 1.0)


func test_a_new_warlock_looks_to_the_right() -> void:
	assert_true(WarlockAnimation.new().facing_right)


# --- Nach der Bewegung ---


func test_walking_right_looks_right_and_walking_left_looks_left() -> void:
	var animation := WarlockAnimation.new()

	_face(animation, LEFT_OF_BOSS, -100.0)
	assert_false(animation.facing_right, "die Figur links, aber der Blick folgt der Bewegung")

	_face(animation, LEFT_OF_BOSS, 100.0)
	assert_true(animation.facing_right)


func test_below_the_stationary_threshold_the_look_does_not_change() -> void:
	var animation := WarlockAnimation.new()
	_face(animation, RIGHT_OF_BOSS, -100.0)
	assert_false(animation.facing_right)

	_face(animation, RIGHT_OF_BOSS, 0.5)
	assert_false(animation.facing_right, "0,5 zählt als Stillstand")
	_face(animation, RIGHT_OF_BOSS, 0.0)
	assert_false(animation.facing_right)


func test_exactly_at_the_stationary_threshold_the_look_does_not_change() -> void:
	var animation := WarlockAnimation.new()
	_face(animation, RIGHT_OF_BOSS, -100.0)

	_face(animation, RIGHT_OF_BOSS, 1.0)

	assert_false(animation.facing_right)


func test_just_above_the_stationary_threshold_the_look_follows() -> void:
	var animation := WarlockAnimation.new()
	_face(animation, RIGHT_OF_BOSS, -100.0)

	_face(animation, RIGHT_OF_BOSS, 1.5)

	assert_true(animation.facing_right)


func test_a_slow_move_to_the_left_just_above_the_threshold_turns_left() -> void:
	var animation := WarlockAnimation.new()

	_face(animation, RIGHT_OF_BOSS, -1.5)

	assert_false(animation.facing_right)


func test_the_stationary_threshold_is_a_parameter() -> void:
	var animation := WarlockAnimation.new()

	animation.resolve_facing(BOSS, RIGHT_OF_BOSS, -5.0, MOVEMENT, 10.0)
	assert_true(animation.facing_right, "5 liegt unter der Schwelle 10")

	animation.resolve_facing(BOSS, RIGHT_OF_BOSS, -15.0, MOVEMENT, 10.0)
	assert_false(animation.facing_right)


# --- Beim Zaubern ---


func test_while_casting_the_boss_looks_at_the_player_not_where_it_moves() -> void:
	var animation := WarlockAnimation.new()
	animation.trigger_cast()

	_face(animation, LEFT_OF_BOSS, 100.0)

	assert_false(animation.facing_right)


func test_while_casting_the_boss_looks_right_at_a_player_on_the_right() -> void:
	var animation := WarlockAnimation.new()
	_face(animation, RIGHT_OF_BOSS, -100.0)
	animation.trigger_cast()

	_face(animation, RIGHT_OF_BOSS, -100.0)

	assert_true(animation.facing_right)


func test_while_casting_a_player_exactly_above_or_below_keeps_the_look() -> void:
	var animation := WarlockAnimation.new()
	_face(animation, RIGHT_OF_BOSS, -100.0)
	animation.trigger_cast()

	_face(animation, Vector2(500.0, 100.0), 100.0)

	assert_false(animation.facing_right, "dx = 0: der Blick bleibt, wie er war")


func test_a_player_just_to_the_right_while_casting_counts_as_right() -> void:
	var animation := WarlockAnimation.new()
	_face(animation, LEFT_OF_BOSS, -100.0)
	animation.trigger_cast()

	_face(animation, Vector2(500.5, 400.0), -100.0)

	assert_true(animation.facing_right)


func test_after_the_cast_the_look_follows_the_movement_again() -> void:
	var animation := WarlockAnimation.new()
	animation.trigger_cast()
	animation.advance(500.0, 500.0, 300.0)

	_face(animation, LEFT_OF_BOSS, 100.0)

	assert_true(animation.facing_right)


func test_a_hurt_reaction_does_not_turn_the_boss_toward_the_player() -> void:
	var animation := WarlockAnimation.new()
	animation.trigger_hurt(600.0)

	_face(animation, LEFT_OF_BOSS, 100.0)

	assert_true(animation.facing_right)


# --- Immer zur Figur ---


func test_in_player_mode_the_boss_always_looks_at_the_player() -> void:
	var animation := WarlockAnimation.new()

	_face(animation, LEFT_OF_BOSS, 100.0, PLAYER)
	assert_false(animation.facing_right)

	_face(animation, RIGHT_OF_BOSS, -100.0, PLAYER)
	assert_true(animation.facing_right)


func test_in_player_mode_a_player_exactly_above_keeps_the_look() -> void:
	var animation := WarlockAnimation.new()
	_face(animation, LEFT_OF_BOSS, 0.0, PLAYER)

	_face(animation, Vector2(500.0, 100.0), 100.0, PLAYER)

	assert_false(animation.facing_right)


# --- Stillstand ---


func test_a_slow_boss_counts_as_standing_still() -> void:
	# Länge von (0,6; 0,6) ist 0,85; von (3, 4) ist 5; genau 1 zählt noch als Stillstand.
	assert_false(WarlockAnimation.is_moving(Vector2(0.6, 0.6), 1.0))
	assert_true(WarlockAnimation.is_moving(Vector2(3.0, 4.0), 1.0))
	assert_false(WarlockAnimation.is_moving(Vector2(1.0, 0.0), 1.0))
	assert_false(WarlockAnimation.is_moving(Vector2.ZERO, 1.0))


func test_the_speed_counts_on_both_axes() -> void:
	assert_true(WarlockAnimation.is_moving(Vector2(0.0, 2.0), 1.0))
	assert_true(WarlockAnimation.is_moving(Vector2(-2.0, 0.0), 1.0))


func test_a_walking_boss_that_stands_still_holds_the_first_frame() -> void:
	var animation := WarlockAnimation.new()

	assert_true(animation.is_holding_first_frame(Vector2.ZERO, 1.0))
	assert_false(animation.is_holding_first_frame(Vector2(50.0, 0.0), 1.0))


func test_a_casting_or_hurt_boss_never_holds_the_first_frame() -> void:
	var casting := WarlockAnimation.new()
	casting.trigger_cast()
	var hurt := WarlockAnimation.new()
	hurt.trigger_hurt(600.0)

	assert_false(casting.is_holding_first_frame(Vector2.ZERO, 1.0))
	assert_false(hurt.is_holding_first_frame(Vector2.ZERO, 1.0))
