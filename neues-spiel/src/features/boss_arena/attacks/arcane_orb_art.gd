class_name ArcaneOrbArt
extends RefCounted
## Die gemeinsamen Teile der Optik aller Arkankugeln (PRD Warlock-Mechaniken, Abschnitt 2): Bilder,
## Umfärb-Material, Glühen und Schweif-Verlauf, einmal aus der `WarlockArcaneOrbConfig` gebaut und
## von allen Ansichten geteilt (viele Kugeln fliegen gleichzeitig). Reine Bausteine ohne Zustand;
## der Boss baut sie in `_ready()` und reicht sie an jede Ansicht.

const RECOLOR_SHADER: Shader = preload(
	"res://src/features/boss_arena/attacks/arcane_orb_recolor.gdshader"
)
## Kantenlänge der Textur des Glühens in Pixeln (reine Zeichen-Auflösung).
const GLOW_TEXTURE_SIZE_PX: int = 64

var frames: SpriteFrames
var recolor_material: ShaderMaterial
var additive_material: CanvasItemMaterial
var glow_texture: GradientTexture2D
var trail_gradient: Gradient


static func build(config: WarlockArcaneOrbConfig) -> ArcaneOrbArt:
	var art := ArcaneOrbArt.new()
	art.frames = SpriteFramesBuilder.build(config.sprite.get_clips(), config.sprite.frame_size)
	art.recolor_material = ShaderMaterial.new()
	art.recolor_material.shader = RECOLOR_SHADER
	art.recolor_material.set_shader_parameter(&"color_core", config.color_core)
	art.recolor_material.set_shader_parameter(&"color_mid", config.color_mid)
	art.recolor_material.set_shader_parameter(&"color_outer", config.color_outer)
	art.additive_material = CanvasItemMaterial.new()
	art.additive_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	art.glow_texture = _build_glow_texture(config)
	art.trail_gradient = _build_trail_gradient(config)
	return art


## Ein runder Verlauf: Kern innen, Mitte, Rand und nach außen durchsichtig.
static func _build_glow_texture(config: WarlockArcaneOrbConfig) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
	gradient.colors = PackedColorArray(
		[
			config.color_core,
			config.color_mid,
			Color(config.color_outer, 0.6),
			Color(config.color_outer, 0.0),
		]
	)
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = GLOW_TEXTURE_SIZE_PX
	texture.height = GLOW_TEXTURE_SIZE_PX
	return texture


## Der Schweif: hell am Anfang, lila in der Mitte, am Ende durchsichtig.
static func _build_trail_gradient(config: WarlockArcaneOrbConfig) -> Gradient:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	gradient.colors = PackedColorArray(
		[config.color_core, config.color_outer, Color(config.color_outer, 0.0)]
	)
	return gradient
