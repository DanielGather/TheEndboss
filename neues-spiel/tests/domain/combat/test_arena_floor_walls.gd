extends GutTest

# Neu (PRD Boss4_Archivar, Abschnitt 5.9): Wandkacheln verbinden sich mit ihren Nachbarn.


func test_walls_join_their_neighbours() -> void:
	var tiles := (
		load("res://src/config/archivist/archivist_floor_tiles.tres") as ArenaFloorTilesConfig
	)
	var walls := ArenaFloor.create(Vector2.ZERO, Vector2i(3, 3), 48.0)
	for x in 3:
		walls.set_cell(Vector2i(x, 1), ArenaFloor.CellKind.WALL)
	walls.set_cell(Vector2i(1, 1), ArenaFloor.CellKind.BLINK_WALL)

	assert_true(ArenaFloorTiles.is_wall(walls, Vector2i(1, 1)))
	assert_false(ArenaFloorTiles.is_wall(walls, Vector2i(1, 0)))
	# Maske 2 (rechts geht es weiter): (8, 3); Maske 10 (links und rechts) blau-weiß: (8, 9).
	assert_eq(ArenaFloorTiles.choose_wall(walls, Vector2i(0, 1), tiles), Vector2i(8, 3))
	assert_eq(ArenaFloorTiles.choose_wall(walls, Vector2i(1, 1), tiles), Vector2i(8, 9))
