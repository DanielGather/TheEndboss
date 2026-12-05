class_name EmberSpiritsFormFx
extends Node2D
## Die Optik der Glutgeister-Formen (PRD Talentbäume der Zauber 8, Etappe 13b), Kind der
## `EmberSpiritsView`, im Schein darüber: der Stampfring des Koloss (Ring, Glut am Boden,
## Stoßlinien nach außen) im Umkreis seines Stoßes, die Glutkugeln der Irrlichter mit Leuchtspur
## und die kleinen Irrlichter der Lichterbrut, die schweben und pulsieren. Den großen Koloss und
## die violetten Geister des Geisterschwarms zeichnet die `EmberSpiritsView` selbst. Werte aus dem
## `EmberSpiritsLook`; „Blitzen verringern“ dämpft Schein und Ringe. Nur Anzeige.

## Ecken der Ringe (reine Zeichen-Auflösung).
const ARC_POINTS: int = 40
## Abschnitte der Leuchtspur einer Kugel (reine Zeichen-Auflösung).
const ORB_TAIL_STEPS: int = 5
## Ecken der Flamme eines Irrlichts (reine Zeichen-Auflösung).
const WISP_POINTS: int = 8

var _look: EmberSpiritsLook = null
var _stomps: Array[Stomp] = []
var _orb_positions: PackedVector2Array = PackedVector2Array()
var _orb_directions: PackedVector2Array = PackedVector2Array()
var _wisp_positions: PackedVector2Array = PackedVector2Array()
var _flash: float = 1.0
var _time_s: float = 0.0


## Ein Stoß des Koloss, der kurz zu sehen ist.
class Stomp:
	extends RefCounted
	var center: Vector2
	var radius: float
	var age_ms: float = 0.0


static func create(look: EmberSpiritsLook) -> EmberSpiritsFormFx:
	var fx := EmberSpiritsFormFx.new()
	fx.name = "FormFx"
	fx._look = look
	fx.material = FireballEffectView.additive_material()
	return fx


## Zeigt die Form des Bilds: `strikes` sind die Stöße dieses Bilds (beim Koloss je ein
## Stampfring), `flash` der Faktor von „Blitzen verringern“. `picture` `null`: nichts Neues.
func show_form(picture: EmberSpiritsPicture, strikes: PackedVector2Array, flash: float) -> void:
	_flash = flash
	if picture == null:
		_orb_positions = PackedVector2Array()
		_orb_directions = PackedVector2Array()
		_wisp_positions = PackedVector2Array()
		queue_redraw()
		return
	_orb_positions = picture.orb_positions
	_orb_directions = picture.orb_directions
	_wisp_positions = picture.wisp_positions
	if picture.colossus_radius_px > 0.0:
		for point in strikes:
			_add_stomp(point, picture.colossus_radius_px)
	queue_redraw()


## Lässt Ringe altern und Irrlichter pulsieren, um `delta_s` Sekunden.
func advance(delta_s: float) -> void:
	_time_s += delta_s
	var running: Array[Stomp] = []
	for stomp in _stomps:
		stomp.age_ms += delta_s * 1000.0
		if stomp.age_ms < _look.stomp_ms:
			running.append(stomp)
	_stomps = running
	queue_redraw()


func get_stomp_count() -> int:
	return _stomps.size()


func get_orb_count() -> int:
	return _orb_positions.size()


func get_wisp_count() -> int:
	return _wisp_positions.size()


func _add_stomp(center: Vector2, radius: float) -> void:
	var stomp := Stomp.new()
	stomp.center = center
	stomp.radius = radius
	_stomps.append(stomp)
	while _stomps.size() > _look.max_stomps:
		_stomps.pop_front()


func _draw() -> void:
	for stomp in _stomps:
		_draw_stomp(stomp)
	for index in _orb_positions.size():
		_draw_orb(_orb_positions[index], _orb_directions[index])
	for index in _wisp_positions.size():
		_draw_wisp(_wisp_positions[index], index)


## Ein Stoß des Koloss: Glut am Boden, ein Ring läuft bis zum Umkreis, Stoßlinien nach außen.
func _draw_stomp(stomp: Stomp) -> void:
	var share := stomp.age_ms / _look.stomp_ms
	var fade := 1.0 - share
	var reach := 1.0 - pow(1.0 - share, 3.0)
	var ground := _look.stomp_ground_color
	ground.a *= fade * _flash
	StartSpellFx.draw_glow(self, stomp.center, stomp.radius * (0.7 + 0.4 * reach), ground)
	var ring := _look.stomp_color
	ring.a *= fade * lerpf(0.4, 1.0, _flash)
	var radius := stomp.radius * (0.25 + 0.75 * reach)
	draw_arc(stomp.center, radius, 0.0, TAU, ARC_POINTS, ring, maxf(1.0, 6.0 * fade), true)
	var inner := ring
	inner.a *= 0.5
	draw_arc(stomp.center, radius * 0.6, 0.0, TAU, ARC_POINTS, inner, maxf(1.0, 3.0 * fade), true)
	for streak in _look.stomp_streak_count:
		var direction := Vector2.from_angle(TAU * streak / _look.stomp_streak_count + 0.3)
		var from := stomp.center + direction * radius
		draw_line(from, from + direction * stomp.radius * 0.25 * fade, ring, 2.0, true)


## Eine Glutkugel: heller Kern, Schein und eine Leuchtspur gegen die Flugrichtung.
func _draw_orb(at: Vector2, direction: Vector2) -> void:
	var glow := _look.orb_glow_color
	for step in ORB_TAIL_STEPS:
		var share := float(step) / ORB_TAIL_STEPS
		var color := glow
		color.a *= (1.0 - share) * 0.8
		var back := at - direction * _look.orb_tail_px * share
		var ahead := at - direction * _look.orb_tail_px * (share + 1.0 / ORB_TAIL_STEPS)
		draw_line(back, ahead, color, _look.orb_radius_px * 2.0 * (1.0 - share), true)
	var halo := glow
	halo.a *= _flash
	StartSpellFx.draw_glow(self, at, _look.orb_radius_px * 4.0, halo)
	draw_circle(at, _look.orb_radius_px, _look.orb_core_color, true, -1.0, true)


## Ein kleines Irrlicht der Lichterbrut: schwebt, pulsiert, mit hellem Kern und Schein.
func _draw_wisp(at: Vector2, index: int) -> void:
	var wave := sin(_time_s * _look.wisp_pulse_per_s * TAU + index * 1.7)
	var center := at + Vector2(0.0, wave * _look.wisp_bob_px)
	var radius := _look.wisp_radius_px * (1.0 + 0.15 * wave)
	var halo := _look.wisp_color
	halo.a *= 0.45 * lerpf(0.5, 1.0, _flash)
	StartSpellFx.draw_glow(self, center, radius * 3.5, halo)
	var tip := center + Vector2(0.0, -radius * 2.2)
	var flame := PackedVector2Array([tip])
	for step in WISP_POINTS + 1:
		var angle := -PI / 2.0 + 0.8 + (TAU - 1.6) * step / WISP_POINTS
		flame.append(center + Vector2.from_angle(angle) * radius)
	draw_colored_polygon(flame, _look.wisp_color)
	draw_circle(center, radius * 0.45, _look.orb_core_color, true, -1.0, true)
