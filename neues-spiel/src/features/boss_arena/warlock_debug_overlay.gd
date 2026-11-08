class_name WarlockDebugOverlay
extends Node2D
## Das Debug-Overlay des Boss (`drawWarlockDebugHitboxes`, `drawObbOutline` und `drawEllipseOutline`
## in warlock.visuals.ts in TheIdle, PRD_Boss_Warlock_Sprites Abschnitt 7): alle Hitboxen als
## Umrisse in Arena-Koordinaten: der Kreis des Boss (grün), der Figur (türkis) und jedes Geschosses
## (gelb), das Rechteck jeder Welle (violett) und die Ellipse jeder Säule in Warnung (gelb) oder
## Schaden (rot). Das Ausklingen hat keine Hitbox und keinen Umriss. Farben und Linienbreite stehen
## in der `WarlockVisualConfig`, der Radius des Geschosses in der `WarlockBoltConfig`. Es ist ein
## Kind der Wurzel des Boss, die im Ursprung der Arena sitzt; zu sehen ist es nur, wenn der Boss es
## einschaltet (Action `debug_toggle`, nur im Debug-Build).
##
## Die Formen kommen aus derselben Quelle wie die Kollision (`WarlockShapes`, die Fähigkeiten),
## damit Bild und Treffer nie auseinanderlaufen. `build_outlines` ist das Modell (testbar), `_draw`
## zeichnet es nur.

## Wie fein ein Kreis oder eine Ellipse gezeichnet wird (Zahl der Ecken; reine Zeichen-Auflösung).
const POINTS_PER_CIRCLE: int = 48

var _visual: WarlockVisualConfig = null
var _bolt_hit_radius: float = 0.0
var _orb_hit_radius: float = 0.0
var _boss: WarlockBossState = null
var _player: CircleHitbox = null
var _arena_size: Vector2 = Vector2.ZERO


## Die Ecken eines gedrehten Rechtecks in Arena-Koordinaten, in der Reihenfolge der Referenz:
## lokal (-Dicke, -Länge), (Dicke, -Länge), (Dicke, Länge), (-Dicke, Länge), um die Mitte gedreht.
static func get_obb_corners(box: ObbShape) -> PackedVector2Array:
	var local_corners: Array[Vector2] = [
		Vector2(-box.half_thickness_px, -box.half_length_px),
		Vector2(box.half_thickness_px, -box.half_length_px),
		Vector2(box.half_thickness_px, box.half_length_px),
		Vector2(-box.half_thickness_px, box.half_length_px),
	]
	var corners := PackedVector2Array()
	for local_corner in local_corners:
		corners.append(box.center + local_corner.rotated(box.rotation_rad))
	return corners


