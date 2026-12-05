class_name VocationEmblem
extends Control
## Das gezeichnete Zeichen einer Berufung (PRD Berufungen und Passivbaum 4.5, Etappe 4): ein
## Schein in der Akzentfarbe, darin Flamme (Pyromant), Blitz (Sturmrufer), Blutstropfen
## (Blutmagier), Eiskristall (Frostweber), Runenstein (Runenmeister) oder Seelenlicht (Seelenrufer)
## in Akzent- und Zweitfarbe. Hat die Berufung ein `portrait`, steht dieses Bild
## da. Reine Anzeige.

const FLAME_POINTS: int = 24

var _vocation: VocationDef = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_vocation(vocation: VocationDef) -> void:
	_vocation = vocation
	queue_redraw()


func _draw() -> void:
	if _vocation == null:
		return
	var center := size / 2.0
	var radius := minf(size.x, size.y) / 2.0
	var accent := _vocation.accent_color
	for ring in 4:
		var ring_alpha := 0.07 * (4 - ring)
		draw_circle(center, radius * (1.0 - ring * 0.12), Color(accent, ring_alpha))
	draw_arc(center, radius * 0.92, 0.0, TAU, 64, Color(accent, 0.8), 2.0, true)
	if _vocation.portrait != null:
		var inner := Rect2(center - Vector2.ONE * radius * 0.8, Vector2.ONE * radius * 1.6)
		draw_texture_rect(_vocation.portrait, inner, false)
		return
	match _vocation.emblem:
		VocationDef.Emblem.FLAME:
			_draw_flame(center, radius * 0.62)
		VocationDef.Emblem.STORM:
			_draw_bolt(center, radius * 0.62)
		VocationDef.Emblem.BLOOD:
			_draw_drop(center, radius * 0.58)
		VocationDef.Emblem.FROST:
			_draw_crystal(center, radius * 0.6)
		VocationDef.Emblem.RUNE:
			_draw_rune(center, radius * 0.6)
		VocationDef.Emblem.SOUL:
			_draw_wisp(center, radius * 0.58)


## Eine Flamme aus drei Zungen: außen Akzent, innen die Zweitfarbe.
func _draw_flame(center: Vector2, height: float) -> void:
	var base := center + Vector2(0.0, height * 0.55)
	draw_colored_polygon(
		_tongue(base + Vector2(-height * 0.34, 0.0), height * 0.85, height * 0.22, -0.25),
		_vocation.accent_color
	)
	draw_colored_polygon(
		_tongue(base + Vector2(height * 0.34, 0.0), height * 0.95, height * 0.22, 0.2),
		_vocation.accent_color
	)
	draw_colored_polygon(_tongue(base, height * 1.5, height * 0.42, 0.12), _vocation.accent_color)
	draw_colored_polygon(
		_tongue(base + Vector2(0.0, -height * 0.02), height * 0.8, height * 0.24, -0.1),
		_vocation.glow_color
	)


## Eine Flammenzunge: unten rund, nach oben spitz, die Spitze um `lean` (Anteil der Höhe) geneigt.
func _tongue(base: Vector2, height: float, width: float, lean: float) -> PackedVector2Array:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for index in FLAME_POINTS + 1:
		var share := float(index) / FLAME_POINTS
		var half_width := width * pow(cos(PI * 0.5 * share), 0.8)
		var shift := lean * height * share * share
		left.append(base + Vector2(-half_width + shift, -share * height))
		right.append(base + Vector2(half_width + shift, -share * height))
	var points := PackedVector2Array()
	for index in range(FLAME_POINTS, -1, -1):
		points.append(left[index])
	for index in range(1, 12):
		var angle := PI - PI * index / 12.0
		points.append(base + Vector2(cos(angle), sin(angle)) * width)
	for index in FLAME_POINTS + 1:
		points.append(right[index])
	return points


