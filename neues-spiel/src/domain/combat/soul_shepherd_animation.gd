class_name SoulShepherdAnimation
extends RefCounted
## Die Animationszustände des Seelenhirten und sein Blick (PRD Boss3_Seelenhirte, Abschnitt 8.1,
## Vorbild `WarlockAnimation`): Er steht (`IDLE`) oder läuft (`WALK`), wirft den Knochenspeer
## (`THROW`) oder zeigt einen Treffer (`HURT`). Vorrang: Wurf vor Treffer vor Laufen und Stehen.
## Ein Wurf beginnt bei jedem Auslösen neu; ein Treffer unterbricht keinen Wurf und kommt höchstens
## alle `hurt_cooldown_ms`. Beim Wurf schaut der Boss zur Figur, sonst in Laufrichtung. Die Klasse
## entscheidet nur; die Szene spielt das Bild dazu. Zustand eines Echtzeit-Laufs.

## Was der Boss gerade zeigt.
enum State {
	## Stehen.
	IDLE,
	## Laufen.
	WALK,
	## Wurf des Knochenspeers.
	THROW,
	## Treffer-Reaktion.
	HURT,
}

var state: State = State.IDLE
## Schaut der Boss nach rechts? Das Bild ist für rechts gezeichnet, links wird gespiegelt.
var facing_right: bool = true

var _state_elapsed_ms: float = 0.0
var _hurt_cooldown_remaining_ms: float = 0.0
var _restart_pending: bool = false


## Der Name des Clips zu einem Zustand.
static func get_clip_name(animation_state: State) -> StringName:
	var clip_name: StringName = &""
	match animation_state:
		State.IDLE:
			clip_name = SoulShepherdVisualConfig.CLIP_IDLE
		State.WALK:
			clip_name = SoulShepherdVisualConfig.CLIP_WALK
		State.THROW:
			clip_name = SoulShepherdVisualConfig.CLIP_THROW
		State.HURT:
			clip_name = SoulShepherdVisualConfig.CLIP_HURT
		_:
			assert(false, "Unbekannter Zustand: %d" % animation_state)
	return clip_name


## Bewegt sich der Boss? Ab einem Tempo über der Schwelle; genau auf ihr steht er noch.
static func is_moving(velocity: Vector2, stationary_speed_threshold: float) -> bool:
	return velocity.length() > stationary_speed_threshold


## Der Wurf beginnt (auch mitten in einem Wurf von vorn).
func trigger_throw() -> void:
	state = State.THROW
	_state_elapsed_ms = 0.0
	_restart_pending = true


## Ein Treffer am Boss: die Treffer-Reaktion, außer er wirft gerade oder die letzte ist jünger als
## `cooldown_ms`.
func trigger_hurt(cooldown_ms: float) -> void:
	if state == State.THROW or _hurt_cooldown_remaining_ms > 0.0:
		return
	state = State.HURT
	_state_elapsed_ms = 0.0
	_restart_pending = true
	_hurt_cooldown_remaining_ms = cooldown_ms


## Lässt Zeit vergehen. Wurf und Treffer enden nach ihrer Dauer; sonst läuft oder steht der Boss,
## je nachdem, ob er sich bewegt.
func advance(
	delta_ms: float, is_moving: bool, throw_duration_ms: float, hurt_duration_ms: float
) -> void:
	_state_elapsed_ms += delta_ms
	_hurt_cooldown_remaining_ms = maxf(0.0, _hurt_cooldown_remaining_ms - delta_ms)
	if state == State.THROW and _state_elapsed_ms < throw_duration_ms:
		return
	if state == State.HURT and _state_elapsed_ms < hurt_duration_ms:
		return
	state = State.WALK if is_moving else State.IDLE


## Wurde der Zustand seit dem letzten Aufruf neu ausgelöst? Dann beginnt die Szene das Bild von
## vorn. Die Antwort ist nur einmal wahr.
func consume_restart() -> bool:
	var was_pending := _restart_pending
	_restart_pending = false
	return was_pending


## Setzt den Blick: Beim Wurf zur Figur (liegt sie genau darüber oder darunter, bleibt er), sonst
## nach der Bewegung in x; bei Stillstand bleibt er.
func resolve_facing(
	boss_position: Vector2,
	player_position: Vector2,
	velocity_x: float,
	stationary_speed_threshold: float
) -> void:
	if state == State.THROW:
		var distance_x := player_position.x - boss_position.x
		if distance_x != 0.0:
			facing_right = distance_x > 0.0
		return
	if absf(velocity_x) > stationary_speed_threshold:
		facing_right = velocity_x > 0.0
