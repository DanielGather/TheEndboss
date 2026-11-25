class_name FloorCollapseView
extends Node2D
## Zeigt die reißenden, fallenden und entstehenden Platten (PRD Boss4_Archivar, Abschnitt 5.5) und
## den Staub eines Schlags. Was wann geschieht, entscheidet die `FloorCollapse`.

var _config: ArchivistCollapseVisualConfig = null
var _collapse: FloorCollapse = null
var _tile_size: float = 1.0
## Restzeit des Falls je Platte in Millisekunden.
var _falling_ms: Dictionary[int, float] = {}
var _dust_remaining_ms: float = 0.0
var _dust_center: Vector2 = Vector2.ZERO


func setup(config: ArchivistCollapseVisualConfig, tile_size: float) -> void:
	_config = config
	_tile_size = tile_size


## Ein Frame: der Stand der Platten.
func show_collapse(collapse: FloorCollapse, delta_ms: float) -> void:
	if collapse != _collapse:
		clear()
		_collapse = collapse
	for plate: int in _falling_ms.keys():
		_falling_ms[plate] -= delta_ms
		if _falling_ms[plate] <= 0.0:
			_falling_ms.erase(plate)
	for plate in collapse.consume_fallen():
		_falling_ms[plate] = _config.fall_ms
	_dust_remaining_ms = maxf(0.0, _dust_remaining_ms - delta_ms)
	queue_redraw()


## Ein Schlag wirbelt um den Boss Staub auf.
func play_strike(boss_position: Vector2) -> void:
	_dust_center = boss_position + _config.dust_offset
	_dust_remaining_ms = _config.dust_ms


## Alles verschwindet sofort.
func clear() -> void:
	_collapse = null
	_falling_ms.clear()
	_dust_remaining_ms = 0.0
	queue_redraw()


func is_falling(plate: int) -> bool:
	return _falling_ms.has(plate)


func is_dust_shown() -> bool:
	return _dust_remaining_ms > 0.0


func _draw() -> void:
	if _collapse == null:
		return
	var frame_count := floori(float(_config.sheet.get_width()) / _config.frame_size)
	for plate in _collapse.get_plate_count():
		var progress := _collapse.get_progress(plate)
		match _collapse.get_state(plate):
			FloorCollapse.PlateState.CRACKING:
				_draw_plate(plate, _pick(progress, _config.crack_frames))
				var edge := _collapse.get_rect(plate).grow(-_config.warning_width / 2.0)
				draw_rect(edge, _config.warning_color, false, _config.warning_width)
			FloorCollapse.PlateState.REBUILDING:
				# Der Bruch rückwärts.
				_draw_plate(plate, frame_count - 1 - _pick(progress, frame_count))
			FloorCollapse.PlateState.GONE:
				if _falling_ms.has(plate):
					var fallen := 1.0 - _falling_ms[plate] / _config.fall_ms
					var frames := frame_count - _config.crack_frames
					_draw_plate(plate, _config.crack_frames + _pick(fallen, frames))
	_draw_dust()


func _pick(progress: float, frame_count: int) -> int:
	return clampi(floori(progress * frame_count), 0, frame_count - 1)


func _draw_plate(plate: int, frame: int) -> void:
	var source := Rect2(frame * _config.frame_size, 0.0, _config.frame_size, _config.frame_size)
	var tiles := _collapse.get_tiles(plate)
	var corner := _collapse.get_rect(plate).position
	for y in tiles.size.y:
		for x in tiles.size.x:
			var target := Rect2(corner + Vector2(x, y) * _tile_size, Vector2.ONE * _tile_size)
			draw_texture_rect_region(_config.sheet, target, source)


func _draw_dust() -> void:
	if _dust_remaining_ms <= 0.0:
		return
	var share := 1.0 - _dust_remaining_ms / _config.dust_ms
	var color := _config.dust_color
	color.a *= 1.0 - share
	for index in _config.dust_count:
		var angle := TAU * index / _config.dust_count
		# Jedes zweite Teilchen fliegt nur halb so weit; der Boden liegt schräg.
		var distance := _config.dust_distance * share * (1.0 if index % 2 == 0 else 0.5)
		var offset := Vector2(cos(angle), sin(angle) * 0.5) * distance
		var size := Vector2.ONE * _config.dust_size
		draw_rect(Rect2(_dust_center + offset - size / 2.0, size), color)
