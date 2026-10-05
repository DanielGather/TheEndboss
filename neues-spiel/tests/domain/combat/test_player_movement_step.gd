extends GutTest

# Portiert aus `BossGame.updatePlayerMovement` (TheIdle): der Schritt der Bewegung (Richtung mal
# Geschwindigkeit mal Zeit, dann an den Rand der Arena begrenzt, Radius der Hitbox als Rand). Die
# Referenz hat dazu keinen Test, alle Tests sind neu, Werte von Hand gerechnet.

const ARENA_SIZE: Vector2 = Vector2(1800.0, 1013.0)
const HITBOX_RADIUS: float = 18.0  # 6 px Radius der Config mal Skalierung 3

# advance_position: BossGame.updatePlayerMovement (Bewegung, dann an den Rand der Arena
# begrenzen, Radius der Hitbox als Rand)


func test_a_step_moves_by_speed_times_time() -> void:
	# 400 px/s (Basiswert der Charakterwerte) eine halbe Sekunde nach rechts: 200 px.
	var advanced := PlayerMovement.advance_position(
		Vector2(500.0, 500.0), Vector2(1.0, 0.0), 400.0, 0.5, HITBOX_RADIUS, ARENA_SIZE
	)

	assert_eq(advanced, Vector2(700.0, 500.0))


func test_no_input_means_no_step() -> void:
	var advanced := PlayerMovement.advance_position(
		Vector2(500.0, 500.0), Vector2.ZERO, 400.0, 1.0, HITBOX_RADIUS, ARENA_SIZE
	)

	assert_eq(advanced, Vector2(500.0, 500.0))


func test_no_time_means_no_step() -> void:
	var advanced := PlayerMovement.advance_position(
		Vector2(500.0, 500.0), Vector2(1.0, 1.0), 400.0, 0.0, HITBOX_RADIUS, ARENA_SIZE
	)

	assert_eq(advanced, Vector2(500.0, 500.0))


func test_a_diagonal_step_is_as_long_as_a_straight_one() -> void:
	# Eine Sekunde mit 400 px/s: Beide Wege sind 400 lang (die Diagonale je 282,84 pro Achse).
	var start := Vector2(500.0, 500.0)
	var straight := PlayerMovement.advance_position(
		start, Vector2(1.0, 0.0), 400.0, 1.0, HITBOX_RADIUS, ARENA_SIZE
	)
	var diagonal := PlayerMovement.advance_position(
		start, Vector2(1.0, 1.0), 400.0, 1.0, HITBOX_RADIUS, ARENA_SIZE
	)

	assert_almost_eq(start.distance_to(straight), 400.0, 0.001)
	assert_almost_eq(start.distance_to(diagonal), 400.0, 0.001)
	assert_almost_eq(diagonal.x, 782.843, 0.001)
	assert_almost_eq(diagonal.y, 782.843, 0.001)


func test_the_speed_comes_from_the_parameter() -> void:
	# 600 px/s ist die Obergrenze der Charakterwerte (`move_speed`, max 600).
	var advanced := PlayerMovement.advance_position(
		Vector2(100.0, 100.0), Vector2(0.0, 1.0), 600.0, 0.5, HITBOX_RADIUS, ARENA_SIZE
	)

	assert_eq(advanced, Vector2(100.0, 400.0))


func test_the_right_edge_stops_the_figure_one_radius_before_the_arena_ends() -> void:
	# Breite 1800 minus Radius 18 = 1782.
	var advanced := PlayerMovement.advance_position(
		Vector2(1790.0, 500.0), Vector2(1.0, 0.0), 400.0, 1.0, HITBOX_RADIUS, ARENA_SIZE
	)

	assert_eq(advanced, Vector2(1782.0, 500.0))


func test_the_top_left_corner_stops_the_figure_at_the_radius() -> void:
	var advanced := PlayerMovement.advance_position(
		Vector2(20.0, 20.0), Vector2(-1.0, -1.0), 400.0, 1.0, HITBOX_RADIUS, ARENA_SIZE
	)

	assert_eq(advanced, Vector2(18.0, 18.0))


func test_the_bottom_edge_stops_the_figure_one_radius_before_the_arena_ends() -> void:
	# Höhe 1013 minus Radius 18 = 995.
	var advanced := PlayerMovement.advance_position(
		Vector2(900.0, 990.0), Vector2(0.0, 1.0), 400.0, 1.0, HITBOX_RADIUS, ARENA_SIZE
	)

	assert_eq(advanced, Vector2(900.0, 995.0))


func test_the_figure_slides_along_a_wall() -> void:
	# An der rechten Wand bleibt x stehen, y läuft weiter (jede Achse für sich).
	var advanced := PlayerMovement.advance_position(
		Vector2(1782.0, 500.0), Vector2(1.0, -1.0), 400.0, 1.0, HITBOX_RADIUS, ARENA_SIZE
	)

	assert_eq(advanced.x, 1782.0)
	assert_almost_eq(advanced.y, 217.157, 0.001)
