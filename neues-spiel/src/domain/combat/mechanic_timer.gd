class_name MechanicTimer
extends RefCounted
## Der Takt einer Mechanik in einer Phase: erstes Mal nach `first_ms`, danach alle `interval_ms`,
## höchstens `max_count` Mal (0 = unbegrenzt).

var _remaining_ms: float
var _interval_ms: float
var _max_count: int
var _count: int = 0


static func create(first_s: float, interval_s: float, max_count: int = 0) -> MechanicTimer:
	assert(interval_s > 0.0, "Der Abstand ist größer als 0.")
	var timer := MechanicTimer.new()
	timer._remaining_ms = first_s * 1000.0
	timer._interval_ms = interval_s * 1000.0
	timer._max_count = max_count
	return timer


## Lässt Zeit vergehen. `true`, wenn die Mechanik jetzt beginnt.
func advance(delta_ms: float) -> bool:
	if is_spent():
		return false
	_remaining_ms -= delta_ms
	if _remaining_ms > 0.0:
		return false
	_remaining_ms += _interval_ms
	_count += 1
	return true


## Kommt sie in dieser Phase nicht mehr?
func is_spent() -> bool:
	return _max_count > 0 and _count >= _max_count


## Wie lange es bis zum nächsten Mal dauert, in Millisekunden; -1 = gar nicht mehr.
func get_remaining_ms() -> float:
	return -1.0 if is_spent() else _remaining_ms
