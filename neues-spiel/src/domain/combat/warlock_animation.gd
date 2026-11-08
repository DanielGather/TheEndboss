class_name WarlockAnimation
extends RefCounted
## Die Animationszustände des Warlock und seine Blickrichtung (`triggerCast`, `triggerHurt`,
## `advanceWarlockState` und `resolveFacingRight` in warlock.behavior.ts in TheIdle, PRD Abschnitt
## 3): Der Boss läuft (`WALK`), zaubert (`CAST`) oder zeigt eine Treffer-Reaktion (`HURT`). Der
## Vorrang ist cast > hurt > walk. Ein Cast startet bei jedem Auslösen neu, auch mitten im Cast. Ein
## Treffer unterbricht keinen Cast und verbraucht dann auch den Mindestabstand zwischen zwei
## Reaktionen nicht (das PRD sagt: kein Hurt, Cooldown wird nicht verbraucht). Die Klasse
## entscheidet nur, welcher Zustand gilt und wohin der Boss schaut; die Szene spielt das Bild dazu.
## Zustand eines Echtzeit-Laufs: Er gehört nie in den Spielstand.

## Was der Boss gerade zeigt.
enum State {
	## Laufen; steht der Boss still, hält die Szene Bild 1 (kein Idle-Clip).
	WALK,
	## Zaubern: nach dem Auslösen einer Fähigkeit, einmal beim Eintritt in Phase 3.
	CAST,
	## Treffer-Reaktion.
	HURT,
}

## Der Zustand, der gerade gilt.
var state: State = State.WALK
## Hält der Zauber an, statt nach seiner Dauer zum Laufen zurückzukehren (das Strahlenkreuz: Der
## Boss steht mit leuchtender Kugel, solange die Strahlen laufen)? Die Szene hält dann das
## Freisetzungsbild.
var is_cast_held: bool = false
## Schaut der Boss nach rechts? Das Bild ist für rechts gezeichnet, links wird gespiegelt.
var facing_right: bool = true

var _state_elapsed_ms: float = 0.0
var _hurt_cooldown_remaining_ms: float = 0.0
var _restart_pending: bool = false


## Der Name des Clips (in den `SpriteFrames` des Körpers) zu einem Zustand.
static func get_clip_name(animation_state: State) -> StringName:
	var clip_name: StringName = &""
	match animation_state:
		State.WALK:
			clip_name = WarlockVisualConfig.CLIP_WALK
		State.CAST:
			clip_name = WarlockVisualConfig.CLIP_CAST
		State.HURT:
			clip_name = WarlockVisualConfig.CLIP_HURT
		_:
			assert(false, "Unbekannter Zustand: %d" % animation_state)
	return clip_name


## Bewegt sich der Boss? Ab einer Geschwindigkeit über der Schwelle (`STATIONARY_SPEED_EPSILON`);
## genau auf der Schwelle gilt er noch als stehend.
static func is_moving(velocity: Vector2, stationary_speed_threshold: float) -> bool:
	return velocity.length() > stationary_speed_threshold


## Der Cast hat Vorrang vor allem und startet bei jedem Auslösen neu, auch wenn schon gezaubert
## wird.
func trigger_cast() -> void:
	state = State.CAST
	_state_elapsed_ms = 0.0
	_restart_pending = true


## Ein Treffer am Boss. Während eines Casts geschieht nichts (der Cast läuft weiter, der
## Mindestabstand bleibt unberührt); sonst beginnt die Treffer-Reaktion, wenn der Mindestabstand zur
## letzten Reaktion (`cooldown_ms`) vergangen ist.
func trigger_hurt(cooldown_ms: float) -> void:
	if state == State.CAST:
		return
	if _hurt_cooldown_remaining_ms > 0.0:
		return

	state = State.HURT
	_state_elapsed_ms = 0.0
	_restart_pending = true
	_hurt_cooldown_remaining_ms = cooldown_ms


## Lässt Zeit vergehen (das gedeckelte Delta des Frames in Millisekunden): Cast und Treffer-Reaktion
## gehen nach ihrer Dauer (Bilder durch fps des Clips) zurück zum Laufen, der Mindestabstand sinkt.
func advance(delta_ms: float, cast_duration_ms: float, hurt_duration_ms: float) -> void:
	_state_elapsed_ms += delta_ms
	_hurt_cooldown_remaining_ms = maxf(0.0, _hurt_cooldown_remaining_ms - delta_ms)

	if state == State.CAST and _state_elapsed_ms >= cast_duration_ms and not is_cast_held:
		state = State.WALK
	elif state == State.HURT and _state_elapsed_ms >= hurt_duration_ms:
		state = State.WALK


## Wurde der Zustand seit dem letzten Aufruf neu ausgelöst (`forceRestart`)? Dann muss die Szene das
## Bild von vorn beginnen, auch wenn der Zustand derselbe geblieben ist (eine Welle zaubert, während
## noch das Geschoss gezaubert wird). Die Antwort ist nur einmal wahr.
func consume_restart() -> bool:
	var was_pending := _restart_pending
	_restart_pending = false
	return was_pending


## Setzt die Blickrichtung (`resolveFacingRight`): Beim Zaubern oder im Modus `PLAYER` schaut der
## Boss zur Figur (liegt sie genau darüber oder darunter, bleibt der Blick); sonst folgt er der
## Bewegung in x und ändert sich bei Stillstand (Geschwindigkeit nicht über der Schwelle) nicht.
func resolve_facing(
	boss_position: Vector2,
	player_position: Vector2,
	velocity_x: float,
	mode: WarlockVisualConfig.FacingMode,
	stationary_speed_threshold: float
) -> void:
	if state == State.CAST or mode == WarlockVisualConfig.FacingMode.PLAYER:
		var distance_x := player_position.x - boss_position.x
		if distance_x != 0.0:
			facing_right = distance_x > 0.0
		return
	if absf(velocity_x) > stationary_speed_threshold:
		facing_right = velocity_x > 0.0


## Hält der Boss das erste Laufbild? Ja, wenn er läuft, aber stillsteht (PRD: kein Idle, im Stand
## wird Laufbild 1 gehalten).
func is_holding_first_frame(velocity: Vector2, stationary_speed_threshold: float) -> bool:
	return state == State.WALK and not is_moving(velocity, stationary_speed_threshold)
