extends GutTest

# Portiert aus arenaGeometry.ts (TheIdle, game/arena/); die Referenz hat dazu keinen Test, alle
# Tests sind neu. Erwartete Werte von Hand gerechnet (3-4-5-Dreiecke), nicht aus dem Code
# abgeleitet. Dazu die Ersatzfunktionen für `computeArenaViewport` (Einpassung der Arena ins
# Fenster, jetzt der Zoom einer Camera2D, Beschluss 12) und das Begrenzen der Figur auf die Arena
# aus `BossGame.updatePlayerMovement` (Radius der Hitbox als Rand).

const SMALL_ARENA: Vector2 = Vector2(300.0, 400.0)
const REAL_ARENA: Vector2 = Vector2(1800.0, 1013.0)

# distance_to_farthest_corner


func test_the_farthest_corner_from_a_corner_is_the_opposite_one() -> void:
	# Von (0, 0) ist (300, 400) am weitesten: 3-4-5, also 500.
	var distance := ArenaGeometry.distance_to_farthest_corner(Vector2(0.0, 0.0), SMALL_ARENA)

	assert_almost_eq(distance, 500.0, 0.0001)


func test_the_farthest_corner_from_another_corner_is_still_the_diagonal() -> void:
	# Von (300, 0) ist (0, 400) am weitesten, ebenfalls 500.
	var distance := ArenaGeometry.distance_to_farthest_corner(Vector2(300.0, 0.0), SMALL_ARENA)

	assert_almost_eq(distance, 500.0, 0.0001)


func test_every_corner_is_equally_far_from_the_center() -> void:
	# Die Hälfte der Diagonale: 250.
	var distance := ArenaGeometry.distance_to_farthest_corner(Vector2(150.0, 200.0), SMALL_ARENA)

	assert_almost_eq(distance, 250.0, 0.0001)


func test_the_farthest_corner_of_an_off_center_point_is_the_one_across() -> void:
	# Von (100, 100): (0, 0) 141,4; (300, 0) 223,6; (0, 400) 316,2; (300, 400) 360,555.
	var distance := ArenaGeometry.distance_to_farthest_corner(Vector2(100.0, 100.0), SMALL_ARENA)

	assert_almost_eq(distance, 360.5551, 0.0001)


func test_the_real_arena_from_its_center_and_from_a_corner() -> void:
	# sqrt(900² + 506,5²) und sqrt(1800² + 1013²), gerechnet mit der Arena aus arena.config.ts.
	var from_center := ArenaGeometry.distance_to_farthest_corner(REAL_ARENA / 2.0, REAL_ARENA)
	var from_corner := ArenaGeometry.distance_to_farthest_corner(Vector2.ZERO, REAL_ARENA)

	# Vector2 rechnet in 32 Bit (Schrittweite bei 2000 etwa 0,0002): Toleranz 0,001.
	assert_almost_eq(from_center, 1032.73532, 0.001)
	assert_almost_eq(from_corner, 2065.47065, 0.001)


func test_a_point_outside_the_arena_is_measured_to_the_farthest_corner_too() -> void:
	# Von (-300, -400) ist (300, 400) am weitesten: 600 und 800 gehen auf, also 1000.
	var distance := ArenaGeometry.distance_to_farthest_corner(Vector2(-300.0, -400.0), SMALL_ARENA)

	assert_almost_eq(distance, 1000.0, 0.0001)


# get_walkable_rect und clamp_to_arena


func test_the_walkable_rect_is_the_arena_shrunk_by_the_radius_on_every_side() -> void:
	var walkable_rect := ArenaGeometry.get_walkable_rect(18.0, SMALL_ARENA)

	assert_eq(walkable_rect.position, Vector2(18.0, 18.0))
	assert_eq(walkable_rect.end, Vector2(282.0, 382.0))


func test_a_position_inside_stays_where_it_is() -> void:
	var clamped := ArenaGeometry.clamp_to_arena(Vector2(120.0, 250.0), 18.0, SMALL_ARENA)

	assert_eq(clamped, Vector2(120.0, 250.0))


