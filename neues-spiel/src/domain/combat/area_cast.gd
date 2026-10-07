class_name AreaCast
extends RefCounted
## Der Flächenzauber eines Boss als Entscheidung (neu, ohne Vorbild in TheIdle): Solange das Schild
## des Boss steht, läuft der Zauber; ist die Zeit um, trifft er die ganze Arena mit tödlichem
## Schaden (`LETHAL_DAMAGE`). Bricht das Schild vorher, ist der Zauber unterbrochen und beginnt bei
## der nächsten Erneuerung von vorn. Ein fertiger Zauber wirkt einmal; erst ein gebrochenes und
## erneuertes Schild lässt ihn wieder zu. Zustand eines Echtzeit-Laufs: Er gehört nie in den
## Spielstand. Die Zeit (`delta_ms`, schon gedeckelt) und der Zustand des Schilds kommen als
## Parameter (Regel 5).

## Der Zauber ruht, läuft oder ist fertig (hat getroffen).
enum State { IDLE, CASTING, COMPLETED }

## Der Schaden des fertigen Zaubers: größer als jedes Leben (die Arena zieht ihn vom Leben der Figur
## ab, das höchstens bis 0 sinkt). Er ignoriert Unverwundbarkeit, wie die Angriffe des Warlock.
const LETHAL_DAMAGE: float = INF

var _config: AreaCastConfig
var _state: State = State.IDLE
var _elapsed_ms: float = 0.0


static func create(config: AreaCastConfig) -> AreaCast:
	var cast := AreaCast.new()
	cast._config = config
	return cast


func get_state() -> State:
	return _state


## Läuft der Zauber gerade?
func is_casting() -> bool:
	return _state == State.CASTING


## Wie weit der Zauber ist (0 bis 1): 0 in Ruhe, 1 wenn er fertig ist.
func get_progress() -> float:
	match _state:
		State.CASTING:
			return clampf(_elapsed_ms / _config.cast_duration_ms, 0.0, 1.0)
		State.COMPLETED:
			return 1.0
	return 0.0


## Unterbricht den Zauber (das Schild ist gebrochen): Ruhe, die Zeit beginnt bei der nächsten
## Erneuerung von vorn. Ein Treffer, der das Schild bricht, ruft es auf, auch wenn das Schild im
## selben Schlag wiederkommt.
func interrupt() -> void:
	_state = State.IDLE
	_elapsed_ms = 0.0


## Ein Frame. `is_shield_up` sagt, ob das Schild des Boss gerade steht. Mit Schild beginnt oder
## läuft der Zauber, ohne Schild wird er unterbrochen (Ruhe, Zeit zurück auf 0). Gibt `true` genau
## in dem Frame zurück, in dem er fertig wird (dann trifft er die Arena).
func advance(delta_ms: float, is_shield_up: bool) -> bool:
	if not _config.is_enabled or not is_shield_up:
		interrupt()
		return false

	match _state:
		State.IDLE:
			_state = State.CASTING
			_elapsed_ms = 0.0
		State.COMPLETED:
			return false

	_elapsed_ms += delta_ms
	if _elapsed_ms < _config.cast_duration_ms:
		return false
	_state = State.COMPLETED
	return true
