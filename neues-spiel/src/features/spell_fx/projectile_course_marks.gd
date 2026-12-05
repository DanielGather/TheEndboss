class_name ProjectileCourseMarks
extends Node2D
## Was die Geschoss-Runen an einem fliegenden Geschoss zeigen (PRD Kettenblitz/Pulsschlag 7, Etappe
## 10), im Dungeon und im Boss-Kampf gleich (Kind von `FireballProjectile`): Prallt es ab (weniger
## übrige Abpraller als im Bild davor), sprüht am Abprallpunkt ein Funke auseinander und blitzt kurz
## auf; lenkt es zum Ziel (Zielsuche), zieht es einen Schweif aus seinen letzten Positionen hinter
## sich her, der die Kurve zeigt und spitz ausläuft; zieht es Gegner heran (Sog, PRD Zauber,
## Auslöser, Runenwörter 4.10, Etappe 5), kreisen Wirbelbögen am Umkreis des Sogs, die sich spiralig
## zum Geschoss ziehen. Liegt in Bildschirm-Koordinaten (`top_level`),
## damit sich Funke und Schweif nicht mit dem Geschoss drehen; hinter dem Geschoss gezeichnet. Nur
## Darstellung, kein Zufall: Die Richtungen der Funken folgen aus der Lage.

var _look: ProjectileCourseLook = null
var _spark_color: Color = Color.WHITE
var _trail_head_color: Color = Color.WHITE
var _trail_tail_color: Color = Color.WHITE
var _flash_factor: float = 1.0
var _shows_trail: bool = false
## Die Punkte des Schweifs, ältester zuerst, und die Spitze am Geschoss.
var _trail: PackedVector2Array = []
var _head: Vector2 = Vector2.ZERO
var _traveled_at_last_point: float = 0.0
var _bounces_before: int = 0
var _spark_at: Vector2 = Vector2.ZERO
var _spark_angle: float = 0.0
var _spark_age_ms: float = -1.0
## Umkreis des Sogs (0 = kein Wirbel) und Zeit für seine Drehung.
var _vortex_radius: float = 0.0
var _time_s: float = 0.0


## Merkmale für dieses Geschoss, oder `null`, wenn es weder abprallen noch lenken kann oder kein
## Aussehen da ist. `colors`: Funke, Schweif am Geschoss, Schweif am Ende.
static func create_for(
	flight: FireballFlight, look: ProjectileCourseLook, colors: Array[Color]
) -> ProjectileCourseMarks:
	var has_vortex := (
		look != null
		and flight.rune_course != null
		and flight.rune_course.has_pull()
		and look.vortex_arc_count > 0
	)
	if (
		look == null
		or (flight.bounces_remaining <= 0 and flight.seek_turn_deg_per_s <= 0.0 and not has_vortex)
	):
		return null
	var marks := ProjectileCourseMarks.new()
	marks.name = "CourseMarks"
	marks._look = look
	marks._spark_color = colors[0]
	marks._trail_head_color = colors[1]
	marks._trail_tail_color = colors[2]
	marks._flash_factor = (
		look.reduced_flash_factor if InterfaceService.is_flashing_reduced() else 1.0
	)
	marks._shows_trail = flight.seek_turn_deg_per_s > 0.0
	marks._bounces_before = flight.bounces_remaining
	if has_vortex:
		marks._vortex_radius = flight.rune_course.pull_radius_px
	marks._traveled_at_last_point = flight.traveled_px
	marks.top_level = true
	marks.show_behind_parent = true
	marks.material = FireballEffectView.additive_material()
	return marks