func test_a_position_left_of_and_above_the_arena_is_pulled_to_the_minimum() -> void:
	var clamped := ArenaGeometry.clamp_to_arena(Vector2(-50.0, -1.0), 18.0, SMALL_ARENA)

	assert_eq(clamped, Vector2(18.0, 18.0))


func test_a_position_right_of_and_below_the_arena_is_pulled_to_the_maximum() -> void:
	# Breite 300 minus Radius 18 = 282, Höhe 400 minus 18 = 382.
	var clamped := ArenaGeometry.clamp_to_arena(Vector2(999.0, 401.0), 18.0, SMALL_ARENA)

	assert_eq(clamped, Vector2(282.0, 382.0))


func test_each_axis_is_clamped_on_its_own() -> void:
	var clamped := ArenaGeometry.clamp_to_arena(Vector2(-5.0, 200.0), 18.0, SMALL_ARENA)

	assert_eq(clamped, Vector2(18.0, 200.0))


func test_a_position_exactly_on_the_edge_of_the_walkable_rect_is_kept() -> void:
	var clamped := ArenaGeometry.clamp_to_arena(Vector2(18.0, 382.0), 18.0, SMALL_ARENA)

	assert_eq(clamped, Vector2(18.0, 382.0))


func test_a_radius_of_zero_clamps_to_the_arena_itself() -> void:
	var clamped := ArenaGeometry.clamp_to_arena(Vector2(400.0, -3.0), 0.0, SMALL_ARENA)

	assert_eq(clamped, Vector2(300.0, 0.0))


# compute_fit_zoom (Ersatz für computeArenaViewport: scale = min(Breite/Breite, Höhe/Höhe))


func test_a_view_twice_as_large_zooms_by_two() -> void:
	var zoom := ArenaGeometry.compute_fit_zoom(Vector2(3200.0, 1800.0), Vector2(1600.0, 900.0))

	assert_almost_eq(zoom, 2.0, 0.0001)


func test_a_view_half_as_large_zooms_by_a_half() -> void:
	var zoom := ArenaGeometry.compute_fit_zoom(Vector2(800.0, 450.0), Vector2(1600.0, 900.0))

	assert_almost_eq(zoom, 0.5, 0.0001)


func test_a_view_that_is_too_narrow_is_limited_by_its_width() -> void:
	# Höhe würde 2 erlauben, die Breite nur 1.
	var zoom := ArenaGeometry.compute_fit_zoom(Vector2(1600.0, 1800.0), Vector2(1600.0, 900.0))

	assert_almost_eq(zoom, 1.0, 0.0001)


func test_a_view_that_is_too_flat_is_limited_by_its_height() -> void:
	# Breite würde 2 erlauben, die Höhe nur 1.
	var zoom := ArenaGeometry.compute_fit_zoom(Vector2(3200.0, 900.0), Vector2(1600.0, 900.0))

	assert_almost_eq(zoom, 1.0, 0.0001)


func test_the_real_arena_in_the_base_window_is_limited_by_its_height() -> void:
	# 1920 / 1800 = 1,0667, 1080 / 1013 = 1,06614: die Höhe begrenzt (Beschluss 12, praktisch kein
	# Rand).
	var zoom := ArenaGeometry.compute_fit_zoom(Vector2(1920.0, 1080.0), REAL_ARENA)

	assert_almost_eq(zoom, 1.06614, 0.00001)


func test_an_empty_view_falls_back_to_zoom_one() -> void:
	# Die Referenz rechnet `Math.min(...) || 1`: Ein Zoom von 0 oder NaN gäbe eine unbrauchbare Kamera.
	assert_eq(ArenaGeometry.compute_fit_zoom(Vector2.ZERO, REAL_ARENA), 1.0)
	assert_eq(ArenaGeometry.compute_fit_zoom(Vector2(1920.0, 0.0), REAL_ARENA), 1.0)


func test_an_empty_view_of_an_empty_arena_falls_back_to_zoom_one() -> void:
	# 0 / 0 ist keine Zahl (NaN); der Zoom bleibt trotzdem benutzbar.
	assert_eq(ArenaGeometry.compute_fit_zoom(Vector2.ZERO, Vector2.ZERO), 1.0)