## Punkte rund um eine Ellipse, beginnend rechts von der Mitte, in Richtung zunehmender y.
static func get_ellipse_points(ellipse: EllipseShape, point_count: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	for point_index in point_count:
		var angle := TAU * point_index / point_count
		points.append(
			ellipse.center + Vector2(ellipse.radius_x * cos(angle), ellipse.radius_y * sin(angle))
		)
	return points


## Gibt dem Overlay die Config und die Trefferradien von Geschoss und Arkankugel. Wird vor dem
## Einhängen oder danach gerufen; gezeichnet wird erst, wenn `show_shapes` einen Boss nennt.
func setup(
	visual: WarlockVisualConfig, bolt_hit_radius: float, orb_hit_radius: float = 0.0
) -> void:
	_visual = visual
	_bolt_hit_radius = bolt_hit_radius
	_orb_hit_radius = orb_hit_radius
	queue_redraw()


## Zeigt die Hitboxen dieses Boss und dieser Figur (jeden Frame gerufen, solange das Overlay an
## ist).
func show_shapes(
	boss: WarlockBossState, player_hitbox: CircleHitbox, arena_size: Vector2 = Vector2.ZERO
) -> void:
	_boss = boss
	_player = player_hitbox
	_arena_size = arena_size
	queue_redraw()


## Die Breite der Linien in Arena-Einheiten.
func get_line_width() -> float:
	return _visual.debug_line_width_px


## Das Modell des Overlays: Boss, Figur, Geschosse, Wellen, Säulen in Warnung oder Schaden, in
## dieser Reihenfolge. Ohne Boss gibt es nichts.
func build_outlines() -> Array[DebugOutline]:
	var outlines: Array[DebugOutline] = []
	if _boss == null:
		return outlines

	var boss_hitbox := _boss.get_hitbox()
	outlines.append(
		_circle_outline(boss_hitbox.center, boss_hitbox.radius, _visual.debug_boss_color)
	)
	outlines.append(_circle_outline(_player.center, _player.radius, _visual.debug_player_color))
	for orb in _boss.get_orb_ability().get_orbs():
		outlines.append(
			_circle_outline(orb.position, _orb_hit_radius, _visual.debug_projectile_color)
		)
	for bolt in _boss.get_bolt_ability().get_bolts():
		outlines.append(
			_circle_outline(bolt.position, _bolt_hit_radius, _visual.debug_projectile_color)
		)
	outlines.append_array(_build_wall_outlines())
	outlines.append_array(_build_beam_outlines())
	var wave_ability := _boss.get_wave_ability()
	for wave in wave_ability.get_waves():
		var corners := get_obb_corners(wave_ability.get_box_of(wave))
		outlines.append(DebugOutline.create(corners, _visual.debug_wave_color))
	var pillar_ability := _boss.get_pillar_ability()
	for zone in pillar_ability.get_zones():
		var is_active := zone.state == HazardZone.State.ACTIVE
		var color := (
			_visual.debug_pillar_damage_color if is_active else _visual.debug_pillar_warning_color
		)
		var points := get_ellipse_points(pillar_ability.get_ellipse_of(zone), POINTS_PER_CIRCLE)
		outlines.append(DebugOutline.create(points, color))
	return outlines


## Die Feuerwand: ihr Rechteck jetzt und der überstrichene Bereich des letzten Schritts, solange sie
## fährt.
func _build_wall_outlines() -> Array[DebugOutline]:
	var outlines: Array[DebugOutline] = []
	var wall := _boss.get_sweep_wall_ability()
	var wall_box := wall.get_wall_box(_arena_size)
	if wall_box == null:
		return outlines
	outlines.append(DebugOutline.create(get_obb_corners(wall_box), _visual.debug_wall_color))
	outlines.append(
		DebugOutline.create(get_obb_corners(wall.get_swept_box()), _visual.debug_swept_color)
	)
	return outlines


## Das Strahlenkreuz: die Rechtecke aller Strahlen und der innere Schutzradius um den Warlock,
## solange die Strahlen drehen oder verblassen.
func _build_beam_outlines() -> Array[DebugOutline]:
	var outlines: Array[DebugOutline] = []
	var beams := _boss.get_rotating_beams_ability()
	if beams.get_state() != RotatingBeamsAbility.State.ACTIVE:
		return outlines
	var origin := _boss.get_position()
	for box in beams.get_beam_boxes(origin, _arena_size):
		outlines.append(DebugOutline.create(get_obb_corners(box), _visual.debug_beam_color))
	outlines.append(
		_circle_outline(origin, beams.get_inner_safe_radius(), _visual.debug_safe_radius_color)
	)
	return outlines


func _draw() -> void:
	if _visual == null:
		return
	for outline in build_outlines():
		var closed_line := outline.points.duplicate()
		closed_line.append(outline.points[0])
		draw_polyline(closed_line, outline.color, _visual.debug_line_width_px)


func _circle_outline(center: Vector2, radius: float, color: Color) -> DebugOutline:
	return DebugOutline.create(
		get_ellipse_points(EllipseShape.create(center, radius, radius), POINTS_PER_CIRCLE), color
	)
