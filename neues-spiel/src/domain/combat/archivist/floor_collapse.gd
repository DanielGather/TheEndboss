class_name FloorCollapse
extends RefCounted
## Die zerbrechende Arena (PRD Boss4_Archivar, Abschnitt 5.5): Ein Schlag lässt Platten reißen, nach
## der Warnzeit sind sie Abgrund. Später setzt er auch welche wieder zusammen. Die heile Fläche
## bleibt zusammenhängend. Platten zählen zeilenweise ab links oben. Reine Entscheidung mit Zeit und
## Zufall als Parametern.

enum PlateState { WHOLE, CRACKING, GONE, REBUILDING }

var _config: ArchivistFloorCollapseConfig
var _floor: ArenaFloor
var _states: Array[PlateState] = []
## Restzeit reißender und entstehender Platten in Millisekunden.
var _remaining_ms: Dictionary[int, float] = {}
var _did_hit_player_plate: bool = false
## Platten, die seit dem letzten Abholen gefallen sind.
var _new_fallen: Array[int] = []
var _has_floor_changed: bool = false


## Alles heil; `arena_floor` wird mit verändert.
static func create(config: ArchivistFloorCollapseConfig, arena_floor: ArenaFloor) -> FloorCollapse:
	var collapse := FloorCollapse.new()
	collapse._config = config
	collapse._floor = arena_floor
	collapse._states.resize(config.plate_grid.x * config.plate_grid.y)
	collapse._states.fill(PlateState.WHOLE)
	return collapse


## Lässt Zeit vergehen: Gerissene Platten fallen, entstandene sind wieder Boden.
func advance(delta_ms: float) -> void:
	for plate: int in _remaining_ms.keys():
		_remaining_ms[plate] -= delta_ms
		if _remaining_ms[plate] > 0.0:
			continue
		_remaining_ms.erase(plate)
		if _states[plate] == PlateState.CRACKING:
			_set_plate(plate, PlateState.GONE, ArenaFloor.CellKind.VOID)
			_new_fallen.append(plate)
		else:
			_set_plate(plate, PlateState.WHOLE, ArenaFloor.CellKind.FLOOR)


## Ein Schlag. Platten, auf denen einer der Punkte `kept` liegt, reißen nicht; die der Figur
## höchstens bei jedem zweiten Schlag.
func strike(
	player_center: Vector2, kept: Array[Vector2], can_rebuild: bool, rng: RandomNumberGenerator
) -> void:
	var blocked: Array[int] = []
	for point in kept:
		blocked.append(get_plate_at(point))
	var player_plate := get_plate_at(player_center)
	if _did_hit_player_plate:
		blocked.append(player_plate)
	# Erst die Auswahl zum Zusammensetzen: Was jetzt reißt, entsteht nicht gleich neu.
	if can_rebuild:
		_rebuild(rng)
	_did_hit_player_plate = false
	var cracked := 0
	for plate in _shuffled(rng):
		if cracked >= _config.plates_per_strike:
			break
		if plate in blocked or not _can_crack(plate):
			continue
		_states[plate] = PlateState.CRACKING
		_remaining_ms[plate] = _config.warning_s * 1000.0
		cracked += 1
		if plate == player_plate:
			_did_hit_player_plate = true


## Alle heilen Platten reißen auf einmal (Ende von Phase 2).
func crack_all(fall_ms: float) -> void:
	for plate in _states.size():
		if _states[plate] != PlateState.WHOLE:
			continue
		_states[plate] = PlateState.CRACKING
		_remaining_ms[plate] = fall_ms


func is_cracking() -> bool:
	return PlateState.CRACKING in _states


func get_state(plate: int) -> PlateState:
	return _states[plate]


func get_plate_count() -> int:
	return _states.size()


## Wie weit eine Platte gerissen oder entstanden ist (0 bis 1).
func get_progress(plate: int) -> float:
	var duration_s := _config.warning_s
	if _states[plate] == PlateState.REBUILDING:
		duration_s = _config.rebuild_s
	return 1.0 - clampf(_remaining_ms.get(plate, 0.0) / (duration_s * 1000.0), 0.0, 1.0)


## Die Platten, die seit dem letzten Aufruf gefallen sind.
func consume_fallen() -> Array[int]:
	var fallen := _new_fallen
	_new_fallen = []
	return fallen


## Hat sich der Boden seit dem letzten Aufruf geändert?
func consume_floor_change() -> bool:
	var has_changed := _has_floor_changed
	_has_floor_changed = false
	return has_changed


