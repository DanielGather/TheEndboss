class_name SpreadDamage
extends RefCounted
## Schaden, der sich über Zeit verteilt (Schlüsselknoten Kaltes Blut, `DamageOverTimeIntakeRule`):
## Jeder Treffer wird zu einem Posten, der über seine Dauer gleichmäßig fällig wird. `PlayerVitals`
## holt je Bild ab, was fällig ist. Zustand eines Laufs oder Kampfs.

var _portions: Array[Portion] = []


## Ein Treffer, der noch nicht ganz angekommen ist.
class Portion:
	## Schaden je Millisekunde.
	var per_ms: float
	## Wie lange er noch fällig wird.
	var remaining_ms: float


## Verteilt `amount` gleichmäßig über `spread_ms` Millisekunden.
func add(amount: float, spread_ms: float) -> void:
	if amount <= 0.0 or spread_ms <= 0.0:
		return
	var portion := Portion.new()
	portion.per_ms = amount / spread_ms
	portion.remaining_ms = spread_ms
	_portions.append(portion)


## Der Schaden, der in diesen `delta_ms` Millisekunden fällig wird; Erledigtes fällt weg.
func take_due(delta_ms: float) -> float:
	var due := 0.0
	var open: Array[Portion] = []
	for portion in _portions:
		var step_ms := minf(delta_ms, portion.remaining_ms)
		due += portion.per_ms * step_ms
		portion.remaining_ms -= step_ms
		if portion.remaining_ms > 0.0:
			open.append(portion)
	_portions = open
	return due


## Der Schaden, der noch kommt.
func get_pending() -> float:
	var pending := 0.0
	for portion in _portions:
		pending += portion.per_ms * portion.remaining_ms
	return pending


## Vergisst alles, was noch kommen würde (Wiederbelebung).
func clear() -> void:
	_portions.clear()
