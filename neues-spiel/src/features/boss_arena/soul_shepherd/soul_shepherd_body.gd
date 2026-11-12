class_name SoulShepherdBody
extends Node2D
## Der Körper des Seelenhirten (PRD Boss3_Seelenhirte, Abschnitt 8.1): ein `AnimatedSprite2D` mit
## den Clips der `SoulShepherdVisualConfig`, gespiegelt nach Blickrichtung um den Anker. `position`
## ist die Körpermitte; das Bild hängt mit dem Anker daran. Welcher Zustand gilt und wohin der Boss
## schaut, entscheidet die Domain (`SoulShepherdAnimation`); `show_state` schaltet den Clip um, wenn
## der Zustand wechselt oder neu ausgelöst wurde.

var _config: SoulShepherdVisualConfig = null
var _is_dead: bool = false

@onready var _sprite: AnimatedSprite2D = %Sprite


## Baut die Clips aus der Config; der Körper steht danach (`idle`). Nach dem Einhängen aufrufen.
func setup(config: SoulShepherdVisualConfig) -> void:
	_config = config
	_sprite.sprite_frames = SpriteFramesBuilder.build(config.get_body_clips(), config.frame_size)
	_sprite.offset = -config.anchor_px
	_sprite.scale = Vector2.ONE * config.scale
	_sprite.play(SoulShepherdVisualConfig.CLIP_IDLE)


## Zeigt diesen Zustand. Wechselt er oder wurde er neu ausgelöst (`restart`), beginnt der Clip von
## vorn. Ein toter Boss ändert sich nicht mehr.
func show_state(state: SoulShepherdAnimation.State, facing_right: bool, restart: bool) -> void:
	if _is_dead:
		return
	_sprite.scale = Vector2(_config.scale * (1.0 if facing_right else -1.0), _config.scale)
	var clip_name := SoulShepherdAnimation.get_clip_name(state)
	if _sprite.animation == clip_name and not restart:
		return
	_sprite.play(clip_name)
	# `play` mit demselben Namen setzt eine laufende Animation nicht zurück.
	_sprite.set_frame_and_progress(0, 0.0)


## Das Tempo der Clips (1 = normal; erschöpft spielt `idle` langsamer).
func set_speed_scale(speed_scale: float) -> void:
	_sprite.speed_scale = speed_scale


## Ein Material auf dem Bild (der Immun-Schimmer) oder keines (`null`).
func set_shimmer(shimmer: Material) -> void:
	_sprite.material = shimmer


## Der Tod: Der Clip `death` spielt einmal und bleibt auf dem letzten Bild liegen.
func play_death() -> void:
	_is_dead = true
	_sprite.play(SoulShepherdVisualConfig.CLIP_DEATH)


func is_facing_right() -> bool:
	return _sprite.scale.x > 0.0


## Der Name der laufenden Animation.
func get_animation_name() -> StringName:
	return _sprite.animation
