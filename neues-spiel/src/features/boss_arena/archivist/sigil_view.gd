class_name SigilView
extends Node2D
## Zeigt das Zeichen über dem Archivar und die Kristalle (PRD Boss4_Archivar, Abschnitt 5.4):
## Wachsen, Restzeit, Bruch und Einsturz. Was geschieht, entscheidet die `SigilMemory`.

var _config: ArchivistSigilVisualConfig = null
var _sigil: SigilMemory = null
## Das Zeichen, dessen Kristalle gerade zerbrechen.
var _broken: SigilMemory = null
var _break_elapsed_ms: float = 0.0
var _blackout_remaining_ms: float = 0.0
var _sign_position: Vector2 = Vector2.ZERO
var _arena_size: Vector2 = Vector2.ZERO
var _shows_solution: bool = false
## Restzeit des Aufleuchtens je Kristall in Millisekunden.
var _hit_ms: Dictionary[int, float] = {}


func setup(config: ArchivistSigilVisualConfig) -> void:
	_config = config


## Ein Frame: der Stand des Zeichens (`null` = keines). Gibt zurück, ob gerade alles einstürzt.
func show_sigil(
	sigil: SigilMemory,
	sign_position: Vector2,
	arena_size: Vector2,
	delta_ms: float,
	shows_solution: bool
) -> bool:
	_sign_position = sign_position
	_arena_size = arena_size
	_shows_solution = shows_solution
	_break_elapsed_ms += delta_ms
	_blackout_remaining_ms = maxf(0.0, _blackout_remaining_ms - delta_ms)
	for crystal: int in _hit_ms.keys():
		_hit_ms[crystal] -= delta_ms
		if _hit_ms[crystal] <= 0.0:
			_hit_ms.erase(crystal)
	var has_collapsed := false
	if sigil != _sigil:
		has_collapsed = _end_old()
		_sigil = sigil
		_hit_ms.clear()
	queue_redraw()
	return has_collapsed


func play_hit(crystal: int) -> void:
	_hit_ms[crystal] = _config.hit_ms


## Alles verschwindet sofort.
func clear() -> void:
	_sigil = null
	_broken = null
	_blackout_remaining_ms = 0.0
	_hit_ms.clear()
	queue_redraw()


## Ist das Zeichen über dem Archivar zu sehen?
func is_sign_shown() -> bool:
	if _sigil == null:
		return false
	return _sigil.get_step() == SigilMemory.Step.SHOW or _shows_solution


func is_blackout_shown() -> bool:
	return _blackout_remaining_ms > 0.0


## Zerbrechen gerade Kristalle?
func is_breaking() -> bool:
	var frame_count := floori(float(_config.break_sheet.get_width()) / _config.crystal_size.x)
	return _broken != null and _break_elapsed_ms < frame_count / _config.fps * 1000.0


## Das alte Zeichen ist vorbei: gelöst, gescheitert oder (Sprung, Phasenwechsel) abgebrochen.
func _end_old() -> bool:
	if _sigil == null or _sigil.get_step() != SigilMemory.Step.DONE:
		_broken = null
		return false
	_broken = _sigil
	_break_elapsed_ms = 0.0
	if _sigil.is_solved():
		return false
	_blackout_remaining_ms = _config.blackout_ms
	return true


func _draw() -> void:
	if is_breaking():
		for crystal in _broken.get_crystal_count():
			var frame := floori(_break_elapsed_ms / 1000.0 * _config.fps)
			_draw_crystal(_config.break_sheet, frame, _broken.get_crystal_center(crystal), 1.0)
	if _sigil != null and _sigil.get_step() == SigilMemory.Step.CRYSTALS:
		for crystal in _sigil.get_crystal_count():
			_draw_standing(crystal)
	if is_sign_shown():
		_draw_glow()
		_draw_sign(_sigil.get_sign(), _sign_position, 1.0)
	if _blackout_remaining_ms > 0.0:
		var color := _config.blackout_color
		color.a *= _blackout_remaining_ms / _config.blackout_ms
		draw_rect(Rect2(Vector2.ZERO, _arena_size), color)


func _draw_standing(crystal: int) -> void:
	var age_ms := _sigil.get_crystal_age_ms()
	var growth := clampf(age_ms / _config.grow_ms, 0.0, 1.0)
	var center := _sigil.get_crystal_center(crystal)
	var is_marked := _shows_solution and crystal == _sigil.get_right_crystal()
	draw_arc(
		center,
		_config.ring_radius,
		-PI / 2.0,
		-PI / 2.0 + TAU * _sigil.get_window_share(),
		48,
		_config.solution_color if is_marked else _config.ring_color,
		_config.ring_width
	)
	var frame_count := floori(float(_config.idle_sheet.get_width()) / _config.crystal_size.x)
	var frame := floori(age_ms / 1000.0 * _config.fps) % frame_count
	var tint := _config.hit_color if _hit_ms.has(crystal) else Color.WHITE
	_draw_crystal(_config.idle_sheet, frame, center, growth, tint)
	_draw_sign(_sigil.get_crystal_sign(crystal), center + _config.sign_offset * growth, growth)


## Ein Kristall wächst von seinem Fuß aus.
func _draw_crystal(
	sheet: Texture2D, frame: int, center: Vector2, growth: float, tint: Color = Color.WHITE
) -> void:
	var full := Vector2(_config.crystal_size) * _config.crystal_scale
	var size := full * growth
	var foot := center + Vector2(0.0, full.y / 2.0)
	var source := Rect2(Vector2(frame * _config.crystal_size.x, 0), _config.crystal_size)
	draw_texture_rect_region(sheet, Rect2(foot - Vector2(size.x / 2.0, size.y), size), source, tint)


func _draw_sign(sign_index: int, center: Vector2, growth: float) -> void:
	var size := Vector2(_config.sign_size) * _config.sign_scale * growth
	var source := Rect2(Vector2(sign_index * _config.sign_size.x, 0), _config.sign_size)
	draw_texture_rect_region(_config.sign_sheet, Rect2(center - size / 2.0, size), source)


func _draw_glow() -> void:
	draw_circle(_sign_position, _config.glow_radius * 0.6, _config.glow_color)
	for ray in _config.ray_count:
		var direction := Vector2.RIGHT.rotated(TAU * ray / _config.ray_count)
		draw_line(
			_sign_position + direction * _config.glow_radius * 0.7,
			_sign_position + direction * _config.glow_radius,
			_config.glow_color,
			_config.sign_scale
		)
