extends GutTest

# Neu, ohne TS-Vorlage: `FireballAttack.launch` und `FireballAttack.update` (fireball.behavior.ts in
# TheIdle) als reine Entscheidung je Feuerball: Start und ein Schritt. Treffer, Verlassen der Arena
# und Einschlag: test_fireball_flight_status.gd. Erwartet wird von Hand gerechnet: Geschwindigkeit
# 700, 3-4-5-Dreieck (Richtung zu (4, 3): 560 und 420). `Vector2` rechnet in 32 Bit; die Werte sind
# klein genug für 0,001.

const TOLERANCE: float = 0.001


func _roll(damage: float = 10.0, is_crit: bool = false) -> DamageRoll:
	return FlightFixture.roll(damage, is_crit)


# launch


func test_a_launch_starts_at_the_origin() -> void:
	var flight := FireballFlight.launch(Vector2(120.0, 340.0), 0.5, FlightFixture.SPEED, _roll())

	assert_eq(flight.position, Vector2(120.0, 340.0))


func test_the_velocity_points_in_the_flight_direction_with_the_projectile_speed() -> void:
	var speed := FlightFixture.SPEED
	var right := FireballFlight.launch(Vector2.ZERO, 0.0, speed, _roll())
	var down := FireballFlight.launch(Vector2.ZERO, PI / 2.0, speed, _roll())
	var left := FireballFlight.launch(Vector2.ZERO, PI, speed, _roll())
	var up := FireballFlight.launch(Vector2.ZERO, -PI / 2.0, speed, _roll())

	assert_almost_eq(right.velocity.x, 700.0, TOLERANCE)
	assert_almost_eq(right.velocity.y, 0.0, TOLERANCE)
	assert_almost_eq(down.velocity.y, 700.0, TOLERANCE)
	assert_almost_eq(left.velocity.x, -700.0, TOLERANCE)
	assert_almost_eq(up.velocity.y, -700.0, TOLERANCE)


func test_a_diagonal_has_the_same_speed_as_a_straight_flight() -> void:
	# Richtung (4, 3): 700 * 0,8 = 560 und 700 * 0,6 = 420.
	var flight := FireballFlight.launch(Vector2.ZERO, atan2(3.0, 4.0), FlightFixture.SPEED, _roll())

	assert_almost_eq(flight.velocity.x, 560.0, TOLERANCE)
	assert_almost_eq(flight.velocity.y, 420.0, TOLERANCE)
	assert_almost_eq(flight.velocity.length(), 700.0, TOLERANCE)


func test_the_speed_is_the_one_that_was_passed() -> void:
	var flight := FireballFlight.launch(Vector2.ZERO, 0.0, 123.0, _roll())

	assert_almost_eq(flight.velocity.x, 123.0, TOLERANCE)


func test_the_flight_carries_the_damage_that_was_rolled_at_launch() -> void:
	# Der Wurf fällt beim Abschuss, damit Wurf und Trefferauswertung nie verschiedene Werte sehen.
	var flight := FireballFlight.launch(Vector2.ZERO, 0.0, FlightFixture.SPEED, _roll(25.0, true))

	assert_eq(flight.damage_roll.damage, 25.0)
	assert_true(flight.damage_roll.is_crit)


# advance


func test_a_step_moves_it_by_velocity_times_time() -> void:
	var flight := FlightFixture.flight_at(Vector2(100.0, 100.0))

	flight.advance(0.1)

	assert_almost_eq(flight.position.x, 170.0, TOLERANCE)
	assert_almost_eq(flight.position.y, 100.0, TOLERANCE)


func test_two_half_steps_equal_one_step() -> void:
	var direction := atan2(3.0, 4.0)
	var speed := FlightFixture.SPEED
	var in_two_steps := FireballFlight.launch(Vector2(50.0, 60.0), direction, speed, _roll())
	var in_one_step := FireballFlight.launch(Vector2(50.0, 60.0), direction, speed, _roll())

	in_two_steps.advance(0.05)
	in_two_steps.advance(0.05)
	in_one_step.advance(0.1)

	assert_almost_eq(in_two_steps.position.x, in_one_step.position.x, TOLERANCE)
	assert_almost_eq(in_two_steps.position.y, in_one_step.position.y, TOLERANCE)


func test_no_time_leaves_it_where_it_is() -> void:
	var flight := FlightFixture.flight_at(Vector2(100.0, 100.0))

	flight.advance(0.0)

	assert_eq(flight.position, Vector2(100.0, 100.0))


func test_the_direction_does_not_change_in_flight() -> void:
	var flight := FireballFlight.launch(Vector2.ZERO, atan2(3.0, 4.0), FlightFixture.SPEED, _roll())

	flight.advance(0.2)
	flight.advance(0.3)

	assert_almost_eq(flight.velocity.x, 560.0, TOLERANCE)
	assert_almost_eq(flight.velocity.y, 420.0, TOLERANCE)
