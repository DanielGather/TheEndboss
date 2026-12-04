class_name EmberBeamChannel
extends RefCounted
## Takt, Würfe und Aufheizen eines Glutstrahls (PRD Zauber, Auslöser, Runenwörter 4.2 und 4.5), im
## Dungeon (`EmberBeamStartSpell`) und im Boss-Kampf (`EmberBeamArenaSpell`) gleich. Reine Zeit:
## Wen der Strahl trifft und wie hart, entscheidet der Zauber; hier steht, wie viele Takte fällig
## sind, wie viele Würfe beginnen und wie heiß der Strahl auf seinem Ziel ist. Zustand eines Laufs
## bzw. Kampfs.
##
## - Brennt der Strahl an, trifft der erste Takt sofort; danach je `tick_interval_ms`, die Restzeit
##   läuft weiter (so bleibt der Takt auch bei Bildern, die nicht aufgehen, genau).
## - Ein Wurf ist jede volle Sekunde, die der Strahl brennt: Der erste beginnt beim Anbrennen, jeder
##   weitere nach 1000 ms (Aderlass, „jeder n-te Wurf“, Blinkfeuer).
## - Aufheizen: Je `heat_step_ms` auf demselben Ziel (mit Bündelung schneller) eine Stufe mehr
##   Schaden, höchstens `heat_max_percent`. Ein neues Ziel beginnt bei 0, Ausgehen (kein Ziel,
##   Loslassen) setzt alles zurück.

## So lange dauert ein Wurf des Strahls in Millisekunden (PRD 4.5: „jede volle Sekunde“); kein
## Spielwert, sondern die Bedeutung des Worts.
const CAST_MS: float = 1000.0

var _config: EmberBeamConfig
## Das Ziel des Strahls (Kennung des Gegners bzw. des Ziels der Arena); leer = er brennt nicht.
var _target_key: String = ""
## Wie lange er schon auf diesem Ziel brennt, mal dem Tempo des Aufheizens.
var _heat_ms: float = 0.0
## Zeit seit dem letzten Takt und seit dem Beginn des laufenden Wurfs.
var _since_tick_ms: float = 0.0
var _since_cast_ms: float = 0.0


static func create(config: EmberBeamConfig) -> EmberBeamChannel:
	var channel := EmberBeamChannel.new()
	channel._config = config
	return channel


## Ein Bild auf dem Ziel `target_key` (leer: kein Ziel, der Strahl geht aus). Gibt zurück, was in
## diesem Bild fällig ist: Takte und begonnene Würfe.
func advance(
	delta_ms: float, target_key: String, tick_interval_ms: float, heat_rate: float
) -> Step:
	var step := Step.new()
	if target_key.is_empty():
		stop()
		return step
	if _target_key.is_empty():
		_since_tick_ms = tick_interval_ms
		_since_cast_ms = CAST_MS
		_heat_ms = 0.0
	else:
		_heat_ms = 0.0 if target_key != _target_key else _heat_ms + delta_ms * heat_rate
		_since_tick_ms += delta_ms
		_since_cast_ms += delta_ms
	_target_key = target_key
	var interval := maxf(1.0, tick_interval_ms)
	while _since_tick_ms >= interval:
		_since_tick_ms -= interval
		step.tick_count += 1
	while _since_cast_ms >= CAST_MS:
		_since_cast_ms -= CAST_MS
		step.started_casts += 1
	return step


## Der Strahl geht aus: Takt, Wurf und Aufheizen beginnen beim nächsten Anbrennen von vorn.
func stop() -> void:
	_target_key = ""
	_heat_ms = 0.0
	_since_tick_ms = 0.0
	_since_cast_ms = 0.0


## Brennt der Strahl gerade?
func is_burning() -> bool:
	return not _target_key.is_empty()


## Das Ziel, auf dem er brennt; leer, wenn nicht.
func get_target_key() -> String:
	return _target_key


## Der Zuschlag des Aufheizens als Anteil (0,3 = +30 %).
func get_heat_bonus() -> float:
	var steps := floorf(_heat_ms / _config.heat_step_ms)
	return minf(steps * _config.heat_step_percent, _config.heat_max_percent) / 100.0


## Wie heiß der Strahl ist, von 0 (kalt) bis 1 (voll aufgeheizt), für die Anzeige.
func get_heat_fraction() -> float:
	return get_heat_bonus() * 100.0 / _config.heat_max_percent


## Was ein Bild fällig macht.
class Step:
	extends RefCounted
	## Fällige Takte (je einer ein Treffer).
	var tick_count: int = 0
	## Würfe, die in diesem Bild beginnen (beim Anbrennen und je volle Sekunde einer).
	var started_casts: int = 0
