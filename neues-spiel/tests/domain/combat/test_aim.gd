extends GutTest

# Portiert aus aim.utils.test.ts (TheIdle), 8 Tests in der Reihenfolge der Referenz: sechs zu
# `launchAngleRad` (`Aim.launch_angle_rad`) und zwei zu `angleBetween` (`Aim.angle_between`).
#
# Echte Werte der Spielfigur: Stabspitze 24 px rechts / 3 px unter der Körpermitte, Skalierung 3
# (wizard_sprite_config.tres), also 72 px / 9 px. Die Toleranz von 0,001 Einheiten ist die der
# Referenz; `Vector2` rechnet in 32 Bit, das reicht bei diesen Entfernungen weit.

const BODY: Vector2 = Vector2(500.0, 500.0)
const MUZZLE_RIGHT: Vector2 = Vector2(572.0, 509.0)
const MUZZLE_LEFT: Vector2 = Vector2(428.0, 509.0)
const LANDING_TOLERANCE: float = 0.001


## Wo ein Projektil, das an `from` mit `angle_rad` startet, `distance` Einheiten später liegt.
func _fly_from(from: Vector2, angle_rad: float, distance: float) -> Vector2:
	return from + Vector2(cos(angle_rad), sin(angle_rad)) * distance


func _landing_of_a_shot(muzzle: Vector2, target: Vector2) -> Vector2:
	var angle_rad := Aim.launch_angle_rad(BODY, muzzle, target)
	return _fly_from(muzzle, angle_rad, muzzle.distance_to(target))


# launchAngleRad


func test_it_hits_a_target_straight_above_the_figure() -> void:
	var target := Vector2(500.0, 100.0)

	var from_the_muzzle := _landing_of_a_shot(MUZZLE_RIGHT, target)

	assert_lt(from_the_muzzle.distance_to(target), LANDING_TOLERANCE)
	# Gegenprobe: So wurde früher gezielt (Winkel von der Körpermitte) und verfehlte um fast 72 px.
	var old_behaviour := _fly_from(
		MUZZLE_RIGHT, Aim.angle_between(BODY, target), MUZZLE_RIGHT.distance_to(target)
	)
	assert_gt(old_behaviour.distance_to(target), 50.0)


func test_it_hits_targets_in_every_direction_even_diagonal_and_far() -> void:
	var targets: Array[Vector2] = [
		Vector2(900.0, 500.0),
		Vector2(700.0, 120.0),
		Vector2(560.0, 900.0),
		Vector2(100.0, 300.0),
		Vector2(500.0, 900.0),
	]
	for target in targets:
		for muzzle: Vector2 in [MUZZLE_RIGHT, MUZZLE_LEFT]:
			var landing := _landing_of_a_shot(muzzle, target)
			assert_lt(
				landing.distance_to(target),
				LANDING_TOLERANCE,
				"Ziel %s von der Stabspitze %s" % [target, muzzle]
			)


func test_it_aims_exactly_with_a_mirrored_muzzle_when_the_figure_looks_left() -> void:
	var target := Vector2(500.0, 950.0)

	var landing := _landing_of_a_shot(MUZZLE_LEFT, target)

	assert_lt(landing.distance_to(target), LANDING_TOLERANCE)


func test_it_falls_back_to_the_body_center_when_the_target_is_close_to_the_muzzle() -> void:
	# 28 Einheiten von der Spitze, die Spitze ist rund 72,6 von der Mitte weg.
	var target_next_to_muzzle := Vector2(600.0, 509.0)

	var angle_rad := Aim.launch_angle_rad(BODY, MUZZLE_RIGHT, target_next_to_muzzle)

	assert_eq(angle_rad, Aim.angle_between(BODY, target_next_to_muzzle))


func test_it_never_points_backwards_when_the_target_is_between_body_and_muzzle() -> void:
	var target_between_body_and_muzzle := Vector2(540.0, 509.0)

	var angle_rad := Aim.launch_angle_rad(BODY, MUZZLE_RIGHT, target_between_body_and_muzzle)

	assert_gt(cos(angle_rad), 0.0, "weiter nach rechts, nicht zurück nach links")


func test_it_shoots_up_when_the_target_is_exactly_on_the_body_center() -> void:
	assert_eq(Aim.launch_angle_rad(BODY, MUZZLE_RIGHT, BODY), -PI / 2.0)


# angleBetween


func test_it_gives_the_usual_direction_right_is_0_down_is_plus_90_degrees_up_is_minus_90() -> void:
	assert_eq(Aim.angle_between(Vector2(0.0, 0.0), Vector2(10.0, 0.0)), 0.0)
	assert_almost_eq(Aim.angle_between(Vector2(0.0, 0.0), Vector2(0.0, 10.0)), PI / 2.0, 0.000001)
	assert_almost_eq(Aim.angle_between(Vector2(0.0, 0.0), Vector2(0.0, -10.0)), -PI / 2.0, 0.000001)


func test_it_goes_up_when_start_and_target_coincide() -> void:
	assert_eq(Aim.angle_between(Vector2(5.0, 5.0), Vector2(5.0, 5.0)), -PI / 2.0)
