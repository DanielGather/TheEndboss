class_name WarlockShapes
extends RefCounted
## Die Formen, gegen die beim Warlock getroffen wird, aus den Werten der Config gerechnet (`radius`
## in warlock.behavior.ts, `warlockPillarEllipse` und `warlockWaveObb` in warlock.visuals.ts in
## TheIdle): der Kreis des Boss, die Ellipse einer Feuersäule und das Rechteck der Welle. Eine
## Stelle für Kollision *und* Debug-Overlay, damit beide nie auseinanderlaufen. Reine Funktionen,
## die Configs kommen als Parameter (Abschnitt 4 in PATTERNS.md, wie `PlayerBody`).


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


## Die Hitbox einer Feuersäule an der Ringmitte `zone_position`: Halbachsen mal Skalierung mal
## Multiplikator, der Versatz nur mal Skalierung.
static func get_pillar_ellipse(zone_position: Vector2, visual: WarlockVisualConfig) -> EllipseShape:
	return EllipseShape.create(
		zone_position + visual.pillar_hitbox_offset_px * visual.pillar_scale,
		visual.pillar_hitbox_radius_x_px * visual.pillar_scale * visual.pillar_hitbox_multiplier,
		visual.pillar_hitbox_radius_y_px * visual.pillar_scale * visual.pillar_hitbox_multiplier
	)


## Das Rechteck der Welle: Mitte, Flugwinkel (plus Drehung der Optik) und die aktuelle Länge;
## halbe Dicke und halbe Länge je mit dem Padding der Hitbox.
static func get_wave_obb(
	wave_position: Vector2,
	travel_angle_rad: float,
	length_px: float,
	wave: WarlockWaveConfig,
	visual: WarlockVisualConfig
) -> ObbShape:
	return ObbShape.create(
		wave_position,
		travel_angle_rad + deg_to_rad(visual.wave_rotation_offset_deg),
		wave.thickness_px / 2.0 + wave.hitbox_padding_px,
		length_px / 2.0 + wave.hitbox_padding_px
	)
