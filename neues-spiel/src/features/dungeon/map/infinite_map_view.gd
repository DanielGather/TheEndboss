class_name InfiniteMapView
extends Node2D
## Zeigt die unendliche Karte (PRD_Dungeon2_Friedhof 3.3): den Boden als Kachelraster
## (`TileMapLayer`) und die Deko als Bilder, je Chunk geladen, solange er in der Nähe des sichtbaren
## Bereichs liegt, und wieder entfernt, wenn nicht. Was wo liegt, entscheidet `MapChunkPlanner`; die
## Ansicht zeichnet nur. Aufrechte Deko bekommt jedes Bild die Tiefe ihres Fußpunkts (dieselbe Skala
## wie Figur und Gegner), flache liegt in `flat_z_index`.

var _map: InfiniteMapDef = null
var _run_seed: int = 0
var _ground: TileMapLayer = null
## Je geladenem Chunk der Knoten mit seiner Deko.
var _chunks: Dictionary[Vector2i, Node2D] = {}
## Die aufrechten Bilder aller geladenen Chunks (für die Tiefe).
var _upright: Array[Sprite2D] = []


## Karte und Seed des Laufs; vor dem ersten `show_area`.
func setup(map: InfiniteMapDef, run_seed: int) -> void:
	_map = map
	_run_seed = run_seed
	_ground = TileMapLayer.new()
	_ground.tile_set = map.tile_set
	_ground.z_as_relative = false
	_ground.z_index = map.ground_z_index
	if map.smooth_filter:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_ground)


## Lädt die Chunks um `visible_rect` (plus `load_margin_px`), entfernt die übrigen und setzt die
## Tiefe der aufrechten Deko relativ zu `depth_origin_y`.
func show_area(visible_rect: Rect2, depth_origin_y: float) -> void:
	var wanted := MapChunkPlanner.chunks_covering(
		visible_rect.grow(_map.load_margin_px), _map.chunk_size_px
	)
	var keep: Dictionary[Vector2i, bool] = {}
	for chunk in wanted:
		keep[chunk] = true
		if not _chunks.has(chunk):
			_load_chunk(chunk)
	for chunk: Vector2i in _chunks.keys():
		if not keep.has(chunk):
			_unload_chunk(chunk)
	for sprite in _upright:
		sprite.z_index = clampi(
			roundi(sprite.position.y - depth_origin_y),
			-EnemyView.MAX_Z_INDEX,
			EnemyView.MAX_Z_INDEX
		)


## Wie viele Chunks gerade geladen sind (für Tests).
func get_loaded_chunk_count() -> int:
	return _chunks.size()


## Die Kachel-Ebene des Bodens (für Tests).
func get_ground() -> TileMapLayer:
	return _ground


func _load_chunk(chunk: Vector2i) -> void:
	var cells_per_chunk := _map.chunk_size_px / _map.tile_size_px
	var first_cell := chunk * cells_per_chunk
	for cell_y in cells_per_chunk:
		for cell_x in cells_per_chunk:
			var cell := first_cell + Vector2i(cell_x, cell_y)
			_ground.set_cell(cell, 0, MapChunkPlanner.ground_atlas_coords(cell, _map, _run_seed))
	var holder := Node2D.new()
	for placed in MapChunkPlanner.plan_decorations(chunk, _map, _run_seed):
		holder.add_child(_build_sprite(placed))
	add_child(holder)
	_chunks[chunk] = holder


func _unload_chunk(chunk: Vector2i) -> void:
	var cells_per_chunk := _map.chunk_size_px / _map.tile_size_px
	var first_cell := chunk * cells_per_chunk
	for cell_y in cells_per_chunk:
		for cell_x in cells_per_chunk:
			_ground.erase_cell(first_cell + Vector2i(cell_x, cell_y))
	var holder := _chunks[chunk]
	for sprite: Node in holder.get_children():
		_upright.erase(sprite)
	holder.queue_free()
	_chunks.erase(chunk)


func _build_sprite(placed: PlacedDecoration) -> Sprite2D:
	var decoration := _map.decorations[placed.def_index]
	var sprite := Sprite2D.new()
	sprite.texture = decoration.texture
	sprite.centered = false
	sprite.offset = -decoration.anchor_px
	sprite.position = placed.position
	sprite.scale = Vector2(
		-decoration.scale if placed.flipped else decoration.scale, decoration.scale
	)
	sprite.z_as_relative = false
	if decoration.upright:
		_upright.append(sprite)
	else:
		sprite.z_index = _map.flat_z_index
	return sprite
