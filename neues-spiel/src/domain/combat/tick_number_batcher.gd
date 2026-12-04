class_name TickNumberBatcher
extends RefCounted
## Fasst die Zahlen von Takten (Brand, Feuerpfützen, Aschefelder) je Ziel für die Anzeige zusammen
## (PRD Elemente und Zustände 6.5, Etappe 7): Statt sechs winziger Zahlen je Brand erscheint eine
## Zahl je `interval_ms` mit der Summe. Summen, die gerundet 0 wären, erscheinen nicht. Nur Anzeige:
## Schaden, Lebensraub und Kills kommen weiter je Takt an. Die Zeit gibt der Aufrufer (Laufzeit des
## Dungeons, Kampfzeit des Bosses).

var _interval_ms: float = 0.0
var _smallest_shown_amount: float = 0.0
var _pending: Dictionary[int, BatchedNumber] = {}


## Eine fällige Zahl: wo (die letzte Stelle des Ziels) und wie viel (Summe der Takte).
class BatchedNumber:
	var position: Vector2 = Vector2.ZERO
	var amount: float = 0.0
	## Wann der erste Takt dieser Zahl kam (ms).
	var started_ms: float = 0.0


## `interval_ms`: so lange werden die Takte eines Ziels gesammelt (0 = jeder sofort);
## `smallest_shown_amount`: kleinere Summen erscheinen nicht.
static func create(interval_ms: float, smallest_shown_amount: float) -> TickNumberBatcher:
	var batcher := TickNumberBatcher.new()
	batcher._interval_ms = maxf(0.0, interval_ms)
	batcher._smallest_shown_amount = smallest_shown_amount
	return batcher


## Ein Takt am Ziel `target_id` an der Stelle `at` zur Zeit `now_ms`.
func add(target_id: int, at: Vector2, amount: float, now_ms: float) -> void:
	var batched: BatchedNumber = _pending.get(target_id)
	if batched == null:
		batched = BatchedNumber.new()
		batched.started_ms = now_ms
		_pending[target_id] = batched
	batched.position = at
	batched.amount += amount


## Die Zahlen, deren Intervall um ist; sie sind danach weg (zu kleine fallen still weg).
func take_due(now_ms: float) -> Array[BatchedNumber]:
	var due: Array[BatchedNumber] = []
	for target_id: int in _pending.keys():
		var batched := _pending[target_id]
		if now_ms - batched.started_ms < _interval_ms:
			continue
		_pending.erase(target_id)
		if batched.amount >= _smallest_shown_amount:
			due.append(batched)
	return due


## Wie viele Ziele gerade Takte sammeln.
func get_pending_count() -> int:
	return _pending.size()
