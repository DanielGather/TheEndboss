class_name RelicEffectsView
extends Node2D
## Was die Relikt-Verhalten im Dungeon zeigen (PRD_Relikte_Katalog 3 und 7): die Brandflächen der
## Aschekrone (additive Kreise) und die Ringe der Explosionen des Herz des Vulkans. Zeichnet nur,
## was `DungeonRelicBehaviors` ihr gibt. Farben aus der `RelicRunConfig`.

var _config: RelicRunConfig
var _fields: Array[AshFields.Field] = []
## Ringe: Mittelpunkt, Radius und verbleibende Millisekunden.
var _rings: Array[Vector3] = []
var _ring_radii: Array[float] = []


func setup(config: RelicRunConfig) -> void:
	_config = config
	z_index = -1
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = additive


func show_fields(fields: Array[AshFields.Field]) -> void:
	_fields = fields
	queue_redraw()


## Ein Ring einer Explosion an diesem Ort.
func show_ring(center: Vector2, radius: float) -> void:
	_rings.append(Vector3(center.x, center.y, _config.vulcan_ring_ms))
	_ring_radii.append(radius)


func advance(delta_ms: float) -> void:
	var kept_rings: Array[Vector3] = []
	var kept_radii: Array[float] = []
	for index in _rings.size():
		var ring := _rings[index]
		ring.z -= delta_ms
		if ring.z > 0.0:
			kept_rings.append(ring)
			kept_radii.append(_ring_radii[index])
	_rings = kept_rings
	_ring_radii = kept_radii
	queue_redraw()


func _draw() -> void:
	if _config == null:
		return
	for field in _fields:
		draw_circle(field.center, field.radius, _config.ash_crown_color)
	for index in _rings.size():
		var ring := _rings[index]
		var progress := 1.0 - ring.z / _config.vulcan_ring_ms
		var color := _config.vulcan_color
		color.a *= 1.0 - progress
		draw_arc(
			Vector2(ring.x, ring.y),
			_ring_radii[index] * (0.6 + 0.4 * progress),
			0.0,
			TAU,
			32,
			color,
			4.0,
			true
		)
