class_name RuneMineFormFx
extends Node2D
## Die Optik der Runenminen-Talente (PRD Talentbäume der Zauber 8, Etappe 13b), Kind des Bodens
## der `RuneMineView` und hinter ihren Zeichen (im Dungeon unter den Gegnern): Lockwellen, die vom
## Rand des Lockkreises zu jeder scharfen Mine laufen (Lockrune); die Zündschnur jeder Zeitbombe als
## Ring, der abbrennt, sich von Bernstein zu Rot färbt und immer schneller pocht, mit zähem Pech im
## Umkreis (Pechfalle); die Sprungspur springender Minen (Springmine, Bombardement); die Linie,
## die die kleinen Minen eines Rings verbindet (Glyphenkreis), und im Inneren eines bannenden Rings
## eine Bannfläche mit kreisendem Sechsstern (Glyphenbann). Werte aus dem `RuneMineLook`;
## „Blitzen verringern“ dämpft das Pochen und den Bann. Nur Anzeige.

## Ecken der Kreise (reine Zeichen-Auflösung).
const ARC_POINTS: int = 32

var _look: RuneMineLook = null
var _mines: Array[RuneMine] = []
var _picture: RuneMinePicture = RuneMinePicture.new()
var _arm_ms: float = 0.0
var _trails: Dictionary[RuneMine, PackedVector2Array] = {}
## Je Ring des Glyphenkreises die Orte seiner kleinen Minen.
var _rings: Dictionary[int, PackedVector2Array] = {}
var _flash: float = 1.0
var _time_s: float = 0.0


static func create(look: RuneMineLook) -> RuneMineFormFx:
	var fx := RuneMineFormFx.new()
	fx.name = "FormFx"
	fx._look = look
	fx.show_behind_parent = true
	return fx


## Zeigt die Talente an den Minen `mines` (scharf nach `arm_ms`); `picture` `null`: ohne Talente.
func show_form(
	mines: Array[RuneMine], picture: RuneMinePicture, arm_ms: float, flash: float
) -> void:
	_mines = mines
	_picture = picture if picture != null else RuneMinePicture.new()
	_arm_ms = arm_ms
	_flash = flash
	_track_trails()
	_rings.clear()
	for mine in mines:
		var ring_id := mine.talent_state.ring_id if mine.talent_state != null else 0
		if ring_id <= 0:
			continue
		var points: PackedVector2Array = _rings.get(ring_id, PackedVector2Array())
		points.append(mine.position)
		_rings[ring_id] = points
	queue_redraw()


func advance(delta_s: float) -> void:
	_time_s += delta_s
	if not _mines.is_empty() or not _picture.ban_centers.is_empty():
		queue_redraw()


## Wie viele Minen gerade eine Sprungspur ziehen.
func get_trail_count() -> int:
	return _trails.size()


## Wie viele Ringe des Glyphenkreises verbunden gezeigt werden.
func get_ring_count() -> int:
	var count := 0
	for points: PackedVector2Array in _rings.values():
		if points.size() >= 2:
			count += 1
	return count


## Wie viele Ringe gerade bannen.
func get_ban_count() -> int:
	return _picture.ban_centers.size()


## Wie viele Zeitbomben ihre Zündschnur zeigen.
func get_fuse_count() -> int:
	return _mines.size() if _picture.bomb_fuse_ms > 0.0 else 0


## Wie viele scharfe Minen Gegner locken.
func get_lure_count() -> int:
	if _picture.lure_radius_px <= 0.0:
		return 0
	return _mines.filter(func(mine: RuneMine) -> bool: return mine.is_armed(_arm_ms)).size()


## Wie weit die Zündschnur dieser Mine schon abgebrannt ist (0 bis 1; 0 ohne Zeitbombe).
func get_fuse_share(mine: RuneMine) -> float:
	if _picture.bomb_fuse_ms <= 0.0:
		return 0.0
	return clampf(mine.age_ms / _picture.bomb_fuse_ms, 0.0, 1.0)


## Springende Minen hinterlassen eine Spur; liegt eine still oder ist fort, vergeht ihre Spur.
func _track_trails() -> void:
	var kept: Dictionary[RuneMine, PackedVector2Array] = {}
	for mine in _mines:
		var is_leaping := (
			mine.talent_state != null and not mine.talent_state.leap_target_id.is_empty()
		)
		if not is_leaping:
			continue
		var trail: PackedVector2Array = _trails.get(mine, PackedVector2Array())
		if trail.is_empty() or not trail[0].is_equal_approx(mine.position):
			trail.insert(0, mine.position)
		while trail.size() > _look.leap_trail_points:
			trail.remove_at(trail.size() - 1)
		kept[mine] = trail
	_trails = kept


func _draw() -> void:
	for mine in _mines:
		if _picture.has_tar:
			_draw_tar(mine)
	for mine in _mines:
		if _picture.lure_radius_px > 0.0 and mine.is_armed(_arm_ms):
			_draw_lure(mine.position)
	for center in _picture.ban_centers:
		_draw_ban(center)
	for points: PackedVector2Array in _rings.values():
		_draw_ring(points)
	for trail: PackedVector2Array in _trails.values():
		_draw_trail(trail)
	if _picture.bomb_fuse_ms > 0.0:
		for mine in _mines:
			_draw_fuse(mine)


