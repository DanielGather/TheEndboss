class_name MazeRun
extends RefCounted
## Ein Lauf durch das Labyrinth (PRD Boss4_Archivar, Abschnitt 5.9): sein Boden mit Wänden, der
## Suchstrahl und der Ausgang. Das Zeitlimit führt die Phase. Zustand eines Echtzeit-Laufs.

var _config: ArchivistMazeConfig
var _layout: MazeLayout
var _floor: ArenaFloor
var _view: Rect2
var _elapsed_ms: float = 0.0
var _beam_center: Vector2
var _is_beam_touching: bool = false
var _has_escaped: bool = false


## `view` ist der Bereich, in dessen Mitte es liegt.
static func create(
	config: ArchivistMazeConfig, view: Rect2, tile_size: float, rng: RandomNumberGenerator
) -> MazeRun:
	var run := MazeRun.new()
	run._config = config
	run._view = view
	var pitch := config.cell_tiles + config.wall_tiles
	var tiles := Vector2i((view.size / tile_size).round())
	var cells := (tiles - Vector2i.ONE * config.wall_tiles) / pitch
	run._layout = MazeGenerator.generate(cells, pitch * tile_size, config, rng)
	var floor_tiles := cells * pitch + Vector2i.ONE * config.wall_tiles
	var origin := view.get_center() - Vector2(floor_tiles) * tile_size / 2.0
	run._floor = ArenaFloor.create(origin, floor_tiles, tile_size)
	run._build_walls()
	run._beam_center = Vector2(view.get_center().x, view.position.y)
	return run


func advance(delta_ms: float, player: CircleHitbox) -> void:
	_elapsed_ms += delta_ms
	if get_cell_rect(_layout.exit).has_point(player.center):
		_has_escaped = true
	_is_beam_touching = false
	if not is_beam_active():
		return
	_beam_center = _beam_center.move_toward(player.center, _config.beam_speed * delta_ms / 1000.0)
	var reach := _config.beam_radius + player.radius
	_is_beam_touching = _beam_center.distance_to(player.center) <= reach


func has_escaped() -> bool:
	return _has_escaped


func is_beam_active() -> bool:
	return _elapsed_ms >= _config.beam_delay_s * 1000.0


## Berührt der Strahl gerade die Figur?
func is_beam_touching() -> bool:
	return _is_beam_touching


func get_beam_center() -> Vector2:
	return _beam_center


func get_floor() -> ArenaFloor:
	return _floor


func get_layout() -> MazeLayout:
	return _layout


## Was die Kamera zeigt.
func get_view() -> Rect2:
	return _view


## Wo sich die Figur bewegen darf.
func get_play_rect() -> Rect2:
	return Rect2(_floor.origin, Vector2(_floor.size) * _floor.cell_size)


func get_start_position() -> Vector2:
	return get_cell_rect(_layout.entrance).get_center()


## Der Gang einer Zelle in Arena-Einheiten.
func get_cell_rect(cell: Vector2i) -> Rect2:
	return Rect2(
		_floor.origin + Vector2(_get_first_tile(cell)) * _floor.cell_size,
		Vector2.ONE * _config.cell_tiles * _floor.cell_size
	)


## Der kürzeste Weg ohne Blink als Punkte (Debug).
func get_path_points() -> PackedVector2Array:
	var points := PackedVector2Array()
	for cell in _layout.find_path():
		points.append(get_cell_rect(cell).get_center())
	return points


func _get_first_tile(cell: Vector2i) -> Vector2i:
	return cell * (_config.cell_tiles + _config.wall_tiles) + Vector2i.ONE * _config.wall_tiles


func _build_walls() -> void:
	_floor.fill(ArenaFloor.CellKind.WALL)
	for y in _layout.size.y:
		for x in _layout.size.x:
			var cell := Vector2i(x, y)
			var corridor := Rect2i(_get_first_tile(cell), Vector2i.ONE * _config.cell_tiles)
			_fill(corridor, ArenaFloor.CellKind.FLOOR)
			var right := Rect2i(
				corridor.position + Vector2i(_config.cell_tiles, 0),
				Vector2i(_config.wall_tiles, _config.cell_tiles)
			)
			_fill(right, _get_kind(_layout.get_wall(cell, Vector2i.RIGHT)))
			var below := Rect2i(
				corridor.position + Vector2i(0, _config.cell_tiles),
				Vector2i(_config.cell_tiles, _config.wall_tiles)
			)
			_fill(below, _get_kind(_layout.get_wall(cell, Vector2i.DOWN)))


func _get_kind(wall: MazeLayout.Wall) -> ArenaFloor.CellKind:
	match wall:
		MazeLayout.Wall.OPEN:
			return ArenaFloor.CellKind.FLOOR
		MazeLayout.Wall.BLINK:
			return ArenaFloor.CellKind.BLINK_WALL
	return ArenaFloor.CellKind.WALL


func _fill(tiles: Rect2i, kind: ArenaFloor.CellKind) -> void:
	for y in range(tiles.position.y, tiles.end.y):
		for x in range(tiles.position.x, tiles.end.x):
			_floor.set_cell(Vector2i(x, y), kind)
