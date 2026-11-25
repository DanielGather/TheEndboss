extends GutTest

# Neu (PRD Boss4_Archivar, Abschnitt 6.3): Bewegung und Feuerball in einem Bereich, der nicht im
# Ursprung beginnt. Der Korridor liegt bei y = 1400.

const CORRIDOR: Rect2 = Rect2(0.0, 1400.0, 7200.0, 432.0)


func test_the_player_stays_in_the_rect() -> void:
	var moved := PlayerMovement.advance_position_in(
		Vector2(100.0, 1430.0), Vector2.UP, 400.0, 1.0, 18.0, CORRIDOR
	)

	assert_eq(moved, Vector2(100.0, 1418.0))


func test_a_rect_at_the_origin_is_the_arena() -> void:
	var size := Vector2(1800.0, 1013.0)

	assert_eq(
		ArenaGeometry.get_walkable_rect_in(18.0, Rect2(Vector2.ZERO, size)),
		ArenaGeometry.get_walkable_rect(18.0, size)
	)


func test_a_fireball_leaves_the_rect_and_hits_its_edge() -> void:
	var flight := FireballFlight.launch(
		Vector2(100.0, 1410.0), -PI / 2.0, 700.0, DamageRoll.create(1.0, false)
	)
	assert_eq(flight.get_status_in(null, 22.5, CORRIDOR, 60.0), FireballFlight.Status.FLYING)
	flight.advance(0.2)

	assert_eq(flight.get_status_in(null, 22.5, CORRIDOR, 60.0), FireballFlight.Status.LEFT_ARENA)
	assert_almost_eq(flight.get_impact_position_in(CORRIDOR).y, 1400.0, 0.001)
