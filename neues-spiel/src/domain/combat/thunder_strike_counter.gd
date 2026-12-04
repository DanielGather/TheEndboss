class_name ThunderStrikeCounter
extends RefCounted
## Zählt die Treffer für Donnerschlag (`ThunderStrikeRule`, PRD Berufungen und Passivbaum 4.3):
## Jeder n-te Treffer ruft einen Blitzschlag, höchstens `max_per_second` in jeder Sekunde (gleitend:
## die letzten Schläge der vergangenen 1000 ms zählen). Ist die Grenze erreicht, bleibt der Zähler
## voll und der nächste Treffer, für den wieder Platz ist, ruft den Schlag. Wer zählt, entscheidet
## der Aufrufer (Treffer mit Schaden, keine Takte, keine Blitzschläge). Zustand eines Laufs oder
## Kampfs.

const WINDOW_MS: float = 1000.0

var _rule: ThunderStrikeRule = null
var _hits: int = 0
var _recent_strikes_ms: Array[float] = []


## Ohne `rule` (`null`) ruft nie ein Treffer einen Schlag.
static func create(rule: ThunderStrikeRule) -> ThunderStrikeCounter:
	var counter := ThunderStrikeCounter.new()
	counter._rule = rule
	return counter


## Zählt einen Treffer zur Zeit `now_ms`. true = dieser Treffer ruft den Blitzschlag.
func count_hit(now_ms: float) -> bool:
	if _rule == null:
		return false
	_hits = mini(_hits + 1, _rule.every_nth_hit)
	if _hits < _rule.every_nth_hit:
		return false
	while not _recent_strikes_ms.is_empty() and _recent_strikes_ms[0] <= now_ms - WINDOW_MS:
		_recent_strikes_ms.pop_front()
	if _recent_strikes_ms.size() >= _rule.max_per_second:
		return false
	_recent_strikes_ms.append(now_ms)
	_hits = 0
	return true
