class_name MazeView
extends Node2D
## Zeigt das Labyrinth (PRD Boss4_Archivar, Abschnitt 5.9): Boden, Wände, Ausgang, Suchstrahl, die
## Restzeit und im Debug-Build den Weg. Was geschieht, entscheidet der `MazeRun`.

var _config: ArchivistEscapeVisualConfig = null
var _beam_radius: float = 0.0
var _tiles: ArenaFloorTilesConfig = null
var _maze: MazeRun = null
var _elapsed_ms: float = 0.0
var _shows_solution: bool = false

@onready var _floor_layer: ArenaFloorView = %MazeFloor
@onready var _wall_layer: TileMapLayer = %MazeWalls
@onready var _lights: Node2D = %MazeLights
@onready var _time_label: Label = %MazeTime


func setup(
	config: ArchivistEscapeVisualConfig, tiles: ArenaFloorTilesConfig, beam_radius: float
) -> void:
	_config = config
	_tiles = tiles
	_beam_radius = beam_radius
	_lights.draw.connect(_draw_lights)
	_time_label.add_theme_font_size_override(&"font_size", config.time_font_size)


## Ein Frame: der Stand des Labyrinths (`null` = keines).
func show_maze(maze: MazeRun, remaining_ms: float, delta_ms: float, shows_solution: bool) -> void:
	visible = maze != null
	if maze != null and maze != _maze:
		_build(maze)
	_maze = maze
	_elapsed_ms += delta_ms
	_shows_solution = shows_solution
	_time_label.text = str(ceili(remaining_ms / 1000.0))
	_lights.queue_redraw()


func get_wall_layer() -> TileMapLayer:
	return _wall_layer


func get_time_label() -> Label:
	return _time_label


func _build(maze: MazeRun) -> void:
	var arena_floor := maze.get_floor()
	var plain := ArenaFloor.create(arena_floor.origin, arena_floor.size, arena_floor.cell_size)
	_floor_layer.show_floor(plain, _tiles)
	_wall_layer.position = _floor_layer.position
	_wall_layer.scale = _floor_layer.scale
	_wall_layer.clear()
	for y in arena_floor.size.y:
		for x in arena_floor.size.x:
			var cell := Vector2i(x, y)
			if ArenaFloorTiles.is_wall(arena_floor, cell):
				_wall_layer.set_cell(
					cell,
					ArenaFloorView.SOURCE_ID,
					ArenaFloorTiles.choose_wall(arena_floor, cell, _tiles)
				)
	var view := maze.get_view()
	_time_label.size.x = view.size.x
	_time_label.position = view.position


func _draw_lights() -> void:
	if _maze == null:
		return
	var pulse := 0.6 + 0.4 * sin(_elapsed_ms / 1000.0 * TAU * _config.exit_pulses_per_s)
	var exit_color := _config.exit_color
	exit_color.a *= pulse
	_lights.draw_rect(_maze.get_cell_rect(_maze.get_layout().exit), exit_color)
	if _shows_solution:
		_lights.draw_polyline(
			_maze.get_path_points(), _config.solution_color, _config.solution_width
		)
	if not _maze.is_beam_active():
		return
	var center := _maze.get_beam_center()
	# Drei Kreise ergeben einen weichen Rand.
	for share: float in [1.0, 0.85, 0.7]:
		var color := _config.beam_color
		color.a /= 2.0
		_lights.draw_circle(center, _beam_radius * share, color)
	_lights.draw_arc(center, _beam_radius, 0.0, TAU, 48, _config.beam_edge_color, 3.0)
