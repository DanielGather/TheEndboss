class_name ElementProjectileDetail
extends Node2D
## Die Form um den Kern eines Geschosses in Frost oder Blitz (PRD Elemente und Zustände 6.5, Etappe
## 7a), damit man das Element nicht nur an der Farbe erkennt: Frost – Eiskristalle kreisen langsam
## um den Kern; Blitz – zuckende Entladungen springen ruckartig vom Kern ab und werden ständig neu
## gezogen. Hängt am Geschoss (in Flugrichtung gedreht), additiv gezeichnet; alle Maße wachsen mit
## `size_scale` (Glutkern, Splitter). Werte aus `ElementLook` (Gruppe „Geschoss“).

## So viele Knicke hat eine Entladung (reine Zeichen-Auflösung).
const ARC_SEGMENTS: int = 4

## Ein additives Material für alle Formen (hält die Zeichen-Aufrufe gebündelt).
static var _shared_material: CanvasItemMaterial = null

var _look: ElementLook = null
var _size_scale: float = 1.0
var _time_s: float = 0.0
var _until_new_arcs_s: float = 0.0
var _arcs: Array[PackedVector2Array] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


static func create(look: ElementLook, size_scale: float) -> ElementProjectileDetail:
	var detail := ElementProjectileDetail.new()
	detail.name = "ElementDetail"
	detail._look = look
	detail._size_scale = size_scale
	if _shared_material == null:
		_shared_material = FireballEffectView.additive_material()
	detail.material = _shared_material
	detail._rng.randomize()
	return detail


func get_shape() -> ElementLook.Detail:
	return _look.projectile_detail


## Kristalle: einmal gezeichnet, der Knoten dreht sich (kein neues Zeichnen je Bild). Entladungen:
## nur neu gezeichnet, wenn sie neu springen.
func _process(delta: float) -> void:
	_time_s += delta
	if _look.projectile_detail == ElementLook.Detail.CRYSTALS:
		rotation = _time_s * TAU * _look.projectile_detail_speed
		return
	_until_new_arcs_s -= delta
	if _until_new_arcs_s > 0.0:
		return
	_build_arcs()
	_until_new_arcs_s = 1.0 / maxf(_look.projectile_detail_speed, 0.001)
	queue_redraw()


func _draw() -> void:
	match _look.projectile_detail:
		ElementLook.Detail.CRYSTALS:
			_draw_crystals()
		ElementLook.Detail.ARCS:
			for arc in _arcs:
				draw_polyline(
					arc, _look.projectile_detail_color, _look.projectile_detail_width * _size_scale
				)


## Kristalle: kurze, dicke Striche mit der Spitze nach außen um den Kern, in einem Aufruf (der
## Knoten dreht sich).
func _draw_crystals() -> void:
	var length := _look.projectile_detail_length * _size_scale
	var crystals := PackedVector2Array()
	for index in _look.projectile_detail_count:
		var outward := Vector2.from_angle(TAU * index / maxf(_look.projectile_detail_count, 1.0))
		crystals.append(outward * length * 0.5)
		crystals.append(outward * length * 1.5)
	draw_multiline(
		crystals, _look.projectile_detail_color, _look.projectile_detail_width * _size_scale
	)


## Neue Entladungen: je eine gezackte Linie vom Kern in eine zufällige Richtung.
func _build_arcs() -> void:
	_arcs.clear()
	var length := _look.projectile_detail_length * _size_scale
	for index in _look.projectile_detail_count:
		var direction := Vector2.from_angle(_rng.randf() * TAU)
		var arc := PackedVector2Array([Vector2.ZERO])
		for segment in ARC_SEGMENTS:
			var along := direction * length * float(segment + 1) / ARC_SEGMENTS
			var jitter := direction.orthogonal() * _rng.randf_range(-0.3, 0.3) * length
			arc.append(along + jitter)
		_arcs.append(arc)
