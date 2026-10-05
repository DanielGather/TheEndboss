class_name FireballImpact
extends Node2D
## Der Einschlag eines Feuerballs (`spawnImpact` in wizardFireball.visuals.ts in TheIdle): ein
## `AnimatedSprite2D` mit dem Einschlag-Clip der `FireballSpriteConfig`, einmal abgespielt, am
## Treffer und am Bahnende. Er ist ein eigenes Objekt und gehört nicht zum Geschoss; er räumt sich
## selbst auf, wenn die Animation fertig ist. Kreisrund, deshalb nie gedreht.

## Der Einschlag ist fertig und wird freigegeben.
signal finished(impact: FireballImpact)

var _sprite_frames: SpriteFrames = null
var _config: FireballSpriteConfig = null

@onready var _sprite: AnimatedSprite2D = %Sprite


## Gibt dem Einschlag, was er zum Zeigen braucht. Wird vor dem Einhängen aufgerufen; angewendet
## wird es in `_ready()`.
func setup(shared_frames: SpriteFrames, sprite_config: FireballSpriteConfig) -> void:
	_sprite_frames = shared_frames
	_config = sprite_config


func _ready() -> void:
	_sprite.sprite_frames = _sprite_frames
	_sprite.offset = -_config.pivot_px
	_sprite.scale = Vector2.ONE * _config.impact_scale
	_sprite.animation_finished.connect(_on_animation_finished)
	_sprite.play(FireballSpriteConfig.IMPACT_CLIP_NAME)


func _on_animation_finished() -> void:
	finished.emit(self)
	queue_free()
