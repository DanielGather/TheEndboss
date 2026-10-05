extends GutTest

# Neu, ohne TS-Vorlage: die Auswertung in `FireballAttack.update` (fireball.behavior.ts in TheIdle)
# je Feuerball: Treffer, noch in der Luft oder die Arena verlassen, dazu der Ort des Einschlags.
# Treffer sind reine Kreis-Mathematik (Regel 10): Abstand der Mitten <= Radius des Feuerballs plus
# Radius des Ziels. Arena 1800 x 1013, Rand 30 und Trefferradius 22,5 wie in den Configs
# (`FlightFixture`). Start und Schritt: test_fireball_flight.gd.

const ARENA: Vector2 = FlightFixture.ARENA
const HIT_RADIUS: float = FlightFixture.HIT_RADIUS
const MARGIN: float = FlightFixture.MARGIN


func _status_at(position: Vector2, target: CircleHitbox) -> FireballFlight.Status:
	return FlightFixture.status_at(position, target)


func _far_target() -> CircleHitbox:
	return FlightFixture.far_target()


# Treffer


func test_a_fireball_far_from_everything_is_still_flying() -> void:
	assert_eq(_status_at(Vector2(100.0, 100.0), _far_target()), FireballFlight.Status.FLYING)


func test_touching_the_target_exactly_is_a_hit() -> void:
	# Ziel (500, 300) mit Radius 40, Feuerball 22,5: Berührung bei Abstand 62,5.
	var target := CircleHitbox.create(Vector2(500.0, 300.0), 40.0)

	assert_eq(_status_at(Vector2(437.5, 300.0), target), FireballFlight.Status.HIT)


func test_just_outside_the_touching_distance_is_no_hit() -> void:
	var target := CircleHitbox.create(Vector2(500.0, 300.0), 40.0)

	assert_eq(_status_at(Vector2(437.4, 300.0), target), FireballFlight.Status.FLYING)


func test_a_hit_works_from_every_side() -> void:
	var target := CircleHitbox.create(Vector2(500.0, 300.0), 40.0)
	var inside_offsets: Array[Vector2] = [
		Vector2(0.0, 60.0), Vector2(0.0, -60.0), Vector2(60.0, 0.0), Vector2(-60.0, 0.0)
	]

	for offset in inside_offsets:
		assert_eq(
			_status_at(target.center + offset, target), FireballFlight.Status.HIT, "%s" % offset
		)


func test_the_hit_radius_comes_from_the_caller_not_from_a_constant() -> void:
	# Bei 62,6 Abstand und Radius 40: mit 22,5 knapp vorbei, mit 23 getroffen.
	var target := CircleHitbox.create(Vector2(500.0, 300.0), 40.0)
	var flight := FlightFixture.flight_at(Vector2(437.4, 300.0))

	assert_eq(flight.get_status(target, 22.5, ARENA, MARGIN), FireballFlight.Status.FLYING)
	assert_eq(flight.get_status(target, 23.0, ARENA, MARGIN), FireballFlight.Status.HIT)


func test_a_step_that_reaches_the_target_makes_the_status_a_hit() -> void:
	# Start (400, 300), Ziel (500, 300) mit Radius 10: nach 0,1 s bei x = 470, Abstand 30 <= 32,5.
	var target := CircleHitbox.create(Vector2(500.0, 300.0), 10.0)
	var flight := FlightFixture.flight_at(Vector2(400.0, 300.0))
	assert_eq(flight.get_status(target, HIT_RADIUS, ARENA, MARGIN), FireballFlight.Status.FLYING)

	flight.advance(0.1)

	assert_eq(flight.get_status(target, HIT_RADIUS, ARENA, MARGIN), FireballFlight.Status.HIT)


# Die Arena verlassen (der Rand liegt `exit_margin` außerhalb)


func test_it_leaves_the_arena_beyond_the_margin_on_every_side() -> void:
	var left := _status_at(Vector2(-30.1, 500.0), _far_target())
	var right := _status_at(Vector2(1830.1, 500.0), _far_target())
	var top := _status_at(Vector2(900.0, -30.1), _far_target())
	var bottom := _status_at(Vector2(900.0, 1043.1), _far_target())

	assert_eq(left, FireballFlight.Status.LEFT_ARENA)
	assert_eq(right, FireballFlight.Status.LEFT_ARENA)
	assert_eq(top, FireballFlight.Status.LEFT_ARENA)
	assert_eq(bottom, FireballFlight.Status.LEFT_ARENA)


