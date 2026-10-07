class_name DeathknightBody
extends Node2D
## Der Körper des Deathknight: vorerst ein Kreis mit Rand (Platzhalter, bis er ein Sprite bekommt).
## Größe und Farben stehen in der `DeathknightConfig` (Regel 8), die sichtbare Größe ist unabhängig
## vom Kollisionskreis. Mit dem Hitbox-Ring (Action `debug_toggle`, nur im Debug-Build) zeigt er
## zusätzlich den Kollisionskreis. Die Mitte liegt im Ursprung der Szene; der Aufrufer setzt
## `position` auf die Körpermitte des Boss.

var _config: DeathknightConfig = null
var _is_hitbox_visible: bool = false


## Die Config, aus der Größe und Farben kommen. Darf vor und nach dem Einhängen gerufen werden.
func setup(config: DeathknightConfig) -> void:
	_config = config
	queue_redraw()


## Zeigt den Kollisionskreis über dem Körper.
func set_hitbox_visible(should_show: bool) -> void:
	_is_hitbox_visible = should_show
	queue_redraw()


func is_hitbox_visible() -> bool:
	return _is_hitbox_visible


func _draw() -> void:
	if _config == null:
		return
	draw_circle(Vector2.ZERO, _config.body_radius, _config.body_color)
	if _config.outline_width > 0.0:
		# Der Rand liegt innen am Kreis: Mitte der Linie eine halbe Breite vom Rand entfernt.
		var outline_radius := maxf(_config.body_radius - _config.outline_width / 2.0, 0.0)
		draw_arc(
			Vector2.ZERO, outline_radius, 0.0, TAU, 64, _config.outline_color, _config.outline_width
		)
	if _is_hitbox_visible:
		draw_arc(
			Vector2.ZERO,
			_config.hitbox_radius,
			0.0,
			TAU,
			64,
			_config.debug_hitbox_color,
			_config.debug_line_width
		)
