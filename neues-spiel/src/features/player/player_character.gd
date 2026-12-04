class_name PlayerCharacter
extends Node2D
## Die Spielfigur "Wizard" (`WizardSprite.ts` in TheIdle): ein `AnimatedSprite2D` mit den Clips aus
## der `WizardSpriteConfig` (Idle, Walk, Cast und Death), gespiegelt nach
## Blickrichtung. `position` ist die Körpermitte (der Anker im Bild); die Logik rechnet mit ihr,
## das Bild hängt mit dem Anker daran. Sie gilt für Boss-Kampf und Dungeon (die Config ist die
## eine Figur).
##
## Die Szene führt nur aus: Was zu tun ist, entscheidet die Domain (`PlayerMovement`: Richtung,
## Blick, Schritt, Zustand der Animation; `CastTiming`: Dauer und Release-Bild des Casts;
## `PlayerBody`: Hitbox, Mündungspunkt, Füße). Der Aufrufer (die Arena) liest die Eingabe, deckelt
## das Delta (`FrameDelta`, Beschluss 24) und gibt die Geschwindigkeit aus den Endwerten mit
## (`move_speed`, Regel 9); die Figur kennt weder `GameState` noch die Eingabe. Die Hitbox ist ein
## Kreis aus Daten (`get_hitbox`), unabhängig von der Größe des Bildes; Treffer entscheidet die
## Domain.
##
## Der Schuss: `play_cast` dreht die Figur zum Ziel, spielt den Cast und ruft `release`, sobald der
## Feuerball erscheinen soll (sofort oder beim Release-Bild der Config).

## Größe, Anker, Mündungspunkt, Hitbox, Clips und Debug-Farben der Figur.
@export var config: WizardSpriteConfig

## Wohin die Figur schaut (das Bild ist für rechts gezeichnet, links wird gespiegelt).
var facing: PlayerMovement.Facing = PlayerMovement.Facing.RIGHT
## Faktor auf das Tempo, solange ein Zauber es verlangt (der Glutstrahl, solange er brennt: 0,8);
## der Zaubernde setzt ihn in jedem Bild. 1 = unverändert.
var channel_speed_factor: float = 1.0

var _previous_position: Vector2 = Vector2.ZERO
var _animation_state: PlayerMovement.AnimationState = PlayerMovement.AnimationState.IDLE
## Millisekunden seit dem letzten Schussbefehl; zählt nur, solange `_animation_state` der Cast ist.
var _cast_elapsed_ms: float = 0.0
## Der Schuss, der auf das Release-Bild wartet (leer = keiner wartet).
var _pending_release: Callable = Callable()
## Ist die Figur tot? Dann spielt der Clip `death`, sie steht still und wirft nicht mehr.
var _is_dead: bool = false
## Meisterschaft „Leichter Fuß“: Faktor auf das Tempo und wie lange noch (Millisekunden).
var _speed_boost_factor: float = 1.0
var _speed_boost_remaining_ms: float = 0.0

@onready var _sprite: AnimatedSprite2D = %Sprite
@onready var _debug_overlay: PlayerDebugOverlay = %DebugOverlay
@onready var _barrier_shell: BarrierShell = %BarrierShell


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
	advance_in(delta_ms, movement_input, move_speed, Rect2(Vector2.ZERO, arena_size))


## Nach einem Blink: Mit der Meisterschaft „Leichter Fuß“ der Regeln `rules` (`null` = keine) läuft
## die Figur eine Weile schneller (Dungeon und Boss-Kampf).
func boost_speed_after_blink(rules: CharacterRules) -> void:
	if rules == null:
		return
	var blink := rules.get_specialization().blink
	if blink.after_blink_speed_percent <= 0.0:
		return
	_speed_boost_factor = blink.get_after_blink_speed_factor()
	_speed_boost_remaining_ms = blink.after_blink_duration_ms


## Wie `advance` für einen Bereich, der nicht im Ursprung beginnt.
func advance_in(
	delta_ms: float, movement_input: Vector2, move_speed: float, play_rect: Rect2
) -> void:
	if _is_dead:
		return
	_cast_elapsed_ms += delta_ms
	facing = PlayerMovement.resolve_facing(movement_input, facing)
	var hitbox_radius := PlayerBody.get_hitbox(position, config).radius
	var speed := move_speed * (_speed_boost_factor if _speed_boost_remaining_ms > 0.0 else 1.0)
	speed *= channel_speed_factor
	_speed_boost_remaining_ms = maxf(0.0, _speed_boost_remaining_ms - delta_ms)
	position = PlayerMovement.advance_position_in(
		position, movement_input, speed, delta_ms / 1000.0, hitbox_radius, play_rect
	)
	_release_pending_shot_if_due()

	var speed_px_per_s := PlayerMovement.get_speed_px_per_s(_previous_position, position, delta_ms)
	_previous_position = position
	var new_state := PlayerMovement.resolve_animation_state(
		false,
		_is_cast_running(),
		not movement_input.is_zero_approx(),
		speed_px_per_s,
		config.walk_threshold_px_per_s
	)
	_enter_state(new_state)
	_refresh_view()