## Die Kacheln einer Platte. Die Platten am linken und rechten Rand sind breiter.
func get_tiles(plate: int) -> Rect2i:
	var column := plate % _config.plate_grid.x
	var row := floori(float(plate) / _config.plate_grid.x)
	var tiles := Rect2i(0, row * _config.plate_tiles, _config.edge_plate_tiles, _config.plate_tiles)
	if column == 0:
		return tiles
	tiles.position.x = _config.edge_plate_tiles + (column - 1) * _config.plate_tiles
	if column < _config.plate_grid.x - 1:
		tiles.size.x = _config.plate_tiles
	return tiles


## Das Rechteck einer Platte in Arena-Einheiten.
func get_rect(plate: int) -> Rect2:
	var tiles := get_tiles(plate)
	return Rect2(
		_floor.origin + Vector2(tiles.position) * _floor.cell_size,
		Vector2(tiles.size) * _floor.cell_size
	)


## Die Platte unter einem Punkt; -1 außerhalb.
func get_plate_at(point: Vector2) -> int:
	for plate in _states.size():
		if get_rect(plate).has_point(point):
			return plate
	return -1


## Die Mitten aller heilen Platten.
func get_whole_centers() -> Array[Vector2]:
	var centers: Array[Vector2] = []
	for plate in _states.size():
		if _states[plate] == PlateState.WHOLE:
			centers.append(get_rect(plate).get_center())
	return centers


## Wohin eine gestürzte Figur kommt: die Mitte der nächsten heilen Platte.
func get_rescue_point(point: Vector2) -> Vector2:
	var nearest := point
	var nearest_distance := INF
	for center in get_whole_centers():
		if center.distance_squared_to(point) < nearest_distance:
			nearest = center
			nearest_distance = center.distance_squared_to(point)
	return nearest


## Setzt eingestürzte Platten neben heilen wieder zusammen.
func _rebuild(rng: RandomNumberGenerator) -> void:
	var rebuilt := 0
	for plate in _shuffled(rng):
		if rebuilt >= _config.rebuild_plates:
			return
		if _states[plate] != PlateState.GONE:
			continue
		if not _get_neighbours(plate).any(_is_whole):
			continue
		_states[plate] = PlateState.REBUILDING
		_remaining_ms[plate] = _config.rebuild_s * 1000.0
		rebuilt += 1


func _is_whole(plate: int) -> bool:
	return _states[plate] == PlateState.WHOLE


## Darf diese heile Platte reißen? Der Abgrund bleibt klein genug, der Rest zusammenhängend (auch
## mit den Platten, die gerade entstehen).
func _can_crack(plate: int) -> bool:
	if _states[plate] != PlateState.WHOLE:
		return false
	var remaining: Array[int] = []
	var with_rebuilding: Array[int] = []
	for other in _states.size():
		if other == plate:
			continue
		if _states[other] == PlateState.WHOLE:
			remaining.append(other)
		if _states[other] == PlateState.WHOLE or _states[other] == PlateState.REBUILDING:
			with_rebuilding.append(other)
	var missing := _states.size() - remaining.size()
	if missing > floori(_states.size() * _config.max_void_share):
		return false
	return _is_connected(remaining) and _is_connected(with_rebuilding)


func _is_connected(plates: Array[int]) -> bool:
	if plates.is_empty():
		return false
	var open: Array[int] = [plates[0]]
	var seen: Dictionary[int, bool] = {plates[0]: true}
	var members: Dictionary[int, bool] = {}
	for plate in plates:
		members[plate] = true
	while not open.is_empty():
		for neighbour in _get_neighbours(open.pop_back()):
			if members.has(neighbour) and not seen.has(neighbour):
				seen[neighbour] = true
				open.append(neighbour)
	return seen.size() == plates.size()


func _get_neighbours(plate: int) -> Array[int]:
	var width := _config.plate_grid.x
	var column := plate % width
	var neighbours: Array[int] = []
	if column > 0:
		neighbours.append(plate - 1)
	if column < width - 1:
		neighbours.append(plate + 1)
	if plate >= width:
		neighbours.append(plate - width)
	if plate + width < _states.size():
		neighbours.append(plate + width)
	return neighbours


func _shuffled(rng: RandomNumberGenerator) -> Array[int]:
	var plates: Array[int] = []
	for plate in _states.size():
		plates.insert(rng.randi_range(0, plate), plate)
	return plates


func _set_plate(plate: int, plate_state: PlateState, kind: ArenaFloor.CellKind) -> void:
	_states[plate] = plate_state
	_has_floor_changed = true
	var tiles := get_tiles(plate)
	for y in range(tiles.position.y, tiles.end.y):
		for x in range(tiles.position.x, tiles.end.x):
			_floor.set_cell(Vector2i(x, y), kind)
