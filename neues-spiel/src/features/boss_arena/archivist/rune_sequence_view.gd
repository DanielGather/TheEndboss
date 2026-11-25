class_name RuneSequenceView
extends Node2D
## Zeigt eine Runenfolge (PRD Boss4_Archivar, Abschnitte 5.3 und 9): die Felder, den Takt-Ring,
## Explosion und Lichtblitz jeder Welle und „Rückwärts!“. Was wann geschieht, entscheidet die
## `RuneSequence`.

var _config: ArchivistRuneVisualConfig = null
var _frames: SpriteFrames = null
var _runes: RuneSequence = null
var _fields: Array[AnimatedSprite2D] = []
var _reverse_label: Label = null
var _solution_labels: Array[Label] = []
var _flash: Node2D = null
var _flash_remaining_ms: float = 0.0


func setup(config: ArchivistRuneVisualConfig) -> void:
	_config = config
	_frames = SpriteFramesBuilder.build(config.get_clips(), config.frame_size)


## Zeigt den Stand der Folge (`null` = keine). Gibt zurück, ob eine Welle kam.
func show_runes(
	runes: RuneSequence,
	arena_size: Vector2,
	delta_ms: float,
	reverse_text: String,
	shows_solution: bool
) -> bool:
	if runes != _runes:
		_rebuild(runes, arena_size, reverse_text)
	if runes == null:
		return false
	var waves := runes.consume_waves()
	for safe_field in waves:
		_explode_all_but(safe_field)
	_flash_remaining_ms = maxf(0.0, _flash_remaining_ms - delta_ms)
	if not waves.is_empty():
		_flash_remaining_ms = _config.flash_ms
	_flash.modulate.a = _flash_remaining_ms / _config.flash_ms
	_show_lit(runes)
	var step := runes.get_step()
	_reverse_label.visible = runes.is_reversed() and step <= RuneSequence.Step.SHOW
	for label in _solution_labels:
		label.visible = shows_solution
	queue_redraw()
	return not waves.is_empty()


## Die Felder in der Reihenfolge ihrer Nummern.
func get_fields() -> Array[AnimatedSprite2D]:
	return _fields


## Ist „Rückwärts!“ zu sehen?
func is_reverse_shown() -> bool:
	return _reverse_label != null and _reverse_label.visible


## Die Ziffern der Lösung (Debug), wie sie auf den Feldern stehen.
func get_solution_labels() -> Array[Label]:
	return _solution_labels


func _draw() -> void:
	if _runes == null or _runes.get_ring_field() < 0:
		return
	var rect := _runes.get_field_rect(_runes.get_ring_field())
	var share := lerpf(_config.ring_start_share, _config.ring_end_share, _runes.get_ring_progress())
	draw_arc(
		rect.get_center(), rect.size.x * share, 0.0, TAU, 48, _config.ring_color, _config.ring_width
	)


## Baut Felder, Blitz und Texte für diese Folge neu auf.
func _rebuild(runes: RuneSequence, arena_size: Vector2, reverse_text: String) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_fields.clear()
	_solution_labels.clear()
	_reverse_label = null
	_flash_remaining_ms = 0.0
	_runes = runes
	queue_redraw()
	if runes == null:
		return
	_build_flash(Rect2(Vector2.ZERO, arena_size), runes.get_grid())
	for field in runes.get_field_count():
		var rect := runes.get_field_rect(field)
		var sprite := AnimatedSprite2D.new()
		sprite.sprite_frames = _frames
		sprite.position = rect.get_center()
		# Der Takt-Ring wird im `_draw` darüber gezeichnet.
		sprite.show_behind_parent = true
		sprite.scale = rect.size / _config.frame_size
		sprite.play(ArchivistRuneVisualConfig.CLIP_REST)
		add_child(sprite)
		_fields.append(sprite)
	var grid := runes.get_grid()
	var font_height := _config.reverse_font_size * 2.0
	_reverse_label = _add_label(
		reverse_text,
		Rect2(grid.position - Vector2(0.0, font_height), Vector2(grid.size.x, font_height)),
		_config.reverse_font_size
	)
	_build_solution(runes)


## Auf jedem Feld der Folge die Nummern seiner Wellen.
func _build_solution(runes: RuneSequence) -> void:
	var numbers: Dictionary[int, PackedStringArray] = {}
	for wave in runes.get_shown_fields().size():
		var field := runes.get_safe_field(wave)
		if not numbers.has(field):
			numbers[field] = PackedStringArray()
		numbers[field].append(str(wave + 1))
	for field in numbers:
		_solution_labels.append(
			_add_label(
				", ".join(numbers[field]), runes.get_field_rect(field), _config.solution_font_size
			)
		)


## Der Blitz bedeckt die Arena außerhalb des Rasters.
func _build_flash(arena: Rect2, grid: Rect2) -> void:
	_flash = Node2D.new()
	_flash.modulate.a = 0.0
	add_child(_flash)
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for rect: Rect2 in [
		Rect2(arena.position, Vector2(arena.size.x, grid.position.y)),
		Rect2(0.0, grid.end.y, arena.size.x, arena.end.y - grid.end.y),
		Rect2(0.0, grid.position.y, grid.position.x, grid.size.y),
		Rect2(grid.end.x, grid.position.y, arena.end.x - grid.end.x, grid.size.y),
	]:
		var flash_rect := ColorRect.new()
		flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		flash_rect.position = rect.position
		flash_rect.size = rect.size
		flash_rect.color = _config.flash_color
		flash_rect.material = additive
		_flash.add_child(flash_rect)


func _explode_all_but(safe_field: int) -> void:
	for field in _fields.size():
		var sprite := _fields[field]
		if field == safe_field:
			sprite.play(ArchivistRuneVisualConfig.CLIP_REST)
			continue
		sprite.play(ArchivistRuneVisualConfig.CLIP_EXPLOSION)
		# `play` mit demselben Namen setzt eine laufende Animation nicht zurück.
		sprite.set_frame_and_progress(0, 0.0)


func _show_lit(runes: RuneSequence) -> void:
	if runes.get_step() > RuneSequence.Step.GATHER:
		return
	var lit_field := runes.get_lit_field()
	for field in _fields.size():
		_fields[field].play(
			(
				ArchivistRuneVisualConfig.CLIP_GLOW
				if field == lit_field
				else ArchivistRuneVisualConfig.CLIP_REST
			)
		)


func _add_label(text: String, rect: Rect2, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", _config.text_color)
	label.add_theme_color_override(&"font_outline_color", _config.outline_color)
	label.add_theme_constant_override(&"outline_size", _config.outline_size)
	label.visible = false
	add_child(label)
	return label
