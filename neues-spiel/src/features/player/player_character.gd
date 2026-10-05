class_name PlayerCharacter
extends Node2D
## Die Spielfigur "Wizard" (`WizardSprite.ts` in TheIdle): ein `AnimatedSprite2D` mit den Clips aus
## der `WizardSpriteConfig` (Idle und Walk; Zauber und Tod kommen in 7b und 7d), gespiegelt nach
## Blickrichtung. `position` ist die Körpermitte (der Anker im Bild); die Logik rechnet mit ihr,
## das Bild hängt mit dem Anker daran. Sie gilt für Boss-Kampf und Dungeon (die Config ist die
## eine Figur).
##
## Die Szene führt nur aus: Was zu tun ist, entscheidet die Domain (`PlayerMovement`: Richtung,
## Blick, Schritt, Zustand der Animation; `PlayerBody`: Hitbox, Mündungspunkt, Füße). Der Aufrufer
## (die Arena) liest die Eingabe, deckelt das Delta (`FrameDelta`, Beschluss 24) und gibt die
## Geschwindigkeit aus den Endwerten mit (`move_speed`, Regel 9); die Figur kennt weder
## `GameState` noch die Eingabe. Die Hitbox ist ein Kreis aus Daten (`get_hitbox`), unabhängig von
## der Größe des Bildes; Treffer entscheidet die Domain.

## Größe, Anker, Mündungspunkt, Hitbox, Clips und Debug-Farben der Figur.
@export var config: WizardSpriteConfig

## Wohin die Figur schaut (das Bild ist für rechts gezeichnet, links wird gespiegelt).
var facing: PlayerMovement.Facing = PlayerMovement.Facing.RIGHT

var _previous_position: Vector2 = Vector2.ZERO
var _animation_state: PlayerMovement.AnimationState = PlayerMovement.AnimationState.IDLE

@onready var _sprite: AnimatedSprite2D = %Sprite
@onready var _debug_overlay: PlayerDebugOverlay = %DebugOverlay


func _ready() -> void:
	_sprite.sprite_frames = SpriteFramesBuilder.build(config.get_clips(), config.frame_size)
	# Das Bild hängt mit seinem Anker an der Position (die Szene setzt `centered` aus): Die
	# Körpermitte im Bild liegt auf `position`.
	_sprite.offset = -config.anchor_px
	_debug_overlay.setup(config)
	_debug_overlay.visible = config.debug_show_hitboxes
	_previous_position = position
	_sprite.play(WizardSpriteConfig.get_clip_name(_animation_state))
	_refresh_view()


## Ein Schritt: bewegt die Figur (an die Arena begrenzt), setzt Blickrichtung und Animation.
## `delta_ms` ist schon auf `max_frame_delta_ms` gedeckelt, `movement_input` kommt aus
## `Input.get_vector`, `move_speed` aus `get_final_stats()` (Einheiten pro Sekunde).
func advance(
	delta_ms: float, movement_input: Vector2, move_speed: float, arena_size: Vector2
) -> void:
	facing = PlayerMovement.resolve_facing(movement_input, facing)
	var hitbox_radius := PlayerBody.get_hitbox(position, config).radius
	position = PlayerMovement.advance_position(
		position, movement_input, move_speed, delta_ms / 1000.0, hitbox_radius, arena_size
	)

	var speed_px_per_s := PlayerMovement.get_speed_px_per_s(_previous_position, position, delta_ms)
	_previous_position = position
	# Zauber und Tod (die ersten beiden Werte) kommen in 7b und 7d.
	var new_state := PlayerMovement.resolve_animation_state(
		false,
		false,
		not movement_input.is_zero_approx(),
		speed_px_per_s,
		config.walk_threshold_px_per_s
	)
	_enter_state(new_state)
	_refresh_view()


## Setzt die Figur auf diese Körpermitte (Start). Das ist kein Weg: Die Animation läuft nicht an.
func place_at(point: Vector2) -> void:
	position = point
	_previous_position = point
	_refresh_view()


## Der Kollisionskreis der Figur (Arena-Einheiten), unabhängig von der Größe des Bildes.
func get_hitbox() -> CircleHitbox:
	return PlayerBody.get_hitbox(position, config)


## Die Stabspitze (Arena-Einheiten, mit der Blickrichtung gespiegelt): Hier startet der Feuerball.
func get_muzzle_position() -> Vector2:
	return PlayerBody.get_muzzle_position(position, facing, config)


## Die Höhe der Füße: Sortierwert für die Tiefe.
func get_foot_y() -> float:
	return PlayerBody.get_foot_y(position, config)


## Der Name der laufenden Animation (`idle`, `walk`, `cast`, `death`).
func get_animation_name() -> StringName:
	return _sprite.animation


## Zeigt Hitbox, Körpermitte und Mündungspunkt (Action `debug_toggle`, nur im Debug-Build).
func set_debug_visible(should_show: bool) -> void:
	_debug_overlay.visible = should_show
	_refresh_view()


func is_debug_visible() -> bool:
	return _debug_overlay.visible


## Eine neue Animation beginnt bei Bild 1; derselbe Zustand lässt die laufende weiterlaufen.
func _enter_state(new_state: PlayerMovement.AnimationState) -> void:
	if new_state == _animation_state:
		return
	_animation_state = new_state
	_sprite.play(WizardSpriteConfig.get_clip_name(new_state))


## Spiegeln nach Blickrichtung (um den Anker) und die Marker des Debug-Overlays nachführen.
func _refresh_view() -> void:
	_sprite.scale = Vector2(config.scale * PlayerMovement.get_facing_sign(facing), config.scale)
	if not _debug_overlay.visible:
		return
	var hitbox := get_hitbox()
	_debug_overlay.update_markers(
		hitbox.center - position, hitbox.radius, get_muzzle_position() - position
	)
