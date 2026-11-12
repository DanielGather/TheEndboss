class_name AnchorView
extends Node2D
## Ein Seelenanker mit Band zum Boss (PRD Boss3_Seelenhirte, Abschnitt 9.4): ein stehender
## Kristall (Raute mit Verlauf von dunklem Petrol unten zu Türkis oben, heller Umriss), der sanft
## schwebt, ein additiver Sockel in der Größe der Hitbox und eine eigene Leiste. Bei einem Treffer
## blitzt er weiß; kurz vor der Fokus-Heilung blinkt die Leiste und der Umriss pulsiert schneller;
## heilt er sich, läuft ein grüner Ring von unten nach oben. Er wächst beim Erscheinen aus dem
## Boden. Das Band (Glühen und heller Kern) führt zum Boss, die Energie fließt zu ihm. Die Ansicht
## führt nur aus; die Ansichten kommen aus einem Pool.

var _look: AnchorLook = null
var _anchor_id: int = 0
var _last_hp: float = 0.0
var _time_s: float = 0.0
var _is_warning: bool = false
var _band_glow: Line2D
var _band_core: Line2D
var _socket: Sprite2D
var _crystal_root: Node2D
var _crystal: Polygon2D
var _outline: Line2D
var _health_bar: EntityHealthBar


func setup(
	look: AnchorLook,
	art: SoulArt,
	band_material: ShaderMaterial,
	hitbox_radius: float,
	health_bar_scene: PackedScene
) -> void:
	_look = look
	var stripes := SoulArt.stripe_texture(look.band_stripe_length, look.band_stripe_gap)
	_band_glow = _band(Color(look.band_glow_color, look.band_glow_alpha), look.band_glow_width)
	_band_glow.material = art.additive_material
	_band_core = _band(look.band_core_color, look.band_core_width)
	_band_core.texture = stripes
	_band_core.texture_mode = Line2D.LINE_TEXTURE_TILE
	_band_core.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_band_core.material = band_material
	_socket = Sprite2D.new()
	_socket.texture = art.glow_texture
	_socket.material = art.additive_material
	_socket.modulate = Color(look.socket_color, look.socket_alpha)
	_socket.scale = Vector2.ONE * hitbox_radius * 2.0 / SoulArt.GLOW_TEXTURE_SIZE_PX
	add_child(_socket)
	_crystal_root = Node2D.new()
	add_child(_crystal_root)
	var half := look.crystal_size / 2.0
	var rhombus := PackedVector2Array(
		[Vector2(0.0, -half.y), Vector2(half.x, 0.0), Vector2(0.0, half.y), Vector2(-half.x, 0.0)]
	)
	_crystal = Polygon2D.new()
	_crystal.polygon = rhombus
	var middle := look.color_bottom.lerp(look.color_top, 0.5)
	_crystal.vertex_colors = PackedColorArray([look.color_top, middle, look.color_bottom, middle])
	_crystal_root.add_child(_crystal)
	_outline = Line2D.new()
	_outline.points = rhombus
	_outline.closed = true
	_outline.width = look.outline_width
	_outline.default_color = look.outline_color
	_crystal_root.add_child(_outline)
	_health_bar = health_bar_scene.instantiate() as EntityHealthBar
	add_child(_health_bar)
	_health_bar.setup(look.health_bar)
	release()


func _process(delta: float) -> void:
	_time_s += delta
	_crystal_root.position.y = sin(TAU * _time_s / _look.hover_s) * _look.hover_px
	var pulse_hz := _look.warning_outline_pulse_hz if _is_warning else _look.outline_pulse_hz
	var pulse := 0.5 + 0.5 * sin(TAU * pulse_hz * _time_s)
	_outline.modulate.a = lerpf(_look.outline_pulse_min_alpha, 1.0, pulse)
	var blink_off := _is_warning and fmod(_time_s * _look.warning_blink_hz, 1.0) >= 0.5
	_health_bar.visible = not blink_off


## Zeigt den Anker der Domain; das Band reicht zum Boss. `ms_until_regen` ist die Zeit bis zur
## Fokus-Heilung.
func show_anchor(anchor: SoulAnchor, boss_position: Vector2, ms_until_regen: float) -> void:
	if _anchor_id != anchor.id:
		_anchor_id = anchor.id
		_last_hp = anchor.hp
		_appear()
	position = anchor.position
	visible = true
	set_process(true)
	var band := PackedVector2Array([Vector2.ZERO, boss_position - anchor.position])
	_band_glow.points = band
	_band_core.points = band
	_health_bar.show_health(anchor.hp, anchor.max_hp)
	if anchor.hp < _last_hp:
		_flash()
	_last_hp = anchor.hp
	_is_warning = anchor.hp < anchor.max_hp and ms_until_regen <= _look.warning_s * 1000.0


## Die Fokus-Heilung: Ein grüner Ring läuft von unten nach oben über den Kristall.
func play_regen() -> void:
	if not is_inside_tree():
		return
	var half := _look.crystal_size / 2.0
	var ring := Line2D.new()
	ring.closed = true
	ring.width = _look.regen_ring_width
	ring.default_color = _look.regen_ring_color
	ring.points = SoulArt.circle_points(1.0, _look.regen_ring_points)
	ring.scale = Vector2(half.x, half.x * _look.regen_ring_flatness)
	ring.position = Vector2(0.0, half.y)
	_crystal_root.add_child(ring)
	var sweep := ring.create_tween()
	sweep.tween_property(ring, "position:y", -half.y, _look.regen_ring_ms / 1000.0)
	sweep.tween_callback(ring.queue_free)


## Die Linien des Bands (für das Verblassen nach dem Zerspringen).
func get_band_points() -> PackedVector2Array:
	return _band_core.points


func get_anchor_id() -> int:
	return _anchor_id


## Zurück in den Pool.
func release() -> void:
	_anchor_id = 0
	visible = false
	_is_warning = false
	set_process(false)


func _band(color: Color, width: float) -> Line2D:
	var line := Line2D.new()
	line.default_color = color
	line.width = width
	add_child(line)
	return line


func _appear() -> void:
	_crystal_root.scale = Vector2(1.0, 0.0)
	if not is_inside_tree():
		_crystal_root.scale = Vector2.ONE
		return
	var grow := create_tween()
	grow.tween_property(_crystal_root, "scale", Vector2.ONE, _look.appear_ms / 1000.0)


func _flash() -> void:
	var brightness := _look.hit_flash_brightness
	_crystal.modulate = Color(brightness, brightness, brightness)
	if not is_inside_tree():
		_crystal.modulate = Color.WHITE
		return
	var fade := create_tween()
	fade.tween_property(_crystal, "modulate", Color.WHITE, _look.hit_flash_ms / 1000.0)
