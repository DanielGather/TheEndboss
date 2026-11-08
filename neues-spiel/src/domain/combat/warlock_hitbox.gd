class_name WarlockHitbox
extends RefCounted
## Reine Geometrie der Warlock-Hitboxen (`warlockHitbox.ts` in TheIdle, PRD_Boss_Warlock_Sprites
## Abschnitt 5 und 6): Kreis gegen Ellipse (Feuersäule) und die Wachstumskurve der Wellenlänge.
## Kein Node und keine Config, damit sie unabhängig testbar bleiben (Regel 5); Treffer sind reine
## Kreis-Mathematik, keine Godot-Physik (Regel 10). `lerp` der Referenz ist `lerpf`. Das gedrehte
## Rechteck steht in `ObbCollision`.

## Wie die Länge der Welle über die Zeit wächst (`growthCurve`).
enum GrowthCurve {
	## Gleichmäßig.
	LINEAR,
	## Schnell am Anfang, am Ende langsam (`1 - (1 - t)^2`).
	EASE_OUT,
}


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