## Der Schussbefehl (`WizardSprite.playCast`): Die Figur schaut zum Ziel (`aim_dx` ist Zielpunkt
## minus Körpermitte, erst hinter der Totzone der Config), der Cast beginnt von vorn (bei kurzer
## Abklingzeit neu, nie gestapelt), und `release` wird gerufen, sobald der Feuerball erscheinen
## soll: sofort oder, mit `cast_sync_projectile_to_release_frame`, beim Release-Bild. Ein noch
## wartender Schuss kommt vorher heraus (er geht nicht verloren). Die Stabspitze zählt beim Release.
func play_cast(aim_dx: float, release: Callable) -> void:
	if _is_dead:
		return
	_flush_pending_release()
	facing = PlayerMovement.resolve_facing_toward_aim(aim_dx, facing, config.facing_deadzone_px)
	_cast_elapsed_ms = 0.0
	_enter_state(PlayerMovement.AnimationState.CAST)
	# `play` mit demselben Namen setzt eine laufende Animation nicht zurück.
	_sprite.set_frame_and_progress(0, 0.0)
	_refresh_view()

	if config.cast_sync_projectile_to_release_frame:
		_pending_release = release
		return
	_call_release(release)


## Der Tod (`WizardSprite.playDeath`): Der Clip `death` spielt einmal und bleibt auf dem letzten
## Bild liegen. Die Figur steht danach still, schaut in dieselbe Richtung weiter und wirft nicht
## mehr; ein Schuss, der noch auf sein Release-Bild wartete, kommt nie heraus (`advance` tut bei
## toter Figur nichts). Ein zweiter Aufruf ändert nichts (`_enter_state` startet denselben Zustand
## nicht neu). Wie lange der Ergebnis-Bildschirm wartet, entscheidet der Kampf (`BossEncounter`).
func play_death() -> void:
	if not _is_dead:
		AudioService.play(SoundEvent.Id.PLAYER_DEATH)
	_is_dead = true
	_enter_state(PlayerMovement.AnimationState.DEATH)
	_refresh_view()


## Ist die Figur tot (`play_death` wurde gerufen)?
func is_dead() -> bool:
	return _is_dead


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


## Die Deckkraft der Figur (`WizardSprite.alpha`): Blink blendet sie während der Unverwundbarkeit
## ab (Flackern). Sie wirkt nur auf das Bild, nicht auf das Debug-Overlay.
func set_figure_alpha(alpha: float) -> void:
	_sprite.modulate.a = alpha


## Der Farbton der Figur (Geisterbrand); Weiß = unverändert. Die Deckkraft bleibt (Blinken).
func set_figure_tint(tint: Color) -> void:
	_sprite.modulate = Color(tint.r, tint.g, tint.b, _sprite.modulate.a)


func get_figure_tint() -> Color:
	return Color(_sprite.modulate.r, _sprite.modulate.g, _sprite.modulate.b)


func get_figure_alpha() -> float:
	return _sprite.modulate.a


## Zeigt Hitbox, Körpermitte und Mündungspunkt (Action `debug_toggle`, nur im Debug-Build).
func set_debug_visible(should_show: bool) -> void:
	_debug_overlay.visible = should_show
	_refresh_view()


func is_debug_visible() -> bool:
	return _debug_overlay.visible


## Die Hülle der Barriere (zeigt die Lebensleiste über der Figur, `PlayerHealthBar.follow`).
func get_barrier_shell() -> BarrierShell:
	return _barrier_shell


## Eine neue Animation beginnt bei Bild 1; derselbe Zustand lässt die laufende weiterlaufen.
func _enter_state(new_state: PlayerMovement.AnimationState) -> void:
	if new_state == _animation_state:
		return
	_animation_state = new_state
	_sprite.play(WizardSpriteConfig.get_clip_name(new_state))


## Läuft der Cast noch? Er hat Vorrang vor Laufen und Stehen, bis sein Clip zu Ende ist.
func _is_cast_running() -> bool:
	if _animation_state != PlayerMovement.AnimationState.CAST:
		return false
	return CastTiming.is_cast_running(_cast_elapsed_ms, config.cast.frames.size(), config.cast.fps)


## Ist das Release-Bild erreicht, kommt der wartende Schuss heraus (`releasePendingIfDue`).
func _release_pending_shot_if_due() -> void:
	if not _pending_release.is_valid() or _animation_state != PlayerMovement.AnimationState.CAST:
		return
	var is_due := CastTiming.is_release_due(
		_cast_elapsed_ms, config.cast.frames.size(), config.cast.fps, config.cast_release_frame
	)
	if is_due:
		_flush_pending_release()


func _flush_pending_release() -> void:
	var release := _pending_release
	_pending_release = Callable()
	_call_release(release)


func _call_release(release: Callable) -> void:
	if release.is_valid():
		release.call()


## Spiegeln nach Blickrichtung (um den Anker) und die Marker des Debug-Overlays nachführen.
func _refresh_view() -> void:
	_sprite.scale = Vector2(config.scale * PlayerMovement.get_facing_sign(facing), config.scale)
	if not _debug_overlay.visible:
		return
	var hitbox := get_hitbox()
	_debug_overlay.update_markers(
		hitbox.center - position, hitbox.radius, get_muzzle_position() - position
	)
