extends GutTest

# Neu (PRD Boss4_Archivar, Abschnitte 6.2, 8.2 und 15): Gleiten an Wand und Abgrund, Blink und
# Kacheln. Zellen zu 48 Einheiten, Figur mit Radius 18.

const RADIUS: float = 18.0
const TILES_PATH: String = "res://src/config/archivist/archivist_floor_tiles.tres"

var arena_floor: ArenaFloor


func before_each() -> void:
	arena_floor = ArenaFloor.create(Vector2.ZERO, Vector2i(10, 10), 48.0)


func _set_column(x: int, kind: ArenaFloor.CellKind) -> void:
	for y in 10:
		arena_floor.set_cell(Vector2i(x, y), kind)


func _move(from: Vector2, to: Vector2) -> Vector2:
	return arena_floor.resolve_move(CircleHitbox.create(from, RADIUS), to)


func _blink(from: Vector2, to: Vector2) -> Vector2:
	return arena_floor.resolve_blink(from, to, RADIUS)


func test_a_new_floor_is_walkable_everywhere() -> void:
	assert_true(arena_floor.is_walkable_at(Vector2(100.0, 100.0)))
	assert_true(arena_floor.is_walkable_at(Vector2(-100.0, 100.0)), "außerhalb begrenzt die Arena")
	assert_eq(_move(Vector2(100.0, 100.0), Vector2(140.0, 130.0)), Vector2(140.0, 130.0))


func test_the_player_stops_at_every_blocked_cell_and_glides_along() -> void:
	for kind: ArenaFloor.CellKind in [
		ArenaFloor.CellKind.VOID, ArenaFloor.CellKind.WALL, ArenaFloor.CellKind.BLINK_WALL
	]:
		_set_column(4, kind)
		assert_false(arena_floor.is_walkable_at(Vector2(200.0, 100.0)))
		# Die Spalte beginnt bei 192: Die Mitte bleibt bei 192 - 18 = 174, y geht weiter.
		var moved := _move(Vector2(160.0, 100.0), Vector2(200.0, 140.0))
		assert_almost_eq(moved.x, 174.0, 0.001)
		assert_eq(moved.y, 140.0)
		# Von rechts: 240 + 18.
		assert_almost_eq(_move(Vector2(270.0, 100.0), Vector2(230.0, 100.0)).x, 258.0, 0.001)


func test_gliding_at_contact_does_not_stick() -> void:
	_set_column(4, ArenaFloor.CellKind.VOID)
	var point := Vector2(160.0, 60.0)
	for step in 50:
		point = _move(point, point + Vector2(5.0, 5.0))

	assert_almost_eq(point.x, 174.0, 0.02)
	assert_almost_eq(point.y, 310.0, 0.02)


func test_a_fast_step_does_not_jump_over_a_cell() -> void:
	_set_column(4, ArenaFloor.CellKind.WALL)

	assert_almost_eq(_move(Vector2(100.0, 100.0), Vector2(400.0, 100.0)).x, 174.0, 0.001)


func test_a_circle_touches_a_corner_as_a_circle() -> void:
	arena_floor.set_cell(Vector2i(4, 4), ArenaFloor.CellKind.WALL)
	# Die Ecke liegt bei (192, 192). 10 darüber reicht der Kreis um sqrt(18² - 10²) an sie heran.
	var moved := _move(Vector2(150.0, 182.0), Vector2(190.0, 182.0))

	assert_almost_eq(moved.x, 192.0 - sqrt(224.0), 0.001)


func test_a_circle_in_a_fallen_cell_gets_out_but_not_deeper() -> void:
	arena_floor.set_cell(Vector2i(4, 4), ArenaFloor.CellKind.VOID)
	var stuck := Vector2(185.0, 216.0)

	assert_eq(_move(stuck, stuck + Vector2(10.0, 0.0)), stuck)
	assert_eq(_move(stuck, stuck - Vector2(10.0, 0.0)), stuck - Vector2(10.0, 0.0))


func test_a_blink_stops_before_a_golden_wall() -> void:
	_set_column(4, ArenaFloor.CellKind.WALL)
	var landing := _blink(Vector2(100.0, 100.0), Vector2(350.0, 100.0))

	assert_between(landing.x, 166.0, 174.01, "höchstens ein Schritt vor der Berührung")
	assert_eq(landing.y, 100.0)


