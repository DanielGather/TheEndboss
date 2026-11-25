class_name ArenaFloorTiles
extends RefCounted
## Die Kachel zu einer Zelle (PRD Boss4_Archivar, Abschnitt 8.2 und LIESMICH_Arena_Tileset): heile
## Platten mischen ihre Varianten, am Abgrund brechen sie aus, unter einer Platte zeigt der Abgrund
## ihre Kante. Reine Funktionen; dieselbe Zelle bekommt immer dieselbe Variante.

## Die Nachbarn und ihr Wert in der Maske des Rands.
const NEIGHBOUR_BITS: Dictionary[Vector2i, int] = {
	Vector2i.UP: 1, Vector2i.RIGHT: 2, Vector2i.DOWN: 4, Vector2i.LEFT: 8
}


static func choose(
	arena_floor: ArenaFloor, cell: Vector2i, config: ArenaFloorTilesConfig
) -> Vector2i:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(cell.x, cell.y, config.variant_seed))
	if _is_void(arena_floor, cell):
		var has_edge := (
			arena_floor.is_inside(cell + Vector2i.UP)
			and not _is_void(arena_floor, cell + Vector2i.UP)
		)
		return _pick(config.void_edge_tiles if has_edge else config.void_tiles, rng)
	var mask := 0
	for offset in NEIGHBOUR_BITS:
		if _is_void(arena_floor, cell + offset):
			mask += NEIGHBOUR_BITS[offset]
	if mask > 0:
		return Vector2i(mask, config.rim_row)
	var roll := rng.randf()
	if roll < config.rune_share:
		return _pick(config.rune_tiles, rng)
	if roll < config.rune_share + config.crack_share:
		return _pick(config.crack_tiles, rng)
	return _pick(config.floor_tiles, rng)


## Die Kachel einer Wand; sie verbindet sich mit den Wänden daneben.
static func choose_wall(
	arena_floor: ArenaFloor, cell: Vector2i, config: ArenaFloorTilesConfig
) -> Vector2i:
	var mask := 0
	for offset in NEIGHBOUR_BITS:
		if is_wall(arena_floor, cell + offset):
			mask += NEIGHBOUR_BITS[offset]
	var is_blink := arena_floor.get_cell(cell) == ArenaFloor.CellKind.BLINK_WALL
	var row := config.blink_wall_row if is_blink else config.wall_row
	return Vector2i(mask % 4 * 4, row + floori(mask / 4.0))


## Steht hier eine goldene oder blau-weiße Wand?
static func is_wall(arena_floor: ArenaFloor, cell: Vector2i) -> bool:
	var kind := arena_floor.get_cell(cell)
	return kind == ArenaFloor.CellKind.WALL or kind == ArenaFloor.CellKind.BLINK_WALL


static func _is_void(arena_floor: ArenaFloor, cell: Vector2i) -> bool:
	return arena_floor.get_cell(cell) == ArenaFloor.CellKind.VOID


static func _pick(tiles: Array[Vector2i], rng: RandomNumberGenerator) -> Vector2i:
	return tiles[rng.randi_range(0, tiles.size() - 1)]