func test_exactly_at_the_margin_it_is_still_flying() -> void:
	# Die Referenz vergleicht mit `<` und `>`: Genau auf dem Rand ist der Feuerball noch in der Luft.
	var left := _status_at(Vector2(-30.0, 500.0), _far_target())
	var right := _status_at(Vector2(1830.0, 500.0), _far_target())
	var top := _status_at(Vector2(900.0, -30.0), _far_target())
	var bottom := _status_at(Vector2(900.0, 1043.0), _far_target())

	assert_eq(left, FireballFlight.Status.FLYING)
	assert_eq(right, FireballFlight.Status.FLYING)
	assert_eq(top, FireballFlight.Status.FLYING)
	assert_eq(bottom, FireballFlight.Status.FLYING)


func test_a_fireball_on_the_edge_of_the_arena_is_flying() -> void:
	assert_eq(_status_at(Vector2(0.0, 0.0), _far_target()), FireballFlight.Status.FLYING)
	assert_eq(_status_at(Vector2(1800.0, 1013.0), _far_target()), FireballFlight.Status.FLYING)


func test_the_margin_comes_from_the_caller() -> void:
	var flight := FlightFixture.flight_at(Vector2(-10.0, 500.0))
	var target := _far_target()

	assert_eq(flight.get_status(target, HIT_RADIUS, ARENA, 30.0), FireballFlight.Status.FLYING)
	assert_eq(flight.get_status(target, HIT_RADIUS, ARENA, 5.0), FireballFlight.Status.LEFT_ARENA)


func test_a_hit_counts_before_leaving_the_arena() -> void:
	# Das Ziel steht am Rand, der Feuerball ist schon hinter der Linie, berührt es aber noch.
	var target := CircleHitbox.create(Vector2(-100.0, 500.0), 80.0)

	assert_eq(_status_at(Vector2(-40.0, 500.0), target), FireballFlight.Status.HIT)


# Ohne Ziel (ein Release-Build ohne Gegner): nichts zu treffen, der Feuerball fliegt nur


func test_without_a_target_a_fireball_inside_the_arena_is_flying() -> void:
	var flight := FlightFixture.flight_at(Vector2(900.0, 500.0))

	assert_eq(flight.get_status(null, HIT_RADIUS, ARENA, MARGIN), FireballFlight.Status.FLYING)


func test_without_a_target_it_still_leaves_the_arena() -> void:
	var flight := FlightFixture.flight_at(Vector2(1831.0, 500.0))

	assert_eq(flight.get_status(null, HIT_RADIUS, ARENA, MARGIN), FireballFlight.Status.LEFT_ARENA)


# Der Ort des Einschlags: ein Fehlschuss schlägt am Rand der Arena ein, nicht außerhalb


func test_a_miss_impacts_at_the_clamped_position_on_the_arena_edge() -> void:
	var left := FlightFixture.flight_at(Vector2(-35.0, 500.0)).get_impact_position(ARENA)
	var right := FlightFixture.flight_at(Vector2(1850.0, 500.0)).get_impact_position(ARENA)
	var top := FlightFixture.flight_at(Vector2(900.0, -40.0)).get_impact_position(ARENA)
	var bottom := FlightFixture.flight_at(Vector2(900.0, 1050.0)).get_impact_position(ARENA)
	var corner := FlightFixture.flight_at(Vector2(1900.0, 1100.0)).get_impact_position(ARENA)

	assert_eq(left, Vector2(0.0, 500.0))
	assert_eq(right, Vector2(1800.0, 500.0))
	assert_eq(top, Vector2(900.0, 0.0))
	assert_eq(bottom, Vector2(900.0, 1013.0))
	assert_eq(corner, ARENA)


func test_a_position_inside_the_arena_is_not_moved() -> void:
	var inside := FlightFixture.flight_at(Vector2(640.0, 480.0)).get_impact_position(ARENA)

	assert_eq(inside, Vector2(640.0, 480.0))
