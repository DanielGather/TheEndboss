class_name FlameCloakView
extends Node2D
## Die Aura des Flammenmantels (FlameCloakController.ts in TheIdle): eine Fläche um die Figur mit
## dem Radius der effektiven Werte (er wächst mit "größerer Radius"), mit drehendem Ring, kreisenden
## Flammen und Glut nach innen wie beim Feuersturm (`AuraDrawing`); Farbe, Deckkraft und Aussehen
## aus der Config. Sie liegt unter der Figur (`z_index` der Config, negativ), damit die Figur
## sichtbar über ihr steht. Mit Blitz (Statikfeld, `use_look`) in den Farben des Blitzes, und am
## Rand knistern Entladungen. Nur Optik: Wen ein Tick trifft, entscheidet `AreaPulseAbility`.

## Farbe, Deckkraft und Tiefe der Aura.
@export var config: FlameCloakConfig

var _radius: float = 0.0
var _time_s: float = 0.0
var _heat_positions: Array[Vector2] = []
var _heat_levels: Array[float] = []
var _explosion_centers: Array[Vector2] = []
var _explosion_ages_ms: Array[float] = []
var _explosion_radius: float = 0.0
var _glow: GradientTexture2D
var _blasts: Node2D
var _look: FormElementLook = null


func _ready() -> void:
	z_index = config.z_index
	visible = false
	_glow = GlowTexture.build(Color.WHITE)
	_blasts = Node2D.new()
	_blasts.z_as_relative = false
	_blasts.z_index = config.explosion_z_index
	_blasts.top_level = true
	_blasts.material = FireballEffectView.additive_material()
	add_child(_blasts)
	_blasts.draw.connect(_draw_explosions)


## Ab jetzt in diesem Element (`null` = Feuer, die Werte der Config).
func use_look(look: FormElementLook) -> void:
	_look = look
	queue_redraw()


## Zeigt die Aura um diese Stelle mit diesem Radius; `delta_ms` treibt die Animation.
func show_aura(center: Vector2, radius: float, delta_ms: float = 0.0) -> void:
	position = center
	_radius = radius
	_time_s += delta_ms / 1000.0
	visible = true
	_age_explosions(delta_ms)
	queue_redraw()


## Glut an den aufgeheizten Gegnern (Wandlung Aufheizen): je Stelle eine Stärke von 0 bis 1.
func show_heat(positions: Array[Vector2], levels: Array[float]) -> void:
	_heat_positions = positions
	_heat_levels = levels


## Neue Explosionen (Wandlung Leichenzünder) an diesen Stellen mit diesem Radius.
func show_explosions(centers: Array[Vector2], radius_px: float) -> void:
	_explosion_radius = radius_px
	for center in centers:
		_explosion_centers.append(center)
		_explosion_ages_ms.append(0.0)
	_blasts.queue_redraw()


func get_explosion_count() -> int:
	return _explosion_centers.size()


func get_heat_count() -> int:
	return _heat_positions.size()


func _age_explosions(delta_ms: float) -> void:
	if _explosion_centers.is_empty():
		return
	for index in range(_explosion_ages_ms.size() - 1, -1, -1):
		_explosion_ages_ms[index] += delta_ms
		if _explosion_ages_ms[index] >= config.explosion_duration_ms:
			_explosion_centers.remove_at(index)
			_explosion_ages_ms.remove_at(index)
	_blasts.queue_redraw()


## Blitz und Ring jeder Explosion, additiv über den Gegnern.
func _draw_explosions() -> void:
	for index in _explosion_centers.size():
		var progress := clampf(_explosion_ages_ms[index] / config.explosion_duration_ms, 0.0, 1.0)
		var color := config.explosion_color if _look == null else _look.cloak_explosion_color
		color.a *= 1.0 - progress
		var radius := _explosion_radius * (0.35 + 0.65 * (1.0 - pow(1.0 - progress, 2.0)))
		var center := _explosion_centers[index]
		_blasts.draw_texture_rect(
			_glow, Rect2(center - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false, color
		)
		_blasts.draw_arc(center, radius, 0.0, TAU, 48, color, 4.0 * (1.0 - progress) + 1.0, true)


func get_radius() -> float:
	return _radius


## Die Füllfarbe (Farbe der Config mit ihrer Deckkraft, im anderen Element die des Looks).
func get_fill_color() -> Color:
	if _look != null:
		return Color(_look.cloak_color, _look.cloak_alpha)
	var fill := config.color
	fill.a = config.alpha
	return fill


func _draw() -> void:
	var visuals := config.visuals if _look == null else _look.cloak_visuals
	draw_circle(Vector2.ZERO, _radius, get_fill_color())
	AuraDrawing.draw_ring(self, visuals, _radius, _time_s)
	AuraDrawing.draw_embers(self, visuals, _radius, _time_s)
	AuraDrawing.draw_flames(self, visuals, _radius, _time_s)
	if _look != null and _look.style == FormElementLook.Style.LIGHTNING:
		LightningArcDrawing.draw_rim_arcs(
			self, Vector2.ZERO, _radius, _look.cloak_arc_count, _time_s * 1000.0, _look
		)
	elif _look != null:
		IceCrystalDrawing.draw_sparkles(
			self, Vector2.ZERO, _radius, _look.sparkle_count, _time_s * 1000.0, _look
		)
		IceCrystalDrawing.draw_rim_spikes(
			self, Vector2.ZERO, _radius, _look.cloak_crystal_count, _time_s * 1000.0, _look
		)
	for index in _heat_positions.size():
		var heat := config.heat_glow_color if _look == null else _look.cloak_heat_color
		heat.a *= _heat_levels[index]
		var radius := config.heat_glow_radius_px * (0.6 + 0.4 * _heat_levels[index])
		draw_texture_rect(
			_glow,
			Rect2(
				_heat_positions[index] - position - Vector2.ONE * radius, Vector2.ONE * radius * 2.0
			),
			false,
			heat
		)
