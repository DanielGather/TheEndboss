class_name SoulView
extends Node2D
## Eine fliegende Opferseele (PRD Boss3_Seelenhirte, Abschnitte 8.3 und 9.3): das Ghostfire-Sprite
## türkis getönt, dahinter ein additiver Glühkreis, ein kurzer Partikelschweif, eine eigene kleine
## Lebensleiste und die gestrichelte Ruf-Linie zum Boss, die langsam zu ihm wandert. Die Ansicht
## führt nur aus: Ort und Leben kommen von der Domain; die Ansichten kommen aus einem Pool.

var _soul_id: int = 0
var _look: SoulLook = null
var _call_line: Line2D
var _glow: Sprite2D
var _sprite: AnimatedSprite2D
var _trail: GPUParticles2D
var _health_bar: EntityHealthBar


func setup(look: SoulLook, art: SoulArt, health_bar_scene: PackedScene) -> void:
	_look = look
	_call_line = Line2D.new()
	_call_line.width = look.call_line_width
	_call_line.default_color = Color(look.call_line_color, look.call_line_alpha)
	_call_line.texture = art.dash_texture
	_call_line.texture_mode = Line2D.LINE_TEXTURE_TILE
	_call_line.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_call_line.material = art.call_line_material
	add_child(_call_line)
	_glow = Sprite2D.new()
	_glow.texture = art.glow_texture
	_glow.material = art.additive_material
	_glow.modulate = Color(look.glow_color, look.glow_alpha)
	_glow.scale = Vector2.ONE * look.glow_radius * 2.0 / SoulArt.GLOW_TEXTURE_SIZE_PX
	add_child(_glow)
	_trail = SoulArt.sparks(
		art, look.trail_amount, look.trail_lifetime_s, look.trail_size, look.glow_color
	)
	_trail.local_coords = false
	add_child(_trail)
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = art.frames
	_sprite.centered = false
	_sprite.offset = -look.anchor_px
	_sprite.scale = Vector2.ONE * look.scale
	_sprite.modulate = look.tint
	add_child(_sprite)
	_health_bar = health_bar_scene.instantiate() as EntityHealthBar
	add_child(_health_bar)
	_health_bar.setup(look.health_bar)
	release()


## Zeigt die Seele der Domain mit ihrem Leben; die Ruf-Linie reicht zum Boss.
func show_soul(soul: SacrificeSoul, boss_position: Vector2) -> void:
	if _soul_id != soul.id:
		_sprite.play(SoulArt.CLIP_FLYING)
		_trail.restart()
		_trail.emitting = _look.trail_amount > 0
	_soul_id = soul.id
	position = soul.position
	visible = true
	# Das Bild schaut nach rechts; fliegt die Seele nach links, wird es um den Anker gespiegelt.
	var facing_sign := -1.0 if boss_position.x < soul.position.x else 1.0
	_sprite.scale = Vector2(_look.scale * facing_sign, _look.scale)
	_call_line.points = PackedVector2Array([Vector2.ZERO, boss_position - soul.position])
	_health_bar.show_health(soul.hp, soul.max_hp)


## Zurück in den Pool.
func release() -> void:
	_soul_id = 0
	visible = false
	_trail.emitting = false


func get_soul_id() -> int:
	return _soul_id


func get_health_bar() -> EntityHealthBar:
	return _health_bar
