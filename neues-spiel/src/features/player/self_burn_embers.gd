class_name SelfBurnEmbers
extends Node2D
## Die Glut auf der Figur, solange sie brennt (PRD Boss-Ressourcen und Unikate 5.4, Selbstbrand des
## Glutträgers): zwei glühende Flecken auf den Schultern, die pulsieren, Funken, die von dort
## aufsteigen und hinter der Figur herziehen, und ein flackerndes warmes Licht (`PointLight2D`).
## Kind der `PlayerHealthBar` (Ursprung = Körpermitte der Figur); sie ruft `show_burn` jedes Bild.
##
## „Animationen reduzieren“: keine Funken, die Flecken pulsieren nicht, das Licht steht still.
## „Blitzen verringern“: Licht und Flackern gedämpft (`SelfBurnLook.reduced_flash_factor`).

## Kantenlänge der weichen Textur von Flecken und Licht in Pixeln.
const GLOW_TEXTURE_SIZE_PX: int = 64

## Aussehen (Farben, Lage der Schultern, Funken, Licht).
@export var look: SelfBurnLook

var _sparks: CPUParticles2D = null
var _light: PointLight2D = null
var _glow: GradientTexture2D = null
var _is_burning: bool = false
var _is_motion_reduced: bool = false
var _flash_factor: float = 1.0
var _time_s: float = 0.0


func _ready() -> void:
	set_process(false)


## Zeigt die Glut oder nimmt sie weg.
func show_burn(is_burning: bool) -> void:
	if look == null or is_burning == _is_burning:
		return
	if _glow == null:
		_build()
	_is_burning = is_burning
	visible = is_burning
	_sparks.emitting = is_burning and not _is_motion_reduced and look.spark_count > 0
	_light.enabled = is_burning and look.light_energy > 0.0
	set_process(is_burning)
	_update_light()
	queue_redraw()


## Glüht die Figur gerade?
func is_burning() -> bool:
	return _is_burning


## Die Stärke des Lichts gerade (0 ohne Brand).
func get_light_energy() -> float:
	return _light.energy if _light != null and _light.enabled else 0.0


## Fliegen gerade Funken (nie mit „Animationen reduzieren“)?
func are_sparks_emitting() -> bool:
	return _sparks != null and _sparks.emitting


func _process(delta: float) -> void:
	if _is_motion_reduced:
		return
	_time_s += delta
	_update_light()
	queue_redraw()


func _build() -> void:
	_is_motion_reduced = InterfaceService.is_motion_reduced()
	_flash_factor = look.reduced_flash_factor if InterfaceService.is_flashing_reduced() else 1.0
	_glow = _build_glow()
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = additive
	_sparks = SelfBurnSparks.build(look, maxi(look.spark_count, 1), look.spark_lifetime_s)
	_sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_POINTS
	var shoulder := look.shoulder_offset
	_sparks.emission_points = PackedVector2Array(
		[
			Vector2(-shoulder.x, shoulder.y),
			Vector2(shoulder.x, shoulder.y),
			Vector2(-shoulder.x * 0.5, shoulder.y + 2.0),
			Vector2(shoulder.x * 0.5, shoulder.y + 2.0),
		]
	)
	add_child(_sparks)
	_light = PointLight2D.new()
	_light.texture = _glow
	_light.texture_scale = look.light_size / GLOW_TEXTURE_SIZE_PX
	_light.color = look.light_color
	_light.position = Vector2(0.0, shoulder.y)
	_light.enabled = false
	add_child(_light)


## Das Licht flackert aus zwei Sinus-Wellen (ruhig, ohne Zufall); mit „Animationen reduzieren“
## steht es auf mittlerer Stärke.
func _update_light() -> void:
	if _light == null:
		return
	var wave := 0.5 * sin(_time_s * 11.0) + 0.3 * sin(_time_s * 23.7 + 1.3)
	var flicker := 0.0 if _is_motion_reduced else wave * look.light_flicker * _flash_factor
	_light.energy = look.light_energy * _flash_factor * (1.0 + flicker)


func _draw() -> void:
	if not _is_burning or _glow == null:
		return
	var pulse := 0.0 if _is_motion_reduced else sin(_time_s * TAU * look.glow_pulse_per_s)
	var radius := look.glow_radius * (1.0 + 0.12 * pulse)
	var shoulder := look.shoulder_offset
	for side: float in [-1.0, 1.0]:
		var center := Vector2(shoulder.x * side, shoulder.y)
		var outer := Color(look.ember_color, look.glow_alpha * (0.85 + 0.15 * pulse))
		_draw_glow(center, radius * 1.5, outer)
		var core := Color(look.hot_color, look.glow_alpha * 0.8)
		_draw_glow(center + Vector2(0.0, -1.0), radius * 0.6, core)


func _draw_glow(center: Vector2, radius: float, color: Color) -> void:
	var half := Vector2(radius, radius)
	draw_texture_rect(_glow, Rect2(center - half, half * 2.0), false, color)


static func _build_glow() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color.WHITE)
	gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	gradient.add_point(0.4, Color(1.0, 1.0, 1.0, 0.45))
	var glow := GradientTexture2D.new()
	glow.gradient = gradient
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(0.5, 0.0)
	glow.width = GLOW_TEXTURE_SIZE_PX
	glow.height = GLOW_TEXTURE_SIZE_PX
	return glow
