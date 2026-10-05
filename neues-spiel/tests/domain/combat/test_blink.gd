extends GutTest

# Portiert aus blink.behavior.test.ts (TheIdle), "calculateBlinkTarget", 3 Tests in der Reihenfolge
# der Referenz (`Blink.calculate_target`), dahinter Zusätze. Die Grenzen sind hier ein `Rect2`
# (Ecke und Größe) statt `{ minX, maxX, minY, maxY }`: `Rect2(0, 0, 150, 150)` ist minX 0, maxX 150.
# Die Sprungweite kommt aus der `BlinkConfig` (250). Die Fähigkeit mit Abklingzeit:
# test_blink_ability.gd.

const WIDE_BOUNDS: Rect2 = Rect2(0.0, 0.0, 10000.0, 10000.0)

var _config: BlinkConfig


func before_each() -> void:
	_config = BlinkConfig.new()


# calculateBlinkTarget (Portierung)


func test_it_moves_by_the_full_configured_distance_when_the_direction_is_axis_aligned() -> void:
	var target := Blink.calculate_target(
		Vector2(100.0, 100.0), Vector2(1.0, 0.0), WIDE_BOUNDS, _config
	)

	assert_eq(target, Vector2(100.0 + _config.distance, 100.0))


func test_it_does_not_blink_further_diagonally_than_straight() -> void:
	# Die Richtung ist schon normalisiert (Wurzel 1/2 je Achse): Die Länge bleibt die Sprungweite.
	var diagonal_direction := Vector2(sqrt(0.5), sqrt(0.5))

	var target := Blink.calculate_target(Vector2.ZERO, diagonal_direction, WIDE_BOUNDS, _config)

	assert_almost_eq(target.length(), _config.distance, 0.001)


func test_it_clamps_the_target_to_the_arena_bounds() -> void:
	var bounds := Rect2(0.0, 0.0, 150.0, 150.0)

	var target := Blink.calculate_target(Vector2(100.0, 100.0), Vector2(1.0, 1.0), bounds, _config)

	assert_eq(target, Vector2(150.0, 150.0))


# Zusätze


func test_the_distance_comes_from_the_config() -> void:
	_config.distance = 100.0

	var target := Blink.calculate_target(
		Vector2(100.0, 100.0), Vector2(0.0, 1.0), WIDE_BOUNDS, _config
	)

	assert_eq(target, Vector2(100.0, 200.0))


func test_it_clamps_to_the_near_edges_too() -> void:
	# Von (50, 50) nach links oben: ohne Grenze (-200, -200), mit Grenze (10, 20).
	var bounds := Rect2(10.0, 20.0, 500.0, 500.0)

	var target := Blink.calculate_target(Vector2(50.0, 50.0), Vector2(-1.0, -1.0), bounds, _config)

	assert_eq(target, Vector2(10.0, 20.0))


func test_each_axis_is_clamped_on_its_own() -> void:
	# Nach rechts in die Wand, die y-Achse bleibt frei.
	var bounds := Rect2(0.0, 0.0, 300.0, 1000.0)

	var target := Blink.calculate_target(Vector2(200.0, 400.0), Vector2(1.0, 0.0), bounds, _config)

	assert_eq(target, Vector2(300.0, 400.0))


func test_a_blink_in_the_wall_does_not_move_at_all() -> void:
	var bounds := Rect2(0.0, 0.0, 300.0, 300.0)

	var target := Blink.calculate_target(Vector2(300.0, 150.0), Vector2(1.0, 0.0), bounds, _config)

	assert_eq(target, Vector2(300.0, 150.0))


func test_a_walkable_arena_rect_keeps_the_figure_one_hitbox_radius_from_the_edge() -> void:
	# Die Arena begrenzt mit dem Rechteck, in dem die Mitte der Figur liegen darf (Radius 18).
	var walkable := ArenaGeometry.get_walkable_rect(18.0, Vector2(1800.0, 1013.0))

	var target := Blink.calculate_target(
		Vector2(1700.0, 500.0), Vector2(1.0, 0.0), walkable, _config
	)

	assert_eq(target, Vector2(1782.0, 500.0))
