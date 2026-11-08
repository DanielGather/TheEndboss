class_name ObbCollision
extends RefCounted
## Kreis gegen gedrehtes Rechteck (`circleIntersectsObb` in warlockHitbox.ts in TheIdle): der
## gemeinsame Baustein für alles, was als Rechteck trifft (Laser im Dungeon, Strahlen und Wand des
## Warlock). Reine Kreis-Mathematik, keine Godot-Physik (Regel 10).


## Spielerkreis gegen gedrehtes Rechteck (PRD 5): den Mittelpunkt des Kreises in das lokale
## Koordinatensystem des Rechtecks bringen, den nächsten Punkt auf dem Rechteck bestimmen und den
## Abstand mit dem Radius des Kreises vergleichen. Eine Berührung zählt als Treffer.
static func circle_intersects_obb(circle: CircleHitbox, obb: ObbShape) -> bool:
	var offset_x := circle.center.x - obb.center.x
	var offset_y := circle.center.y - obb.center.y
	var cos_rotation := cos(-obb.rotation_rad)
	var sin_rotation := sin(-obb.rotation_rad)
	var local_x := offset_x * cos_rotation - offset_y * sin_rotation
	var local_y := offset_x * sin_rotation + offset_y * cos_rotation

	var closest_x := clampf(local_x, -obb.half_thickness_px, obb.half_thickness_px)
	var closest_y := clampf(local_y, -obb.half_length_px, obb.half_length_px)

	var gap_x := local_x - closest_x
	var gap_y := local_y - closest_y
	return gap_x * gap_x + gap_y * gap_y <= circle.radius * circle.radius
