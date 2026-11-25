class_name CorridorView
extends Node2D
## Zeigt den Flucht-Korridor (PRD Boss4_Archivar, Abschnitt 5.8): Boden und Regale, Geschosse,
## fallende Bücher und die Leere. Was geschieht, entscheidet der `EscapeCorridor`.

## Höhe eines Regals in Kacheln.
const SHELF_ROWS: int = 2

var _config: ArchivistEscapeVisualConfig = null
var _tiles: ArenaFloorTilesConfig = null
var _tile_size: float = 1.0
var _corridor: EscapeCorridor = null
var _elapsed_ms: float = 0.0

@onready var _floor_layer: TileMapLayer = %CorridorFloor
@onready var _shots: Node2D = %CorridorShots


func setup(
	config: ArchivistEscapeVisualConfig, tiles: ArenaFloorTilesConfig, tile_size: float
) -> void:
	_config = config
	_tiles = tiles
	_tile_size = tile_size
	_shots.draw.connect(_draw_moving)


## Ein Frame: der Stand des Korridors (`null` = keiner).
func show_corridor(corridor: EscapeCorridor, delta_ms: float) -> void:
	visible = corridor != null
	if corridor != null and _corridor == null:
		_build_floor(corridor.get_area())
	_corridor = corridor
	_elapsed_ms += delta_ms
	_shots.queue_redraw()


func get_floor_layer() -> TileMapLayer:
	return _floor_layer


func _build_floor(area: Rect2) -> void:
	if _floor_layer.get_used_cells().size() > 0:
		return
	_floor_layer.position = area.position
	_floor_layer.scale = Vector2.ONE * _tile_size / _floor_layer.tile_set.tile_size.x
	var size := Vector2i(area.size / _tile_size)
	var plain := ArenaFloor.create(area.position, size, _tile_size)
	for x in size.x:
		for y in size.y:
			var cell := Vector2i(x, y)
			_set_tile(cell, ArenaFloorTiles.choose(plain, cell, _tiles))
		for top: int in [-SHELF_ROWS, size.y]:
			var shelf := _tiles.shelf_tiles[posmod(x * 7 + top, _tiles.shelf_tiles.size())]
			_set_tile(Vector2i(x, top), shelf)
			_set_tile(Vector2i(x, top + 1), shelf + Vector2i.RIGHT)


func _set_tile(cell: Vector2i, atlas_cell: Vector2i) -> void:
	_floor_layer.set_cell(cell, ArenaFloorView.SOURCE_ID, atlas_cell)


func _draw_moving() -> void:
	if _corridor == null:
		return
	for book in _corridor.get_books():
		_draw_book(book)
	for shot in _corridor.get_shots():
		if shot.is_rune:
			_shots.draw_circle(shot.position, shot.radius, _config.rune_color)
			_shots.draw_circle(shot.position, shot.radius * 0.55, _config.rune_core_color)
		else:
			_draw_page(shot)
	_draw_void()


func _draw_page(shot: CorridorShot) -> void:
	var turn := _elapsed_ms / 1000.0 * _config.page_turns_per_s * TAU + shot.position.y
	_shots.draw_set_transform(shot.position, turn)
	var page := Rect2(-_config.page_size / 2.0, _config.page_size)
	_shots.draw_rect(page, _config.page_color)
	_shots.draw_rect(page, _config.page_line_color, false, 2.0)
	for line in 3:
		var y := page.position.y + page.size.y * (line + 1) / 4.0
		_shots.draw_line(
			Vector2(page.position.x + 6.0, y), Vector2(page.end.x - 6.0, y), _config.page_line_color
		)
	_shots.draw_set_transform(Vector2.ZERO)


func _draw_book(book: CorridorBook) -> void:
	var progress := book.get_progress()
	_shots.draw_circle(book.center, book.radius * progress, _config.shadow_color)
	_shots.draw_arc(book.center, book.radius, 0.0, TAU, 32, _config.landing_color, 3.0)
	var height := _config.book_drop_height * (1.0 - progress * progress)
	var corner := book.center - _config.book_size / 2.0 - Vector2(0.0, height)
	var cover := Rect2(corner, _config.book_size)
	_shots.draw_rect(cover, _config.book_color)
	_shots.draw_rect(cover, _config.page_line_color, false, 3.0)
	var pages := Rect2(
		corner + Vector2(6.0, _config.book_size.y - 9.0), Vector2(cover.size.x - 12.0, 6.0)
	)
	_shots.draw_rect(pages, _config.page_color)


## Dunkel am linken Bildrand, nach rechts auslaufend, über die ganze Höhe des Bilds.
func _draw_void() -> void:
	var view := _corridor.get_view()
	var width := _corridor.get_void_rect().size.x
	_shots.draw_rect(Rect2(view.position, Vector2(width, view.size.y)), _config.void_color)
	var clear := Color(_config.void_color, 0.0)
	var inner := view.position + Vector2(width, 0.0)
	var outer := inner + Vector2(_config.void_fade, 0.0)
	var down := Vector2(0.0, view.size.y)
	_shots.draw_polygon(
		PackedVector2Array([inner, outer, outer + down, inner + down]),
		PackedColorArray([_config.void_color, clear, clear, _config.void_color])
	)
	var reach := width + _config.void_fade
	for index in _config.void_particles:
		# Feste, gut verteilte Startwerte je Teilchen.
		var offset := fposmod(
			index * 61.8 - _elapsed_ms / 1000.0 * _config.void_particle_speed, reach
		)
		var y := fposmod(index * 0.618, 1.0) * view.size.y
		_shots.draw_rect(
			Rect2(view.position + Vector2(offset, y), Vector2(10.0, 4.0)),
			_config.void_particle_color
		)
