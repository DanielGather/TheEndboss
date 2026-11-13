extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss3_Seelenhirte, Abschnitte 3.3 und 3.6): ein Punkt am Rand
# der Arena (um `inset` nach innen versetzt), weit genug von einem Punkt entfernt; Opferseele und
# Schildträger erscheinen dort. Arena 1800 × 1013, Versatz 26: Rand (26, 26) bis (1774, 987).

const ARENA_SIZE: Vector2 = Vector2(1800.0, 1013.0)


func _is_on_the_edge(point: Vector2) -> bool:
	return (
		is_equal_approx(point.x, 26.0)
		or is_equal_approx(point.x, 1774.0)
		or is_equal_approx(point.y, 26.0)
		or is_equal_approx(point.y, 987.0)
	)


func test_the_point_lies_on_the_edge_far_enough_away() -> void:
	var away_from := Vector2(900.0, 506.0)
	for seed_value in range(1, 41):
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value

		var point := ArenaEdge.pick_point(ARENA_SIZE, 26.0, away_from, 800.0, 16, rng)

		assert_true(_is_on_the_edge(point), "Seed %d: %s" % [seed_value, point])
		assert_gte(point.distance_to(away_from), 800.0, "Seed %d" % seed_value)


func test_without_a_far_enough_point_the_farthest_corner_is_used() -> void:
	var rng := RandomNumberGenerator.new()

	var point := ArenaEdge.pick_point(ARENA_SIZE, 26.0, Vector2(300.0, 200.0), 5000.0, 16, rng)

	assert_eq(point, Vector2(1774.0, 987.0))


func test_the_fraction_walks_clockwise_around_the_edge() -> void:
	var edge := Rect2(Vector2(26.0, 26.0), Vector2(1748.0, 961.0))

	assert_eq(ArenaEdge.point_on_edge(edge, 0.0), Vector2(26.0, 26.0))
	assert_eq(ArenaEdge.point_on_edge(edge, 0.25), Vector2(1380.5, 26.0))
	assert_eq(ArenaEdge.point_on_edge(edge, 0.5), Vector2(1774.0, 987.0))
	assert_eq(ArenaEdge.point_on_edge(edge, 0.75), Vector2(419.5, 987.0))
