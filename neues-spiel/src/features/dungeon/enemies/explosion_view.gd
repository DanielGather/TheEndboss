class_name ExplosionView
extends Node2D
## Die Ansicht einer Todes-Explosion (`DeathExplosion`): Während der Vorwarnung ein Kreis im
## Radius der Explosion mit Rand, der sich von innen füllt (je voller, desto näher die Explosion),
## danach ein heller Blitz, der verblasst. Was zu sehen ist, entscheidet die Domain; die Ansicht
## liest es in `sync` und zeichnet nur (Regel 5). Farbe, Deckkraft und Breiten stehen im
## `DeathExplosionEffect` des Affixes.

## Die Explosion der Domain.
var explosion: DeathExplosion = null


func setup(shown_explosion: DeathExplosion) -> void:
	explosion = shown_explosion
	sync()


## Liest den Zustand der Explosion und zeichnet neu.
func sync() -> void:
	position = explosion.position
	queue_redraw()


func _draw() -> void:
	var effect := explosion.effect
	var color := explosion.color
	if explosion.has_exploded():
		draw_circle(
			Vector2.ZERO,
			effect.radius_px,
			Color(color, effect.flash_alpha * explosion.get_flash_remaining())
		)
		return
	var progress := explosion.get_telegraph_progress()
	draw_circle(
		Vector2.ZERO,
		effect.radius_px * progress,
		Color(color, effect.warning_fill_alpha * progress)
	)
	draw_arc(
		Vector2.ZERO,
		effect.radius_px,
		0.0,
		TAU,
		effect.arc_points,
		Color(color, effect.warning_outline_alpha),
		effect.outline_width_px,
		true
	)
