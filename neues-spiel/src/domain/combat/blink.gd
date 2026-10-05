class_name Blink
extends RefCounted
## Die Zielberechnung von Blink (`calculateBlinkTarget` in blink.behavior.ts in TheIdle, PRD_Blink
## Abschnitt 4 und 11): reine Rechnung ohne Szene und Zeit (Regel 5). Die Sprungweite steht in der
## `BlinkConfig`; die Fähigkeit mit Abklingzeit ist `BlinkAbility`.


## Wohin der Sprung geht: `from` plus Richtung mal Sprungweite, jede Achse auf die Grenzen geklemmt
## (wie die normale Bewegung der Spielfigur). Die Richtung kommt schon normalisiert herein
## (`PlayerMovement.normalize_movement_vector`), damit eine Diagonale nie weiter springt als
## geradeaus. `bounds` ist das Rechteck, in dem die Mitte der Figur liegen darf
## (`ArenaGeometry.get_walkable_rect`).
static func calculate_target(
	from: Vector2, normalized_direction: Vector2, bounds: Rect2, blink_config: BlinkConfig
) -> Vector2:
	var unclamped_target := from + normalized_direction * blink_config.distance
	return Vector2(
		clampf(unclamped_target.x, bounds.position.x, bounds.end.x),
		clampf(unclamped_target.y, bounds.position.y, bounds.end.y)
	)
