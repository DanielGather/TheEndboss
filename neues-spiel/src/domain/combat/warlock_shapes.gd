class_name WarlockShapes
extends RefCounted
## Die Form des Boss, gegen die getroffen wird, aus den Werten der Config gerechnet (`radius` in
## warlock.behavior.ts in TheIdle): der Kreis des Boss. Eine Stelle für Kollision *und*
## Debug-Overlay, damit beide nie auseinanderlaufen. Reine Funktionen, die Configs kommen als
## Parameter (Abschnitt 4 in PATTERNS.md, wie `PlayerBody`).


## Der Radius des Boss: Hitbox-Radius mal Skalierung. Er gilt für Bewegung, Kontaktschaden und
## Treffer des Feuerballs.
static func get_boss_radius(visual: WarlockVisualConfig) -> float:
	return visual.hitbox_radius_px * visual.scale


## Der Kollisionskreis des Boss an dieser Position (Körpermitte): Radius mal Skalierung, um den
## Versatz der Config verschoben. Der Versatz ist in der Referenz ein Wert, den niemand liest (nur
## `radiusPx` zählt); hier wirkt er, bei dem Wert 0 ändert sich nichts.
static func get_boss_hitbox(position: Vector2, visual: WarlockVisualConfig) -> CircleHitbox:
	return CircleHitbox.create(
		position + visual.hitbox_offset_px * visual.scale, get_boss_radius(visual)
	)
