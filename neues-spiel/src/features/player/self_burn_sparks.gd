class_name SelfBurnSparks
extends RefCounted
## Aufsteigende Funken des Selbstbrands (für die Glut auf der Figur und die Kante der Lebensleiste):
## additiv, jung heiß und hell, danach tiefrot und durchsichtig, kleiner werdend, leicht taumelnd.
## Die Funken bleiben in der Welt liegen (`local_coords` aus), so ziehen sie hinter der Figur her.

## Kantenlänge der weichen Punkt-Textur in Pixeln.
const DOT_SIZE_PX: int = 16


## Ein Funken-Sprüher mit `amount` Funken, die `lifetime_s` Sekunden leben (noch ohne Lage und
## Form der Quelle; die setzt der Aufrufer). Sprüht erst, wenn `emitting` gesetzt wird.
static func build(look: SelfBurnLook, amount: int, lifetime_s: float) -> CPUParticles2D:
	var sparks := CPUParticles2D.new()
	sparks.emitting = false
	sparks.amount = amount
	sparks.lifetime = lifetime_s
	sparks.randomness = 0.5
	sparks.local_coords = false
	sparks.texture = _build_dot()
	sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	sparks.direction = Vector2.UP
	sparks.spread = 30.0
	sparks.gravity = Vector2(0.0, -look.spark_rise_speed * 0.6)
	sparks.initial_velocity_min = look.spark_rise_speed * 0.3
	sparks.initial_velocity_max = look.spark_rise_speed * 0.8
	sparks.damping_min = 4.0
	sparks.damping_max = 12.0
	sparks.tangential_accel_min = -18.0
	sparks.tangential_accel_max = 18.0
	var size_share := look.spark_size / float(DOT_SIZE_PX)
	sparks.scale_amount_min = size_share * 0.6
	sparks.scale_amount_max = size_share * 1.3
	sparks.scale_amount_curve = _shrink_curve()
	sparks.color_ramp = _ramp(look)
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	sparks.material = additive
	return sparks


## Jung heiß, dann Glut, am Ende durchsichtig.
static func _ramp(look: SelfBurnLook) -> Gradient:
	var ramp := Gradient.new()
	ramp.set_color(0, look.hot_color)
	ramp.set_color(1, Color(look.ember_color, 0.0))
	ramp.add_point(0.35, look.ember_color)
	return ramp


static func _shrink_curve() -> Curve:
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 1.0))
	curve.add_point(Vector2(1.0, 0.2))
	return curve


## Ein weicher runder Punkt (weiß in der Mitte, am Rand durchsichtig).
static func _build_dot() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color.WHITE)
	gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var dot := GradientTexture2D.new()
	dot.gradient = gradient
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(0.5, 0.0)
	dot.width = DOT_SIZE_PX
	dot.height = DOT_SIZE_PX
	return dot
