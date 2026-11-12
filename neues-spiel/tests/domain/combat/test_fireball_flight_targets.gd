extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Seelenhirte, Abschnitt 2 und 6): Ein Feuerball trifft das erste
# Ziel auf seinem Weg. Berührt er in einem Frame mehrere, gewinnt das, in das er auf seiner Bahn
# zuerst eingetreten ist (nicht die Reihenfolge der Liste). Berührung wie bei `get_status`: Abstand
# der Mitten <= Trefferradius (22,5) plus Radius des Ziels.

const HIT_RADIUS: float = FlightFixture.HIT_RADIUS


func _target(target_id: int, center: Vector2, radius: float) -> CombatTarget:
	return CombatTarget.create(
		target_id, CircleHitbox.create(center, radius), CombatTarget.Kind.ADD
	)


func test_without_targets_nothing_is_struck() -> void:
	var flight := FlightFixture.flight_at(Vector2(100.0, 500.0))

	assert_null(flight.find_first_target([] as Array[CombatTarget], HIT_RADIUS))


func test_targets_out_of_reach_are_not_struck() -> void:
	var flight := FlightFixture.flight_at(Vector2(100.0, 500.0))
	var targets: Array[CombatTarget] = [_target(1, Vector2(200.0, 500.0), 10.0)]

	assert_null(flight.find_first_target(targets, HIT_RADIUS))


func test_the_touched_target_is_struck_among_far_ones() -> void:
	# Abstand 30 <= 22,5 + 10.
	var flight := FlightFixture.flight_at(Vector2(100.0, 500.0))
	var targets: Array[CombatTarget] = [
		_target(1, Vector2(900.0, 900.0), 10.0),
		_target(2, Vector2(130.0, 500.0), 10.0),
		_target(3, Vector2(400.0, 100.0), 10.0),
	]

	assert_eq(flight.find_first_target(targets, HIT_RADIUS).target_id, 2)


func test_the_touch_counts_exactly_on_the_sum_of_the_radii() -> void:
	var flight := FlightFixture.flight_at(Vector2(100.0, 500.0))
	var on_the_edge: Array[CombatTarget] = [_target(1, Vector2(132.5, 500.0), 10.0)]
	var just_beyond: Array[CombatTarget] = [_target(1, Vector2(133.0, 500.0), 10.0)]

	assert_not_null(flight.find_first_target(on_the_edge, HIT_RADIUS))
	assert_null(flight.find_first_target(just_beyond, HIT_RADIUS))


func test_of_two_touched_targets_the_one_entered_first_on_the_way_is_struck() -> void:
	# Feuerball bei (150, 500) nach rechts. Schildträger (140, 500), Radius 30: Eintritt 62,5 vor
	# der Kugel; Boss (200, 500), Radius 55: Eintritt 27,5 vor ihr. Der Schildträger lag zuerst auf
	# dem Weg, auch wenn der Boss in der Liste vorn steht.
	var flight := FlightFixture.flight_at(Vector2(150.0, 500.0))
	var targets: Array[CombatTarget] = [
		_target(0, Vector2(200.0, 500.0), 55.0),
		_target(5, Vector2(140.0, 500.0), 30.0),
	]

	assert_eq(flight.find_first_target(targets, HIT_RADIUS).target_id, 5)


func test_the_entry_point_counts_not_the_distance_of_the_middle() -> void:
	# Nach rechts bei (100, 500). Großes Ziel (160, 500), Radius 80: Eintritt 60 − 102,5 = −42,5.
	# Kleines Ziel (110, 500), Radius 5: Eintritt 10 − 27,5 = −17,5. Das große lag zuerst auf dem
	# Weg, obwohl die Mitte des kleinen näher ist.
	var flight := FlightFixture.flight_at(Vector2(100.0, 500.0))
	var targets: Array[CombatTarget] = [
		_target(1, Vector2(110.0, 500.0), 5.0),
		_target(2, Vector2(160.0, 500.0), 80.0),
	]

	assert_eq(flight.find_first_target(targets, HIT_RADIUS).target_id, 2)
