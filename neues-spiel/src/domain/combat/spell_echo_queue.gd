class_name SpellEchoQueue
extends RefCounted
## Würfe, die nach einer Wartezeit ein zweites Mal kommen (Schlüsselknoten Zauberecho,
## `SpellEchoRule`): Der Zaubernde legt den zweiten Wurf als Aufruf ab, `advance` ruft ihn, wenn
## seine Zeit gekommen ist, in der Reihenfolge des Ablegens. Zustand eines Laufs oder Kampfs.

var _echoes: Array[Echo] = []


## Ein wartender zweiter Wurf.
class Echo:
	var remaining_ms: float
	var release: Callable


## Ruft `release` nach `delay_ms` Millisekunden (gezählt mit `advance`).
func add(delay_ms: float, release: Callable) -> void:
	var echo := Echo.new()
	echo.remaining_ms = delay_ms
	echo.release = release
	_echoes.append(echo)


## Lässt Zeit vergehen und ruft die fälligen Würfe.
func advance(delta_ms: float) -> void:
	if _echoes.is_empty():
		return
	var due: Array[Echo] = []
	var waiting: Array[Echo] = []
	for echo in _echoes:
		echo.remaining_ms -= delta_ms
		if echo.remaining_ms <= 0.0:
			due.append(echo)
		else:
			waiting.append(echo)
	_echoes = waiting
	for echo in due:
		echo.release.call()


## Wie viele Würfe noch warten.
func get_waiting_count() -> int:
	return _echoes.size()


## Vergisst alle wartenden Würfe (Zauberwechsel).
func clear() -> void:
	_echoes.clear()
