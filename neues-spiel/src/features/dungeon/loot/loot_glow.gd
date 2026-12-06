class_name LootGlow
extends Sprite2D
## Der Schein unter einem Fund in der Farbe seiner Qualität (PRD Item-Affixe 4.7): eine kleine
## Fläche mit dem Shader `loot_glow.gdshader` (weicher Kreis, additiv, sanfter Puls). Mit
## „Animationen reduzieren“ pulsiert er nicht. Werte aus der `LootGlowConfig`; `ItemDropsView`
## legt ihn unter das Bild des Fundes.

const GLOW_SHADER: Shader = preload("res://src/features/dungeon/loot/loot_glow.gdshader")
## Kantenlänge der weißen Fläche, die der Shader färbt.
const TEXTURE_SIZE_PX: int = 8

static var _blank_texture: ImageTexture = null

var _color: Color = Color.WHITE
var _pulse_amount: float = 0.0
var _base_scale: float = 1.0


## Färbt den Schein und setzt seine Form; `is_motion_reduced` hält ihn ruhig.
func setup(glow_color: Color, config: LootGlowConfig, is_motion_reduced: bool) -> void:
	_color = glow_color
	_pulse_amount = 0.0 if is_motion_reduced else config.pulse_amount
	texture = _get_blank_texture()
	_base_scale = config.radius_px * 2.0 / TEXTURE_SIZE_PX
	scale = Vector2.ONE * _base_scale
	var shader_material := ShaderMaterial.new()
	shader_material.shader = GLOW_SHADER
	shader_material.set_shader_parameter(&"glow_color", glow_color)
	shader_material.set_shader_parameter(&"strength", config.strength)
	shader_material.set_shader_parameter(&"falloff_power", config.falloff_power)
	shader_material.set_shader_parameter(&"pulse_period_s", config.pulse_period_s)
	shader_material.set_shader_parameter(&"pulse_amount", _pulse_amount)
	material = shader_material


## Folgt Größe und Ort des Fundes (Aufpoppen, Schrumpfen beim Einsammeln).
func follow(display_position: Vector2, scale_factor: float) -> void:
	position = display_position
	scale = Vector2.ONE * _base_scale * scale_factor


func get_color() -> Color:
	return _color


## Schwankung der Deckkraft; 0 = ruhig.
func get_pulse_amount() -> float:
	return _pulse_amount


## Der Radius des Scheins bei normaler Größe, in Einheiten.
func get_radius_px() -> float:
	return _base_scale * TEXTURE_SIZE_PX / 2.0


static func _get_blank_texture() -> ImageTexture:
	if _blank_texture == null:
		var image := Image.create(TEXTURE_SIZE_PX, TEXTURE_SIZE_PX, false, Image.FORMAT_RGBA8)
		image.fill(Color.WHITE)
		_blank_texture = ImageTexture.create_from_image(image)
	return _blank_texture
