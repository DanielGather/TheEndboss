class_name Aim
extends RefCounted
## Die Schussrichtung (aim.utils.ts in TheIdle): eine Stelle für Boss-Kampf und Dungeon, damit beide
## nie auseinanderlaufen, gleiches Prinzip wie `Cooldown`.
##
## Warum die Richtung von der STABSPITZE aus gerechnet wird: Der Feuerball startet an der Stabspitze
## (Mündungspunkt), die seitlich vom Körpermittelpunkt sitzt (bei Skalierung 3 rund 72 Einheiten).
## Würde man den Winkel von der Körpermitte zum Ziel nehmen, flöge der Feuerball PARALLEL zur
## Ziellinie und liefe bis zu 72 Einheiten am Ziel vorbei (am stärksten bei Zielen genau über oder
## unter der Figur).


## Winkel (Bogenmaß) von `from` nach `to` (rechts 0, unten +90 Grad, oben -90 Grad, wie die y-Achse
## der Arena). Liegt das Ziel exakt auf dem Start, geht der Schuss wie bisher nach oben.
static func angle_between(from: Vector2, to: Vector2) -> float:
	var offset := to - from
	if offset.x == 0.0 and offset.y == 0.0:
		return -PI / 2.0
	return atan2(offset.y, offset.x)


## Flugwinkel (Bogenmaß) für ein Projektil, das an `muzzle` startet und `target` treffen soll. Liegt
## das Ziel höchstens so weit von der Stabspitze entfernt wie die Stabspitze vom Körpermittelpunkt
## (Gleichstand = Ziel genau auf der Körpermitte), wäre die Richtung von der Spitze aus instabil und
## könnte rückwärts durch die Figur zeigen; dann gilt die Richtung von der Körpermitte (das frühere
## Verhalten).
static func launch_angle_rad(body_center: Vector2, muzzle: Vector2, target: Vector2) -> float:
	var muzzle_to_target := muzzle.distance_to(target)
	var body_to_muzzle := body_center.distance_to(muzzle)
	if muzzle_to_target <= body_to_muzzle:
		return angle_between(body_center, target)

	return angle_between(muzzle, target)
