class_name WarlockBody
extends Node2D
## Der Körper des Warlock als Szene (`createWarlockBossSprite` und `updateWarlockBossSprite` in
## warlock.visuals.ts in TheIdle): ein `AnimatedSprite2D` mit den Clips `walk` (Schleife), `cast`
## und `hurt` (je einmal) und `death` (einmal, bleibt auf dem letzten Bild), gespiegelt nach
## Blickrichtung um den Anker. `position` ist die Körpermitte; das Bild hängt mit dem Anker daran.
##
## Die Szene führt nur aus: Welcher Zustand gilt, wohin der Boss schaut und ob er das erste Laufbild
## hält, entscheidet die Domain (`WarlockAnimation`). `show_state` bekommt das jeden Frame und
## schaltet den Clip um, wenn der Zustand wechselt oder neu ausgelöst wurde (`restart`).

## Skalierung, Anker und die vier Clips des Körpers.
@export var config: WarlockVisualConfig

var _is_dead: bool = false
var _is_holding_first_frame: bool = false
var _cast_speed: float = 1.0
var _is_holding_cast: bool = false

@onready var _sprite: AnimatedSprite2D = %Sprite


func _ready() -> void:
	_sprite.sprite_frames = SpriteFramesBuilder.build(config.get_body_clips(), config.frame_size)
	# Das Bild hängt mit seinem Anker an der Position (die Szene setzt `centered` aus).
	_sprite.offset = -config.anchor_px
	_sprite.scale = Vector2.ONE * config.scale
	# Ein neuer Boss steht und hält Laufbild 1 (kein Idle-Clip).
	_sprite.play(WarlockVisualConfig.CLIP_WALK)
	_sprite.pause()
	_sprite.set_frame_and_progress(0, 0.0)
	_is_holding_first_frame = true


## Zeigt diesen Zustand (`updateWarlockBossSprite`). `hold_cast` hält den Zauber beim
## Freisetzungsbild (Strahlenkreuz). Wechselt der Zustand oder wurde er neu
## ausgelöst (`restart`), beginnt der Clip von vorn; steht der Boss im Zustand `WALK` still, hält
## das Bild Bild 1 (`hold_first_frame`), sonst läuft es. Ein toter Boss ändert sich nicht mehr.
func show_state(
	state: WarlockAnimation.State,
	facing_right: bool,
	hold_first_frame: bool,
	restart: bool,
	hold_cast: bool = false
) -> void:
	if _is_dead:
		return
	_sprite.scale = Vector2(config.scale * (1.0 if facing_right else -1.0), config.scale)

	var clip_name := WarlockAnimation.get_clip_name(state)
	_sprite.speed_scale = _cast_speed if state == WarlockAnimation.State.CAST else 1.0
	if _sprite.animation != clip_name or restart:
		_sprite.play(clip_name)
		# `play` mit demselben Namen setzt eine laufende Animation nicht zurück.
		_sprite.set_frame_and_progress(0, 0.0)
		_is_holding_cast = false

	_hold_the_cast_frame(state == WarlockAnimation.State.CAST and hold_cast, clip_name)

	if hold_first_frame:
		_is_holding_first_frame = true
		_sprite.pause()
		_sprite.set_frame_and_progress(0, 0.0)
	elif _is_holding_first_frame:
		_is_holding_first_frame = false
		_sprite.play(clip_name)


## Die Wut beginnt: Der Körper blitzt kurz in `flash_color` und bleibt danach in `tint`; der Cast
## spielt mit `cast_speed` (größer als 1 = schneller). Der Blitz klingt in `flash_ms` ab.
func show_enrage(tint: Color, flash_color: Color, flash_ms: float, cast_speed: float) -> void:
	_cast_speed = cast_speed
	_sprite.modulate = flash_color
	if flash_ms <= 0.0 or not is_inside_tree():
		_sprite.modulate = tint
		return
	var fading := create_tween()
	fading.tween_property(_sprite, "modulate", tint, flash_ms / 1000.0)


## Hält der Zauber an (das Strahlenkreuz), bleibt das Bild beim Freisetzungsbild stehen, bis der
## Zauber nicht mehr gehalten wird; dann läuft er weiter.
func _hold_the_cast_frame(should_hold: bool, clip_name: StringName) -> void:
	if not should_hold:
		if _is_holding_cast:
			_is_holding_cast = false
			_sprite.play(clip_name)
		return
	var release_index := mini(config.cast_release_frame, config.cast.frames.size()) - 1
	if _sprite.frame < release_index:
		return
	_is_holding_cast = true
	_sprite.pause()
	_sprite.set_frame_and_progress(release_index, 0.0)


## Der Tod: Der Clip `death` spielt einmal und bleibt auf dem letzten Bild liegen.
func play_death() -> void:
	_is_dead = true
	_sprite.play(WarlockVisualConfig.CLIP_DEATH)


func is_dead() -> bool:
	return _is_dead


## Schaut der Boss nach rechts? Das Bild ist für rechts gezeichnet, links wird gespiegelt.
func is_facing_right() -> bool:
	return _sprite.scale.x > 0.0


## Der Name der laufenden Animation (`walk`, `cast`, `hurt`, `death`).
func get_animation_name() -> StringName:
	return _sprite.animation


## Das Bild der laufenden Animation (0-basiert).
func get_frame() -> int:
	return _sprite.frame
