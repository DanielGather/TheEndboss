class_name ArchivistAnimation
extends RefCounted
## Die Animationszustände des Archivars und sein Blick (PRD Boss4_Archivar, Abschnitt 8.1, Vorbild
## `SoulShepherdAnimation`). Vorrang: Wurf vor Treffer vor Gleiten und Stehen. Ein Treffer
## unterbricht keinen Wurf und kommt höchstens alle `hurt_cooldown_ms`. Die Klasse entscheidet nur;
## die Szene spielt das Bild dazu.

## Was der Boss gerade zeigt.
enum State {
	## Schweben.
	IDLE,
	## Gleiten.
	WALK,
	## Wurf des Runengeschosses, Arena-Schlag.
	ATTACK01,
	## Buch gehoben und gehalten (Runenfolge).
	RUNE_HOLD,
	## Buch über den Kopf (Zeichen, Siegel-Reihenfolge).
	ATTACK02,
	## Buch über dem Kopf gehalten.
	CHANNEL,
	## Buch wieder herunter.
	ATTACK02_END,
	## Spiegelschild baut sich auf.
	SHIELD_UP,
	## Spiegelschild steht.
	SHIELD_LOOP,
	## Treffer.
	HURT,
}

const _CLIPS: Dictionary[State, StringName] = {
	State.IDLE: ArchivistVisualConfig.CLIP_IDLE,
	State.WALK: ArchivistVisualConfig.CLIP_WALK,
	State.ATTACK01: ArchivistVisualConfig.CLIP_ATTACK01,
	State.RUNE_HOLD: ArchivistVisualConfig.CLIP_RUNE_HOLD,
	State.ATTACK02: ArchivistVisualConfig.CLIP_ATTACK02,
	State.CHANNEL: ArchivistVisualConfig.CLIP_CHANNEL,
	State.ATTACK02_END: ArchivistVisualConfig.CLIP_ATTACK02_END,
	State.SHIELD_UP: ArchivistVisualConfig.CLIP_SHIELD_UP,
	State.SHIELD_LOOP: ArchivistVisualConfig.CLIP_SHIELD_LOOP,
	State.HURT: ArchivistVisualConfig.CLIP_HURT,
}

var state: State = State.IDLE
## Was er statt Schweben und Gleiten zeigt (Buch halten, Spiegelschild); `IDLE` = nichts. Ein
## Treffer unterbricht es nicht.
var held_state: State = State.IDLE
## Schaut der Boss nach rechts? Das Bild ist für rechts gezeichnet, links wird gespiegelt.
var facing_right: bool = true

var _state_elapsed_ms: float = 0.0
var _hurt_cooldown_remaining_ms: float = 0.0
var _restart_pending: bool = false


## Der Name des Clips zu einem Zustand.
static func get_clip_name(animation_state: State) -> StringName:
	return _CLIPS[animation_state]


## Der Wurf beginnt (auch mitten in einem Wurf von vorn).
func trigger_attack() -> void:
	_begin(State.ATTACK01)


## Ein Treffer am Boss: die Reaktion, außer er wirft gerade oder die letzte ist zu jung.
func trigger_hurt(cooldown_ms: float) -> void:
	if state == State.ATTACK01 or held_state != State.IDLE or _hurt_cooldown_remaining_ms > 0.0:
		return
	_begin(State.HURT)
	_hurt_cooldown_remaining_ms = cooldown_ms


## Lässt Zeit vergehen. Wurf und Treffer enden nach ihrer Dauer; sonst gleitet oder steht er.
func advance(
	delta_ms: float, is_moving: bool, attack_duration_ms: float, hurt_duration_ms: float
) -> void:
	_state_elapsed_ms += delta_ms
	_hurt_cooldown_remaining_ms = maxf(0.0, _hurt_cooldown_remaining_ms - delta_ms)
	if state == State.ATTACK01 and _state_elapsed_ms < attack_duration_ms:
		return
	if held_state != State.IDLE:
		state = held_state
		return
	if state == State.HURT and _state_elapsed_ms < hurt_duration_ms:
		return
	state = State.WALK if is_moving else State.IDLE


## Wurde der Zustand seit dem letzten Aufruf neu ausgelöst? Die Antwort ist nur einmal wahr.
func consume_restart() -> bool:
	var was_pending := _restart_pending
	_restart_pending = false
	return was_pending


## Setzt den Blick: zur Figur, solange er nicht gleitet, sonst in Laufrichtung.
func resolve_facing(boss_position: Vector2, player_position: Vector2, velocity_x: float) -> void:
	var direction_x := player_position.x - boss_position.x
	if state == State.WALK:
		direction_x = velocity_x
	if direction_x != 0.0:
		facing_right = direction_x > 0.0


func _begin(new_state: State) -> void:
	state = new_state
	_state_elapsed_ms = 0.0
	_restart_pending = true
