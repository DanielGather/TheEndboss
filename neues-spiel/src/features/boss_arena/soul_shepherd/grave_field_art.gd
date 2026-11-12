class_name GraveFieldArt
extends RefCounted
## Was alle Grabfelder eines Kampfes teilen (PRD Boss3_Seelenhirte, Abschnitt 9: Shader und
## Materialien einmal laden und teilen): die Kreispunkte, der Verlauf der aktiven Fläche (Ersatz
## ohne Shader), das Shader-Material, das additive Material und die Partikel. Gebaut aus der
## `GraveFieldLook` und dem Radius der `GraveFieldConfig`.

const SHADER: Shader = preload("res://src/features/boss_arena/soul_shepherd/grave_field.gdshader")
## Kantenlänge der Verlaufs-Texturen in Pixeln; die Sprites werden auf den Radius skaliert.
const TEXTURE_SIZE_PX: int = 128

## Ein Kreis mit dem Radius der Zone (für Ringe und Füllung).
var circle: PackedVector2Array
## Die aktive Fläche: radialer Verlauf (mit Shader nur die Fläche, die der Shader färbt).
var active_texture: GradientTexture2D
## Das Material der aktiven Fläche: Shader oder additiv.
var active_material: Material
var additive_material: CanvasItemMaterial
var particle_material: ParticleProcessMaterial
var particle_texture: GradientTexture2D


static func build(look: GraveFieldLook, radius: float) -> GraveFieldArt:
	var art := GraveFieldArt.new()
	for index in look.circle_points:
		var angle := TAU * index / look.circle_points
		art.circle.append(Vector2(cos(angle), sin(angle)) * radius)
	art.additive_material = CanvasItemMaterial.new()
	art.additive_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	art.active_texture = _radial_texture(
		Color(look.active_center_color, look.active_alpha * look.center_alpha_ratio),
		Color(look.active_rim_color, look.active_alpha)
	)
	art.active_material = art.additive_material
	if look.use_shader:
		var shader_material := ShaderMaterial.new()
		shader_material.shader = SHADER
		shader_material.set_shader_parameter(&"center_color", look.active_center_color)
		shader_material.set_shader_parameter(&"rim_color", look.active_rim_color)
		shader_material.set_shader_parameter(&"alpha", look.active_alpha)
		shader_material.set_shader_parameter(&"swirl_speed", look.swirl_speed)
		shader_material.set_shader_parameter(&"noise_scale", look.noise_scale)
		shader_material.set_shader_parameter(&"noise_strength", look.noise_strength)
		shader_material.set_shader_parameter(&"center_alpha_ratio", look.center_alpha_ratio)
		art.active_material = shader_material
	art.particle_texture = _radial_texture(look.particle_color, Color(look.particle_color, 0.0))
	art.particle_material = _particles(look, radius)
	return art


## Ein runder Verlauf von `inner` in der Mitte zu `outer` am Rand, außen durchsichtig.
static func _radial_texture(inner: Color, outer: Color) -> GradientTexture2D:
	var gradient := Gradient.new()
	# Außerhalb des Kreises (die Ecken der Textur) ist sie durchsichtig.
	gradient.set_color(0, inner)
	gradient.set_color(1, Color(outer, 0.0))
	gradient.add_point(0.98, outer)
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = TEXTURE_SIZE_PX
	texture.height = TEXTURE_SIZE_PX
	return texture


## Funken aus der ganzen Fläche, die nach oben steigen und verblassen.
static func _particles(look: GraveFieldLook, radius: float) -> ParticleProcessMaterial:
	var particles := ParticleProcessMaterial.new()
	particles.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = radius
	particles.gravity = Vector3.ZERO
	particles.direction = Vector3(0.0, -1.0, 0.0)
	particles.spread = 0.0
	particles.initial_velocity_min = look.particle_rise_speed
	particles.initial_velocity_max = look.particle_rise_speed
	var particle_scale := look.particle_size / TEXTURE_SIZE_PX
	particles.scale_min = particle_scale
	particles.scale_max = particle_scale
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var fade_texture := GradientTexture1D.new()
	fade_texture.gradient = fade
	particles.color_ramp = fade_texture
	return particles
