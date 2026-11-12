class_name SoulArt
extends RefCounted
## Was alle Opferseelen und Portale eines Kampfes teilen (PRD Boss3_Seelenhirte, Abschnitt 9:
## Materialien einmal bauen und teilen): die Clips der Seele, ein runder Verlauf für Glühen und
## Funken, das additive Material, die gestrichelte Textur der Ruf-Linie mit ihrem Shader und die
## Partikel für Schweif, Sog und Funkenstöße.

const CALL_LINE_SHADER: Shader = preload(
	"res://src/features/boss_arena/soul_shepherd/call_line.gdshader"
)
## Kantenlänge des runden Verlaufs in Pixeln; Sprites werden auf ihre Größe skaliert.
const GLOW_TEXTURE_SIZE_PX: int = 64
const CLIP_FLYING: StringName = &"flying"
const CLIP_DEATH: StringName = &"death"

var frames: SpriteFrames
var glow_texture: GradientTexture2D
var additive_material: CanvasItemMaterial
var dash_texture: ImageTexture
var call_line_material: ShaderMaterial


static func build(soul: SoulLook) -> SoulArt:
	var art := SoulArt.new()
	art.frames = SpriteFramesBuilder.build(soul.get_clips(), soul.frame_size)
	art.additive_material = CanvasItemMaterial.new()
	art.additive_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var gradient := Gradient.new()
	gradient.set_color(0, Color.WHITE)
	gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	art.glow_texture = GradientTexture2D.new()
	art.glow_texture.gradient = gradient
	art.glow_texture.fill = GradientTexture2D.FILL_RADIAL
	art.glow_texture.fill_from = Vector2(0.5, 0.5)
	art.glow_texture.fill_to = Vector2(1.0, 0.5)
	art.glow_texture.width = GLOW_TEXTURE_SIZE_PX
	art.glow_texture.height = GLOW_TEXTURE_SIZE_PX
	art.dash_texture = _dash_texture(soul)
	art.call_line_material = ShaderMaterial.new()
	art.call_line_material.shader = CALL_LINE_SHADER
	# Der Shader rechnet in Wiederholungen der Textur, die Config in Einheiten pro Sekunde.
	var dash_period := soul.dash_length + soul.dash_gap
	art.call_line_material.set_shader_parameter(
		&"scroll_speed", soul.call_line_scroll_speed / dash_period
	)
	return art


## Funken: aus dem runden Verlauf, in `amount` Stück, mit diesem Tempo und dieser Größe. Alles
## andere (Richtung, Emission, einmalig) setzt der Aufrufer.
static func sparks(
	art: SoulArt, amount: int, lifetime_s: float, size: float, color: Color
) -> GPUParticles2D:
	var particles := GPUParticles2D.new()
	particles.amount = maxi(amount, 1)
	particles.emitting = amount > 0
	particles.lifetime = lifetime_s
	particles.texture = art.glow_texture
	particles.material = art.additive_material
	particles.modulate = color
	var process := ParticleProcessMaterial.new()
	process.gravity = Vector3.ZERO
	process.scale_min = size / GLOW_TEXTURE_SIZE_PX
	process.scale_max = size / GLOW_TEXTURE_SIZE_PX
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var fade_texture := GradientTexture1D.new()
	fade_texture.gradient = fade
	process.color_ramp = fade_texture
	particles.process_material = process
	return particles


## Ein Kreis (oder Bogen) mit diesem Radius aus `points` Punkten.
static func circle_points(radius: float, points: int, arc_ratio: float = 1.0) -> PackedVector2Array:
	var circle := PackedVector2Array()
	for index in points + (1 if arc_ratio < 1.0 else 0):
		var angle := TAU * arc_ratio * index / points
		circle.append(Vector2(cos(angle), sin(angle)) * radius)
	return circle


## Ein Strich und eine Lücke als Textur: ein Pixel je Einheit, die Linie wiederholt sie.
static func _dash_texture(soul: SoulLook) -> ImageTexture:
	return stripe_texture(soul.dash_length, soul.dash_gap)


## Ein heller Abschnitt und eine Lücke als Textur (ein Pixel je Einheit), für gestrichelte und
## fließende Linien (Ruf-Linie, Band der Anker).
static func stripe_texture(on_length: float, off_length: float) -> ImageTexture:
	var dash_px := maxi(1, roundi(on_length))
	var gap_px := maxi(0, roundi(off_length))
	var image := Image.create(dash_px + gap_px, 1, false, Image.FORMAT_RGBA8)
	image.fill(Color(1.0, 1.0, 1.0, 0.0))
	for x in dash_px:
		image.set_pixel(x, 0, Color.WHITE)
	return ImageTexture.create_from_image(image)
