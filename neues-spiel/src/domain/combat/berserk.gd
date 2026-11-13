class_name Berserk
extends RefCounted
## Der Berserker als Entscheidung (PRD Boss3_Seelenhirte, Abschnitt 3.8): Die Kampfzeit läuft ab
## dem ersten Schritt; nach `berserk_after_s` beginnt ein tödlicher Zauber (`AreaCast`), sobald der
## Boss kämpft (`may_begin`). Nichts unterbricht ihn. Ist er fertig, trifft er die Figur tödlich und
## beginnt von vorn (wie die Seelenernte: Überlebt sie mit Funkenschild oder Phönixfeder, geht es
## weiter). Zustand eines Echtzeit-Laufs.

var _config: BerserkConfig
var _fight_ms: float = 0.0
## Der laufende Zauber (`null`: der Berserker hat noch nicht begonnen).
var _cast: AreaCast = null
var _started: bool = false
var _completed: bool = false


static func create(config: BerserkConfig) -> Berserk:
	var berserk := Berserk.new()
	berserk._config = config
	return berserk


## Läuft der Berserker?
func is_active() -> bool:
	return _cast != null


## Wie weit der Zauber ist (0 bis 1; 0 ohne Berserker).
func get_progress() -> float:
	return _cast.get_progress() if _cast != null else 0.0


## Wie lange der Zauber noch braucht, in Millisekunden.
func get_remaining_ms() -> float:
	return (1.0 - get_progress()) * _config.cast_s * 1000.0


## Bis zum Beginn, in Millisekunden Kampfzeit (0, sobald er fällig ist).
func get_ms_until_start() -> float:
	return maxf(0.0, _config.berserk_after_s * 1000.0 - _fight_ms)


## Der Berserker ist ab jetzt fällig (Debug-Taste): Er beginnt, sobald der Boss kämpft; abgeschaltet
## nie.
func request_start() -> void:
	_fight_ms = maxf(_fight_ms, _config.berserk_after_s * 1000.0)


## Hat der Berserker seit dem letzten Aufruf begonnen? Nur einmal wahr.
func consume_started() -> bool:
	var was_started := _started
	_started = false
	return was_started


## Ist der Zauber seit dem letzten Aufruf fertig geworden? Nur einmal wahr.
func consume_completed() -> bool:
	var was_completed := _completed
	_completed = false
	return was_completed


## Ein Schritt. Der Zauber läuft ab dem Schritt nach seinem Beginn. Gibt den Schaden an der Figur
## zurück (tödlich, wenn der Zauber fertig wird).
func advance(delta_ms: float, may_begin: bool) -> float:
	_fight_ms += delta_ms
	if _cast == null:
		if may_begin and _is_due():
			_cast = AreaCast.create(_cast_config())
			_started = true
		return 0.0
	if not _cast.advance(delta_ms, true):
		return 0.0
	_completed = true
	_cast = AreaCast.create(_cast_config())
	return AreaCast.LETHAL_DAMAGE


func _is_due() -> bool:
	return _config.is_active() and _fight_ms >= _config.berserk_after_s * 1000.0


func _cast_config() -> AreaCastConfig:
	var cast_config := AreaCastConfig.new()
	cast_config.cast_duration_ms = _config.cast_s * 1000.0
	return cast_config
