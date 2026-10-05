class_name WarlockHitbox
extends RefCounted
## Reine Geometrie der Warlock-Hitboxen (`warlockHitbox.ts` in TheIdle, PRD_Boss_Warlock_Sprites
## Abschnitt 5 und 6): Kreis gegen gedrehtes Rechteck (Welle), Kreis gegen Ellipse (Feuersäule) und
## die Wachstumskurve der Wellenlänge. Kein Node und keine Config, damit sie unabhängig testbar
## bleiben (Regel 5); Treffer sind reine Kreis-Mathematik, keine Godot-Physik (Regel 10). `lerp` der
## Referenz ist `lerpf`.

## Wie die Länge der Welle über die Zeit wächst (`growthCurve`).
enum GrowthCurve {
	## Gleichmäßig.
	LINEAR,
	## Schnell am Anfang, am Ende langsam (`1 - (1 - t)^2`).
	EASE_OUT,
}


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


## Spielerkreis gegen Ellipse (PRD 6), vereinfacht über den normierten Abstand
## `(dx / (rx + r))^2 + (dy / (ry + r))^2 <= 1`: Der Radius des Kreises vergrößert beide Halbachsen.
static func circle_intersects_ellipse(circle: CircleHitbox, ellipse: EllipseShape) -> bool:
	var normalized_x := (circle.center.x - ellipse.center.x) / (ellipse.radius_x + circle.radius)
	var normalized_y := (circle.center.y - ellipse.center.y) / (ellipse.radius_y + circle.radius)
	return normalized_x * normalized_x + normalized_y * normalized_y <= 1.0


## Wendet die Wachstumskurve auf einen Fortschritt von 0 bis 1 an, bevor er in `lerpf` für die
## Länge der Welle eingeht (PRD 5). Werte außerhalb von 0 bis 1 werden begrenzt.
static func apply_growth_curve(fraction: float, curve: GrowthCurve) -> float:
	var clamped_fraction := clampf(fraction, 0.0, 1.0)
	if curve == GrowthCurve.EASE_OUT:
		return 1.0 - (1.0 - clamped_fraction) * (1.0 - clamped_fraction)
	return clamped_fraction
