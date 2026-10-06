class_name EnemyArrowView
extends Node2D
## Die Ansicht eines Pfeils (`acquireArrowSprite` und `updateArrows` in EnemyController.ts und
## arrowProjectile.visuals.ts in TheIdle): der Ausschnitt `arrow_source_rect` aus dem Bild des
## Schützen, um seine Mitte gedreht in Flugrichtung (plus `arrow_rotation_offset_deg`), vergrößert
## um `arrow_scale`. Flug und Treffer entscheidet `EnemyArrow`; die Ansicht folgt nur. Der
## Trefferkreis des Debugs hängt an der Wurzel und bleibt deshalb unabhängig von der Bildgröße.

## Der Pfeil der Domain.
var arrow: EnemyArrow = null

var _dungeon_config: DungeonConfig = null
var _is_debug_visible: bool = false

@onready var _sprite: Sprite2D = %Sprite


func setup(shown_arrow: EnemyArrow, dungeon_config: DungeonConfig) -> void:
	arrow = shown_arrow
	_dungeon_config = dungeon_config


func _ready() -> void:
	var sprite_def := arrow.sprite
	_sprite.texture = sprite_def.arrow_texture
	_sprite.region_enabled = true
	_sprite.region_rect = sprite_def.arrow_source_rect
	_sprite.centered = true
	_sprite.scale = Vector2.ONE * sprite_def.arrow_scale
	rotation = arrow.get_angle() + deg_to_rad(sprite_def.arrow_rotation_offset_deg)
	sync()


## Setzt den Pfeil auf seine Position in der Domain.
func sync() -> void:
	position = arrow.position


func set_debug_visible(should_show: bool) -> void:
	_is_debug_visible = should_show
	queue_redraw()


func is_debug_visible() -> bool:
	return _is_debug_visible


func get_sprite() -> Sprite2D:
	return _sprite


func _draw() -> void:
	if not _is_debug_visible:
		return
	draw_arc(
		Vector2.ZERO,
		arrow.hit_radius,
		0.0,
		TAU,
		32,
		_dungeon_config.debug_hitbox_color,
		_dungeon_config.debug_line_width_px,
		true
	)
