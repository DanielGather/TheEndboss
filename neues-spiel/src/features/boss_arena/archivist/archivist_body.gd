class_name ArchivistBody
extends Node2D
## Der Körper des Archivars (PRD Boss4_Archivar, Abschnitt 8.1): ein `AnimatedSprite2D` mit den
## Clips der `ArchivistVisualConfig`, gespiegelt nach Blickrichtung um den Anker. `position` ist
## die Körpermitte. Welcher Zustand gilt, entscheidet die Domain (`ArchivistAnimation`).

var _config: ArchivistVisualConfig = null
var _is_dead: bool = false

@onready var _sprite: AnimatedSprite2D = %Sprite


## Baut die Clips aus der Config. Nach dem Einhängen aufrufen.
func setup(config: ArchivistVisualConfig) -> void:
	_config = config
	_sprite.sprite_frames = SpriteFramesBuilder.build(config.get_body_clips(), config.frame_size)
	_sprite.offset = -config.anchor_px
	_sprite.scale = Vector2.ONE * config.scale
	_sprite.play(ArchivistVisualConfig.CLIP_IDLE)


## Zeigt diesen Zustand. Wechselt er oder wurde er neu ausgelöst, beginnt der Clip von vorn. Ein
## toter Boss ändert sich nicht mehr.
func show_state(state: ArchivistAnimation.State, facing_right: bool, restart: bool) -> void:
	if _is_dead:
		return
	_sprite.scale = Vector2(_config.scale * (1.0 if facing_right else -1.0), _config.scale)
	var clip_name := ArchivistAnimation.get_clip_name(state)
	if _sprite.animation == clip_name and not restart:
		return
	_sprite.play(clip_name)
	# `play` mit demselben Namen setzt eine laufende Animation nicht zurück.
	_sprite.set_frame_and_progress(0, 0.0)


## Der Tod: Der Clip spielt einmal und bleibt auf dem letzten Bild.
func play_death() -> void:
	_is_dead = true
	_sprite.play(ArchivistVisualConfig.CLIP_DEATH)


func is_facing_right() -> bool:
	return _sprite.scale.x > 0.0


## Der Name der laufenden Animation.
func get_animation_name() -> StringName:
	return _sprite.animation
