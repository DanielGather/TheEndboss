class_name DeathknightBody
extends Node2D
## Der Körper des Deathknight (Sprite von Daniel 19.11.2026): ein `AnimatedSprite2D` mit den Clips
## der `DeathknightLook` (Black Knight_C), gespiegelt nach Blickrichtung um den Anker. `position`
## ist die Körpermitte des Bosses; das Bild hängt mit dem Anker daran. Welcher Clip gilt und wohin
## er schaut, entscheidet `DeathknightAnimation`; `show_state` schaltet nur um, wenn der Zustand
## wechselt. Ein Treffer spielt `hurt`, solange er steht oder läuft. Mit dem Hitbox-Ring (Action
## `debug_toggle`, nur im Debug-Build) zeigt er zusätzlich den Kollisionskreis aus der
## `DeathknightConfig`.

var _config: DeathknightConfig = null
var _sprite: AnimatedSprite2D = null
var _is_hitbox_visible: bool = false
var _is_dead: bool = false


## Baut den Ritter aus der Optik der Config; er steht danach (`idle`). Einmal aufrufen.
func setup(config: DeathknightConfig) -> void:
	_config = config
	var look := config.look
	_sprite = AnimatedSprite2D.new()
	_sprite.name = "Sprite"
	_sprite.sprite_frames = SpriteFramesBuilder.build(look.get_clips(), look.frame_size)
	_sprite.centered = false
	_sprite.offset = -look.anchor_px
	_sprite.scale = Vector2.ONE * look.scale
	# Hinter dem eigenen Zeichnen: Der Hitbox-Ring liegt über dem Ritter.
	_sprite.show_behind_parent = true
	add_child(_sprite)
	_sprite.play(DeathknightLook.CLIP_IDLE)
	queue_redraw()


## Zeigt diesen Zustand mit dieser Blickrichtung. Ein Treffer läuft zu Ende, solange der Boss nur
## steht oder läuft. Ein toter Boss ändert sich nicht mehr.
func show_state(state: DeathknightAnimation.State, facing_right: bool) -> void:
	if _is_dead:
		return
	var look_scale := _config.look.scale
	_sprite.scale = Vector2(look_scale * (1.0 if facing_right else -1.0), look_scale)
	var is_plain := state == DeathknightAnimation.State.IDLE
	is_plain = is_plain or state == DeathknightAnimation.State.WALK
	if is_plain and _sprite.animation == DeathknightLook.CLIP_HURT and _sprite.is_playing():
		return
	var clip_name := DeathknightAnimation.get_clip_name(state)
	if _sprite.animation == clip_name:
		return
	_sprite.play(clip_name)


## Ein Treffer: `hurt` spielt von vorn, wenn er gerade steht oder läuft (eine Fähigkeit läuft
## weiter).
func play_hurt() -> void:
	if _is_dead:
		return
	var animation := _sprite.animation
	var is_plain := animation == DeathknightLook.CLIP_IDLE or animation == DeathknightLook.CLIP_WALK
	if not (is_plain or animation == DeathknightLook.CLIP_HURT):
		return
	_sprite.play(DeathknightLook.CLIP_HURT)
	# `play` mit demselben Namen setzt eine laufende Animation nicht zurück.
	_sprite.set_frame_and_progress(0, 0.0)


## Der Tod: `death` spielt einmal und bleibt auf dem letzten Bild liegen.
func play_death() -> void:
	_is_dead = true
	_sprite.play(DeathknightLook.CLIP_DEATH)


## Der Name der laufenden Animation.
func get_animation_name() -> StringName:
	return _sprite.animation


func is_facing_right() -> bool:
	return _sprite.scale.x > 0.0


## Zeigt den Kollisionskreis über dem Körper.
func set_hitbox_visible(should_show: bool) -> void:
	_is_hitbox_visible = should_show
	queue_redraw()


func is_hitbox_visible() -> bool:
	return _is_hitbox_visible


func _draw() -> void:
	if _config == null or not _is_hitbox_visible:
		return
	draw_arc(
		Vector2.ZERO,
		_config.hitbox_radius,
		0.0,
		TAU,
		64,
		_config.debug_hitbox_color,
		_config.debug_line_width
	)