## Pechfalle: eine dunkle, gewellte Fläche im Umkreis der Bombe mit aufsteigenden Blasen.
func _draw_tar(mine: RuneMine) -> void:
	var outline := PackedVector2Array()
	var seed_turn := float(mine.get_instance_id() % 97)
	for corner in ARC_POINTS:
		var angle := TAU * corner / ARC_POINTS
		var wobble := sin(angle * 5.0 + seed_turn + _time_s * 0.8) * _look.tar_wobble_share
		outline.append(mine.position + Vector2.from_angle(angle) * mine.radius_px * (1.0 + wobble))
	draw_colored_polygon(outline, _look.tar_color)
	outline.append(outline[0])
	draw_polyline(outline, _look.tar_edge_color, 2.0, true)
	for bubble in _look.tar_bubble_count:
		var life := fposmod(_time_s * 0.6 + bubble / float(_look.tar_bubble_count), 1.0)
		var angle := seed_turn + bubble * 2.4
		var spot := mine.position + Vector2.from_angle(angle) * mine.radius_px * 0.6
		var color := _look.tar_edge_color
		color.a *= 1.0 - life
		draw_arc(spot, 2.0 + life * 4.0, 0.0, TAU, 12, color, 1.5, true)


## Lockrune: Wellen laufen vom Rand des Lockkreises zur Mine und werden dabei heller.
func _draw_lure(at: Vector2) -> void:
	var radius := _picture.lure_radius_px
	for wave in _look.lure_wave_count:
		var share := fposmod(
			_time_s * _look.lure_waves_per_s + float(wave) / _look.lure_wave_count, 1.0
		)
		var color := _look.lure_color
		# Am Rand kaum zu sehen, an der Mine hell: Viele Minen überdecken sich so nicht.
		color.a *= share * share
		var wave_radius := lerpf(radius, _look.glyph_radius_px * 1.2, share)
		draw_arc(at, wave_radius, 0.0, TAU, ARC_POINTS * 2, color, _look.lure_width_px, true)


## Glyphenbann: eine leuchtende Fläche mit einem kreisenden Sechsstern im Ring.
func _draw_ban(center: Vector2) -> void:
	var radius := _picture.ban_radius_px
	var fill := _look.ban_color
	fill.a *= lerpf(0.6, 1.0, _flash) * (0.85 + 0.15 * sin(_time_s * TAU))
	StartSpellFx.draw_glow(self, center, radius * 1.15, fill)
	var sigil := _look.ban_sigil_color
	sigil.a *= lerpf(0.6, 1.0, _flash)
	draw_arc(center, radius, 0.0, TAU, ARC_POINTS * 2, sigil, 2.0, true)
	var turn := _time_s * _look.ban_turns_per_s * TAU
	for triangle in 2:
		var corners := PackedVector2Array()
		for corner in 4:
			var angle := turn + PI * triangle / 3.0 + TAU * corner / 3.0
			corners.append(center + Vector2.from_angle(angle) * radius * 0.82)
		draw_polyline(corners, sigil, 1.6, true)


## Glyphenkreis: eine Linie durch die kleinen Minen eines Rings (um ihre Mitte geordnet).
func _draw_ring(points: PackedVector2Array) -> void:
	if points.size() < 2:
		return
	var center := Vector2.ZERO
	for point in points:
		center += point
	center /= points.size()
	var ordered := Array(points)
	ordered.sort_custom(
		func(a: Vector2, b: Vector2) -> bool: return (a - center).angle() < (b - center).angle()
	)
	var radius := 0.0
	for point: Vector2 in ordered:
		radius += point.distance_to(center)
	radius /= ordered.size()
	var faint := _look.glyph_ring_color
	faint.a *= 0.5
	draw_arc(center, radius, 0.0, TAU, ARC_POINTS * 2, faint, _look.glyph_ring_width_px, true)
	var line := PackedVector2Array(ordered)
	line.append(ordered[0])
	draw_polyline(line, _look.glyph_ring_color, _look.glyph_ring_width_px, true)


## Springmine: eine glühende Spur hinter der Mine, nach hinten schmal und blass.
func _draw_trail(trail: PackedVector2Array) -> void:
	for index in range(1, trail.size()):
		var share := 1.0 - float(index) / trail.size()
		var color := _look.leap_trail_color
		color.a *= share
		draw_line(trail[index - 1], trail[index], color, _look.leap_trail_width_px * share, true)
	if not trail.is_empty():
		StartSpellFx.draw_glow(self, trail[0], _look.glyph_radius_px * 1.6, _look.leap_trail_color)


## Zeitbombe: ein Ring, der abbrennt, sich zu Rot färbt und immer schneller pocht.
func _draw_fuse(mine: RuneMine) -> void:
	var share := get_fuse_share(mine)
	var color := _look.fuse_color.lerp(_look.fuse_end_color, share)
	var radius := _look.glyph_radius_px * _look.fuse_ring_scale
	var left := TAU * (1.0 - share)
	var start := -PI / 2.0
	var dim := color
	dim.a *= 0.25
	draw_arc(mine.position, radius, 0.0, TAU, ARC_POINTS, dim, _look.fuse_width_px * 0.5, true)
	if left > 0.01:
		draw_arc(
			mine.position, radius, start, start + left, ARC_POINTS, color, _look.fuse_width_px, true
		)
	var rate := lerpf(_look.tick_start_per_s, _look.tick_end_per_s, share)
	var beat := pow(maxf(0.0, sin(mine.age_ms / 1000.0 * rate * TAU)), 4.0)
	var pulse := color
	pulse.a *= beat * 0.6 * _flash
	if pulse.a > 0.0:
		StartSpellFx.draw_glow(self, mine.position, radius * 1.4, pulse)
