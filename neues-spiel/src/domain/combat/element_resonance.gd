class_name ElementResonance
extends RefCounted
## Die Zeichen von Gleichklang (`ElementResonanceRule`) an den Zielen eines Laufs oder Kampfs: je
## Ziel das Element des letzten Treffers mit Element und bis wann es gilt. Ein Treffer liest zuerst
## das Zeichen (Faktor auf seinen Schaden) und zeichnet dann neu. Ohne Regel immer 1. Zeit kommt
## als Parameter (Regel 5).

## Ab so vielen Zeichen werden abgelaufene weggeräumt (Speicher, keine Spielregel).
const _CLEANUP_SIZE: int = 256

var _rule: ElementResonanceRule = null
## Ziel → sein Zeichen.
var _marks: Dictionary[String, Mark] = {}


## Das Zeichen an einem Ziel.
class Mark:
	var element: Element.Kind
	## Bis zu dieser Zeit (Millisekunden der Uhr des Aufrufers) gilt es.
	var expires_ms: float


## `rule` = `null`: Gleichklang wirkt nicht.
static func create(rule: ElementResonanceRule) -> ElementResonance:
	var resonance := ElementResonance.new()
	resonance._rule = rule
	return resonance


## Faktor auf einen Treffer mit `element` am Ziel `target_key` zur Zeit `now_ms`; danach trägt
## das Ziel das Zeichen dieses Elements. Ohne Element (NONE) 1 und kein Zeichen.
func take_factor(target_key: String, element: Element.Kind, now_ms: float) -> float:
	if _rule == null or element == Element.Kind.NONE:
		return 1.0
	var factor := 1.0
	var mark: Mark = _marks.get(target_key)
	if mark != null and now_ms < mark.expires_ms:
		factor = _rule.get_factor(mark.element, element)
	if _marks.size() >= _CLEANUP_SIZE:
		_forget_expired(now_ms)
	var new_mark := Mark.new()
	new_mark.element = element
	new_mark.expires_ms = now_ms + _rule.duration_ms
	_marks[target_key] = new_mark
	return factor


func _forget_expired(now_ms: float) -> void:
	for target_key: String in _marks.keys():
		if now_ms >= _marks[target_key].expires_ms:
			_marks.erase(target_key)
