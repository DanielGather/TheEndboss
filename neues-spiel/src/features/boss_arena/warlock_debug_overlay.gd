class_name WarlockDebugOverlay
extends Node2D
## Das Debug-Overlay des Boss (`drawWarlockDebugHitboxes` und `drawObbOutline` in warlock.visuals.ts
## in TheIdle, PRD_Boss_Warlock_Sprites Abschnitt 7, dazu PRD Warlock-Mechaniken Abschnitt 9): alle
## Hitboxen als Umrisse in Arena-Koordinaten: der Kreis des Boss (grün), der Figur (türkis) und
## jeder Arkankugel (gelb), das Rechteck der Feuerwand und ihr überstrichener Bereich, die Rechtecke
## der Strahlen des Strahlenkreuzes und der innere Schutzradius um den Warlock. Farben und
## Linienbreite stehen in der `WarlockVisualConfig`, der Radius der Kugel in der
## `WarlockArcaneOrbConfig`. Es ist ein Kind der Wurzel des Boss, die im Ursprung der Arena sitzt;
## zu sehen ist es nur, wenn der Boss es einschaltet (Action `debug_toggle`, nur im Debug-Build).
##
## Die Formen kommen aus derselben Quelle wie die Kollision (`WarlockShapes`, die Angriffe), damit
## Bild und Treffer nie auseinanderlaufen. `build_outlines` ist das Modell (testbar), `_draw`
## zeichnet es nur.

## Wie fein ein Kreis gezeichnet wird (Zahl der Ecken; reine Zeichen-Auflösung).
const POINTS_PER_CIRCLE: int = 48

var _visual: WarlockVisualConfig = null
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


## Punkte rund um einen Kreis, beginnend rechts von der Mitte, in Richtung zunehmender y.
static func get_circle_points(
	center: Vector2, radius: float, point_count: int
) -> PackedVector2Array:
	var points := PackedVector2Array()
	for point_index in point_count:
		var angle := TAU * point_index / point_count
		points.append(center + Vector2(radius * cos(angle), radius * sin(angle)))
	return points


## Gibt dem Overlay die Config und den Trefferradius der Arkankugel. Wird vor dem Einhängen oder
## danach gerufen; gezeichnet wird erst, wenn `show_shapes` einen Boss nennt.
func setup(visual: WarlockVisualConfig, orb_hit_radius: float) -> void:
	_visual = visual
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


## Das Modell des Overlays: Boss, Figur, Arkankugeln, Feuerwand, Strahlenkreuz, in dieser
## Reihenfolge. Ohne Boss gibt es nichts.
func build_outlines() -> Array[DebugOutline]:
	var outlines: Array[DebugOutline] = []
	if _boss == null:
		return outlines

	var boss_hitbox := _boss.get_hitbox()
	outlines.append(
		_circle_outline(boss_hitbox.center, boss_hitbox.radius, _visual.debug_boss_color)
	)
	outlines.append(_circle_outline(_player.center, _player.radius, _visual.debug_player_color))
	for orb in _boss.get_attacks().orbs.get_orbs():
		outlines.append(_circle_outline(orb.position, _orb_hit_radius, _visual.debug_orb_color))
	outlines.append_array(_build_wall_outlines())
	outlines.append_array(_build_beam_outlines())
	return outlines


## Die Feuerwände: ihr Rechteck jetzt und der überstrichene Bereich des letzten Schritts, solange
## sie fahren (in der Wut sind es zwei).
func _build_wall_outlines() -> Array[DebugOutline]:
	var outlines: Array[DebugOutline] = []
	var walls: Array[SweepWallAbility] = [_boss.get_attacks().wall, _boss.get_attacks().wall_second]
	for wall in walls:
		var wall_box: ObbShape = wall.get_wall_box(_arena_size)
		if wall_box == null:
			continue
		outlines.append(DebugOutline.create(get_obb_corners(wall_box), _visual.debug_wall_color))
		outlines.append(
			DebugOutline.create(get_obb_corners(wall.get_swept_box()), _visual.debug_swept_color)
		)
	return outlines


## Das Strahlenkreuz: die Rechtecke aller Strahlen und der innere Schutzradius um den Warlock,
## solange die Strahlen drehen oder verblassen.
func _build_beam_outlines() -> Array[DebugOutline]:
	var outlines: Array[DebugOutline] = []
	var beams := _boss.get_attacks().beams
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
	return DebugOutline.create(get_circle_points(center, radius, POINTS_PER_CIRCLE), color)
