extends GutTest

# Portiert aus `WizardSprite.resolveState` (TheIdle): welche Animation läuft (Priorität Tod, Zauber,
# Laufen, Stehen) und die Geschwindigkeit aus dem Weg des letzten Frames. Die Referenz hat dazu
# keinen Test, alle Tests sind neu.

# resolve_animation_state: Priorität death > cast > walk > idle (WizardSprite.resolveState)


func test_standing_still_is_idle() -> void:
	var state := PlayerMovement.resolve_animation_state(false, false, false, 0.0, 5.0)

	assert_eq(state, PlayerMovement.AnimationState.IDLE)


func test_a_held_direction_is_walking() -> void:
	var state := PlayerMovement.resolve_animation_state(false, false, true, 0.0, 5.0)

	assert_eq(state, PlayerMovement.AnimationState.WALK)


func test_moving_faster_than_the_threshold_is_walking_even_without_input() -> void:
	# Etwas schiebt die Figur (z. B. Blink): Über 5 px/s zählt sie als laufend.
	var state := PlayerMovement.resolve_animation_state(false, false, false, 5.1, 5.0)

	assert_eq(state, PlayerMovement.AnimationState.WALK)


func test_exactly_the_threshold_is_still_idle() -> void:
	# Die Referenz vergleicht mit `>`.
	var state := PlayerMovement.resolve_animation_state(false, false, false, 5.0, 5.0)

	assert_eq(state, PlayerMovement.AnimationState.IDLE)


func test_a_running_cast_beats_walking() -> void:
	var state := PlayerMovement.resolve_animation_state(false, true, true, 200.0, 5.0)

	assert_eq(state, PlayerMovement.AnimationState.CAST)


func test_death_beats_everything() -> void:
	var state := PlayerMovement.resolve_animation_state(true, true, true, 200.0, 5.0)

	assert_eq(state, PlayerMovement.AnimationState.DEATH)


# get_speed_px_per_s: Geschwindigkeit aus dem Weg des letzten Frames (WizardSprite.resolveState)


func test_the_speed_is_the_distance_per_second() -> void:
	# 3-4-5: 5 px in 1000 ms sind 5 px/s, in 500 ms 10 px/s.
	var from := Vector2(0.0, 0.0)
	var to := Vector2(3.0, 4.0)

	assert_almost_eq(PlayerMovement.get_speed_px_per_s(from, to, 1000.0), 5.0, 0.0001)
	assert_almost_eq(PlayerMovement.get_speed_px_per_s(from, to, 500.0), 10.0, 0.0001)


func test_no_time_gives_no_speed() -> void:
	assert_eq(PlayerMovement.get_speed_px_per_s(Vector2.ZERO, Vector2(3.0, 4.0), 0.0), 0.0)
