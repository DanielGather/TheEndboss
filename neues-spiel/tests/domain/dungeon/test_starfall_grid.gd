extends GutTest

# Neu (PRD Fähigkeiten-Wandlung 4.1): das Raster des Sternenregens und seine Welle.


func test_the_area_is_centered_on_the_player_and_stays_in_the_world() -> void:
	var world := Vector2(3000, 2000)

	assert_eq(
		StarfallGrid.build_area(Vector2(1500, 1000), Vector2(1000, 600), world),
		Rect2(Vector2(1000, 700), Vector2(1000, 600))
	)
	assert_eq(
		StarfallGrid.build_area(Vector2(100, 100), Vector2(1000, 600), world).position,
		Vector2.ZERO,
		"an der Weltecke"
	)
	assert_eq(
		StarfallGrid.build_area(Vector2(100, 100), Vector2(5000, 600), world).size.x,
		3000.0,
		"nie breiter als die Welt"
	)


func test_the_points_cover_the_area_evenly() -> void:
	var area := Rect2(Vector2(0, 0), Vector2(1000, 600))

	var points := StarfallGrid.build_points(area, 300.0, 80)

	assert_eq(points.size(), 4 * 2)
	for point in points:
		assert_true(area.has_point(point), str(point))
	assert_eq(points[0], Vector2(125, 150))


func test_too_many_points_make_the_grid_coarser() -> void:
	var area := Rect2(Vector2(0, 0), Vector2(2000, 1200))

	var points := StarfallGrid.build_points(area, 100.0, 30)

	assert_true(points.size() <= 30, str(points.size()))
	assert_gt(points.size(), 10)


func test_the_wave_starts_on_one_side_and_ends_on_the_other() -> void:
	var area := Rect2(Vector2(0, 0), Vector2(1000, 600))

	assert_eq(
		StarfallGrid.get_delay_ms(Vector2(0, 300), area, StarfallGrid.Sweep.LEFT_TO_RIGHT, 1000.0),
		0.0
	)
	assert_eq(
		StarfallGrid.get_delay_ms(
			Vector2(1000, 300), area, StarfallGrid.Sweep.LEFT_TO_RIGHT, 1000.0
		),
		1000.0
	)
	assert_eq(
		StarfallGrid.get_delay_ms(
			Vector2(500, 150), area, StarfallGrid.Sweep.BOTTOM_TO_TOP, 1000.0
		),
		750.0
	)