## Ein Blitz: die Zweitfarbe mit Rand in der Akzentfarbe.
func _draw_bolt(center: Vector2, height: float) -> void:
	var shape: Array[Vector2] = [
		Vector2(0.15, -1.0),
		Vector2(-0.55, 0.12),
		Vector2(-0.05, 0.12),
		Vector2(-0.25, 1.0),
		Vector2(0.55, -0.2),
		Vector2(0.05, -0.2),
		Vector2(0.35, -1.0),
	]
	var points := PackedVector2Array()
	for corner in shape:
		points.append(center + corner * height)
	draw_colored_polygon(points, _vocation.glow_color)
	points.append(points[0])
	draw_polyline(points, _vocation.accent_color, 3.0, true)


## Ein Blutstropfen: Akzent, oben links ein Glanz in der Zweitfarbe.
func _draw_drop(center: Vector2, height: float) -> void:
	var points := PackedVector2Array()
	var body_center := center + Vector2(0.0, height * 0.35)
	var body_radius := height * 0.62
	points.append(center + Vector2(0.0, -height))
	for index in 21:
		var angle := lerpf(-PI * 0.2, PI * 1.2, index / 20.0)
		points.append(body_center + Vector2(cos(angle), sin(angle)) * body_radius)
	draw_colored_polygon(points, _vocation.accent_color)
	draw_circle(
		body_center + Vector2(-0.28, -0.18) * body_radius,
		body_radius * 0.16,
		Color(_vocation.glow_color, 0.85)
	)


## Ein Eiskristall: sechs Arme mit je zwei Zweigen in der Zweitfarbe, die Mitte in der Akzentfarbe.
func _draw_crystal(center: Vector2, length: float) -> void:
	for arm in 6:
		var direction := Vector2.from_angle(TAU * arm / 6.0 - PI / 2.0)
		var tip := center + direction * length
		draw_line(center, tip, _vocation.glow_color, 3.0, true)
		for share: float in [0.45, 0.7]:
			var fork := center + direction * length * share
			for side: float in [-1.0, 1.0]:
				var branch := direction.rotated(side * PI / 3.0) * length * 0.26
				draw_line(fork, fork + branch, _vocation.glow_color, 2.0, true)
	draw_circle(center, length * 0.18, _vocation.accent_color)


## Ein Runenstein: eine Raute in der Akzentfarbe, darin ein Runenzeichen in der Zweitfarbe.
func _draw_rune(center: Vector2, height: float) -> void:
	var stone := PackedVector2Array(
		[
			center + Vector2(0.0, -height),
			center + Vector2(height * 0.7, 0.0),
			center + Vector2(0.0, height),
			center + Vector2(-height * 0.7, 0.0),
		]
	)
	draw_colored_polygon(stone, Color(_vocation.accent_color, 0.85))
	var mark := PackedVector2Array(
		[
			center + Vector2(-0.18, 0.55) * height,
			center + Vector2(-0.18, -0.55) * height,
			center + Vector2(0.22, -0.2) * height,
			center + Vector2(-0.18, 0.12) * height,
			center + Vector2(0.24, 0.5) * height,
		]
	)
	draw_polyline(mark, _vocation.glow_color, 3.0, true)


## Ein Seelenlicht: ein runder Kopf mit wehendem Schweif in der Akzentfarbe, innen ein Kern in der
## Zweitfarbe.
func _draw_wisp(center: Vector2, height: float) -> void:
	var head := center + Vector2(0.0, -height * 0.3)
	var head_radius := height * 0.45
	var points := PackedVector2Array()
	for index in 17:
		var angle := lerpf(PI, TAU, index / 16.0)
		points.append(head + Vector2(cos(angle), sin(angle)) * head_radius)
	points.append(head + Vector2(head_radius * 0.6, head_radius * 1.4))
	points.append(head + Vector2(head_radius * 0.1, head_radius * 1.0))
	points.append(head + Vector2(-head_radius * 0.2, head_radius * 2.0))
	points.append(head + Vector2(-head_radius * 0.5, head_radius * 1.1))
	draw_colored_polygon(points, _vocation.accent_color)
	draw_circle(head + Vector2(0.0, head_radius * 0.15), head_radius * 0.42, _vocation.glow_color)