## Ein Bild des Geschosses: `at` ist seine Lage in Bildschirm-Koordinaten.
func record(flight: FireballFlight, at: Vector2) -> void:
	if flight.bounces_remaining < _bounces_before:
		_spark_at = at
		_spark_angle = flight.velocity.angle()
		_spark_age_ms = 0.0
	_bounces_before = flight.bounces_remaining
	_head = at
	if _shows_trail:
		if _trail.is_empty():
			_trail.append(at)
		if flight.traveled_px - _traveled_at_last_point >= _look.trail_spacing_px:
			_traveled_at_last_point = flight.traveled_px
			_trail.append(at)
			while _trail.size() > _look.trail_point_count:
				_trail.remove_at(0)
	queue_redraw()


## Ist gerade ein Funke zu sehen?
func is_sparking() -> bool:
	return _spark_age_ms >= 0.0 and _spark_age_ms < _look.spark_duration_ms


func get_spark_position() -> Vector2:
	return _spark_at


## Wie viele Punkte der Schweif gerade hat (ohne die Spitze).
func get_trail_point_count() -> int:
	return _trail.size()


## Zeigt es den Wirbel des Sogs?
func has_vortex() -> bool:
	return _vortex_radius > 0.0


func _process(delta: float) -> void:
	_time_s += delta
	if has_vortex():
		queue_redraw()
	if _spark_age_ms < 0.0:
		return
	_spark_age_ms += delta * 1000.0
	if _spark_age_ms >= _look.spark_duration_ms:
		_spark_age_ms = -1.0
	queue_redraw()


func _draw() -> void:
	_draw_vortex()
	_draw_trail()
	if is_sparking():
		_draw_spark()


## Der Wirbel: Bögen beginnen am Umkreis des Sogs und laufen spiralig nach innen, das Ganze dreht
## sich.
func _draw_vortex() -> void:
	if not has_vortex():
		return
	var color := _look.vortex_color
	var turn := _time_s * _look.vortex_turns_per_s * TAU
	var steps := 10
	for arc in _look.vortex_arc_count:
		var start := turn + TAU * arc / _look.vortex_arc_count
		var points := PackedVector2Array()
		for step in steps + 1:
			var share := float(step) / steps
			var radius := _vortex_radius * (1.0 - 0.65 * share)
			points.append(_head + Vector2.from_angle(start + share * 1.8) * radius)
		for index in steps:
			var share := float(index + 1) / steps
			color.a = _look.vortex_alpha * share
			draw_line(
				points[index], points[index + 1], color, _look.vortex_width_px * (0.5 + share), true
			)


## Der Schweif: Stück für Stück vom Ende zur Spitze breiter und deckender.
func _draw_trail() -> void:
	if not _shows_trail or _trail.is_empty():
		return
	var points := _trail.duplicate()
	points.append(_head)
	var segments := points.size() - 1
	for index in segments:
		var share := float(index + 1) / segments
		var color := _trail_tail_color.lerp(_trail_head_color, share)
		color.a *= _look.trail_alpha * share
		var width := maxf(1.0, _look.trail_width_px * share)
		draw_line(points[index], points[index + 1], color, width, true)


## Der Funke: Striche fliegen vom Abprallpunkt auseinander, werden länger und blasser; dazu ein
## kurzes Aufblitzen.
func _draw_spark() -> void:
	var share := _spark_age_ms / _look.spark_duration_ms
	var fade := 1.0 - share
	if _look.spark_flash_radius_px > 0.0:
		var flash := _spark_color
		flash.a = _look.spark_flash_alpha * _flash_factor * fade * fade
		StartSpellFx.draw_glow(self, _spark_at, _look.spark_flash_radius_px * (0.6 + share), flash)
	var color := _spark_color
	color.a *= fade
	for index in _look.spark_count:
		var angle := _spark_angle + TAU * index / _look.spark_count
		var direction := Vector2.from_angle(angle)
		var inner := _look.spark_length_px * share * 0.4
		var outer := _look.spark_length_px * (0.35 + 0.65 * share)
		draw_line(
			_spark_at + direction * inner,
			_spark_at + direction * outer,
			color,
			maxf(1.0, _look.spark_width_px * fade),
			true
		)
