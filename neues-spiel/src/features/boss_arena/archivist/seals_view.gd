class_name SealsView
extends Node2D
## Zeigt die Siegel des Archivars (PRD Boss4_Archivar, Abschnitt 5.7): die Reihenfolge mit großer
## Ziffer, Treffer, Bruch und die Restzeit. Was geschieht, entscheidet die `SealOrder`.

var _config: ArchivistSealVisualConfig = null
var _frames: SpriteFrames = null
var _seals: SealOrder = null
var _sprites: Array[AnimatedSprite2D] = []
var _numbers: Array[Label] = []
var _time_label: Label = null
var _linger_remaining_ms: float = 0.0


func setup(config: ArchivistSealVisualConfig) -> void:
	_config = config
	_frames = SpriteFramesBuilder.build(config.get_clips(), config.frame_size)


## Ein Frame: der Stand der Siegel (`null` = keine). Gebrochene bleiben am Ende kurz liegen.
func show_seals(
	seals: SealOrder, delta_ms: float, boss_position: Vector2, remaining_ms: float, shows_all: bool
) -> void:
	if seals != _seals:
		_change(seals)
	if seals == null:
		_linger_remaining_ms = maxf(0.0, _linger_remaining_ms - delta_ms)
		if _linger_remaining_ms <= 0.0:
			clear()
		return
	var step := seals.get_step()
	for seal in _sprites.size():
		_show_seal(seal, step, shows_all)
	_time_label.visible = step == SealOrder.Step.BREAK
	_time_label.text = str(ceili(remaining_ms / 1000.0))
	_time_label.position = boss_position + _config.time_offset - _config.label_size / 2.0


## Ein Feuerball hat das Siegel getroffen (zählt schon oder macht alle wieder ganz).
func play_hit(seal: int, hit_result: SealOrder.HitResult) -> void:
	match hit_result:
		SealOrder.HitResult.HIT:
			_play(seal, ArchivistSealVisualConfig.CLIP_HIT)
		SealOrder.HitResult.BROKEN:
			_play(seal, ArchivistSealVisualConfig.CLIP_BROKEN)
		SealOrder.HitResult.BACKLASH:
			for each_seal in _sprites.size():
				_play(each_seal, ArchivistSealVisualConfig.CLIP_HIT)


## Alles verschwindet sofort.
func clear() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_sprites.clear()
	_numbers.clear()
	_time_label = null
	_seals = null
	_linger_remaining_ms = 0.0


func get_sprites() -> Array[AnimatedSprite2D]:
	return _sprites


func get_numbers() -> Array[Label]:
	return _numbers


func get_time_label() -> Label:
	return _time_label


func _change(seals: SealOrder) -> void:
	var was_solved := _seals != null and _seals.is_done()
	if seals == null and was_solved:
		_seals = null
		_linger_remaining_ms = _config.linger_ms
		_time_label.visible = false
		for number in _numbers:
			number.visible = false
		return
	clear()
	_seals = seals
	if seals == null:
		return
	for seal in seals.get_count():
		var sprite := AnimatedSprite2D.new()
		sprite.sprite_frames = _frames
		sprite.position = seals.get_center(seal)
		sprite.scale = Vector2.ONE * _config.scale
		sprite.play(ArchivistSealVisualConfig.CLIP_ACTIVE)
		sprite.animation_finished.connect(_on_clip_finished.bind(sprite))
		add_child(sprite)
		_sprites.append(sprite)
		var number := _add_label(_config.number_font_size)
		number.text = str(seals.get_number(seal))
		number.position = seals.get_center(seal) - _config.label_size / 2.0
		_numbers.append(number)
	_time_label = _add_label(_config.time_font_size)


func _show_seal(seal: int, step: SealOrder.Step, shows_all: bool) -> void:
	var is_lit := _seals.get_lit_seal() == seal
	_numbers[seal].visible = is_lit or shows_all
	_sprites[seal].modulate = Color.WHITE
	if step < SealOrder.Step.BREAK:
		_sprites[seal].modulate = _config.lit_color if is_lit else _config.dim_color


func _play(seal: int, clip: StringName) -> void:
	_sprites[seal].play(clip)
	# `play` mit demselben Namen setzt eine laufende Animation nicht zurück.
	_sprites[seal].set_frame_and_progress(0, 0.0)


## Nach einem Treffer sieht das Siegel wieder ganz aus, ein gebrochenes bleibt liegen.
func _on_clip_finished(sprite: AnimatedSprite2D) -> void:
	if sprite.animation == ArchivistSealVisualConfig.CLIP_HIT:
		sprite.play(ArchivistSealVisualConfig.CLIP_ACTIVE)


func _add_label(font_size: int) -> Label:
	var label := Label.new()
	label.size = _config.label_size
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