func test_a_blink_passes_a_blue_white_wall() -> void:
	_set_column(4, ArenaFloor.CellKind.BLINK_WALL)

	assert_eq(_blink(Vector2(100.0, 100.0), Vector2(350.0, 100.0)), Vector2(350.0, 100.0))


func test_a_blink_never_ends_inside_a_blue_white_wall() -> void:
	_set_column(4, ArenaFloor.CellKind.BLINK_WALL)

	assert_between(_blink(Vector2(100.0, 100.0), Vector2(210.0, 100.0)).x, 166.0, 174.01)


func test_a_blink_lands_in_the_void() -> void:
	_set_column(4, ArenaFloor.CellKind.VOID)
	var landing := _blink(Vector2(100.0, 100.0), Vector2(216.0, 100.0))

	assert_eq(landing, Vector2(216.0, 100.0))
	assert_false(arena_floor.is_walkable_at(landing))


func test_the_rescue_is_the_nearest_floor() -> void:
	arena_floor.fill(ArenaFloor.CellKind.VOID)
	arena_floor.set_cell(Vector2i(1, 1), ArenaFloor.CellKind.FLOOR)
	arena_floor.set_cell(Vector2i(8, 8), ArenaFloor.CellKind.FLOOR)

	assert_eq(arena_floor.nearest_floor_center(Vector2(200.0, 200.0)), Vector2(72.0, 72.0))
	assert_eq(arena_floor.nearest_floor_center(Vector2(400.0, 300.0)), Vector2(408.0, 408.0))


func test_a_floor_can_begin_elsewhere() -> void:
	var corridor := ArenaFloor.create(Vector2(0.0, 1400.0), Vector2i(150, 9), 48.0)
	corridor.set_cell(Vector2i(2, 1), ArenaFloor.CellKind.VOID)

	assert_false(corridor.is_walkable_at(Vector2(120.0, 1460.0)))
	assert_eq(corridor.get_center(Vector2i(2, 1)), Vector2(120.0, 1472.0))


# Kacheln


func _choose(x: int, y: int) -> Vector2i:
	return ArenaFloorTiles.choose(
		arena_floor, Vector2i(x, y), load(TILES_PATH) as ArenaFloorTilesConfig
	)


func test_the_real_tiles_are_valid() -> void:
	assert_eq((load(TILES_PATH) as ArenaFloorTilesConfig).validate(), [] as Array[String])
	assert_eq(ArenaFloorTilesConfig.new().validate().size(), 5)


func test_an_intact_floor_mixes_its_plates() -> void:
	var counts: Dictionary[String, int] = {"floor": 0, "crack": 0, "rune": 0}
	arena_floor = ArenaFloor.create(Vector2.ZERO, Vector2i(38, 21), 48.0)
	for y in 21:
		for x in 38:
			var tile := _choose(x, y)
			assert_eq(tile.y, 0)
			counts["floor" if tile.x < 4 else "crack" if tile.x < 6 else "rune"] += 1

	assert_between(counts["crack"] / 798.0, 0.06, 0.14)
	assert_between(counts["rune"] / 798.0, 0.01, 0.05)
	assert_eq(_choose(3, 3), _choose(3, 3), "immer dieselbe Variante")


func test_plates_break_at_the_void_by_mask() -> void:
	arena_floor.set_cell(Vector2i(4, 4), ArenaFloor.CellKind.VOID)

	assert_eq(_choose(4, 5), Vector2i(1, 1), "oben Abgrund")
	assert_eq(_choose(3, 4), Vector2i(2, 1), "rechts Abgrund")
	assert_eq(_choose(4, 3), Vector2i(4, 1), "unten Abgrund")
	assert_eq(_choose(5, 4), Vector2i(8, 1), "links Abgrund")
	arena_floor.set_cell(Vector2i(6, 4), ArenaFloor.CellKind.VOID)
	assert_eq(_choose(5, 4), Vector2i(10, 1), "links und rechts")


func test_the_void_shows_an_edge_only_below_a_plate() -> void:
	arena_floor.set_cell(Vector2i(4, 4), ArenaFloor.CellKind.VOID)
	arena_floor.set_cell(Vector2i(4, 5), ArenaFloor.CellKind.VOID)
	arena_floor.set_cell(Vector2i(7, 0), ArenaFloor.CellKind.VOID)

	assert_between(_choose(4, 4).x, 12, 15)
	assert_between(_choose(4, 5).x, 8, 11)
	assert_between(_choose(7, 0).x, 8, 11, "am Rand des Rasters ist keine Platte darüber")
