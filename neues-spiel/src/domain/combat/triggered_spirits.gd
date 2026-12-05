class_name TriggeredSpirits
extends RefCounted
## Die zusätzlichen Glutgeister eines ausgelösten gebundenen Zaubers (PRD Zauber, Auslöser,
## Runenwörter 5.2: „ein zusätzlicher Geist für 6 s, höchstens 2 zusätzliche“), im Dungeon und im
## Boss-Kampf gleich: je Geist seine Restzeit. Ist die Höchstzahl erreicht, erneuert ein weiterer
## Auslöser den Geist, der als Nächstes erlöschen würde. Reine Zeit; wen die Geister treffen,
## entscheidet der Zauber der Glutgeister. Zustand eines Laufs bzw. Kampfs.

## Restzeit je Geist in Millisekunden.
var _remaining_ms: PackedFloat32Array = PackedFloat32Array()


## Ein Auslöser bringt einen Geist für `lifetime_ms`; bei `max_count` Geistern erneuert er den mit
## der kürzesten Restzeit.
func add(lifetime_ms: float, max_count: int) -> void:
	if max_count <= 0:
		return
	if _remaining_ms.size() < max_count:
		_remaining_ms.append(lifetime_ms)
		return
	var shortest := 0
	for index in _remaining_ms.size():
		if _remaining_ms[index] < _remaining_ms[shortest]:
			shortest = index
	_remaining_ms[shortest] = lifetime_ms


## Ein Bild: Die Zeit läuft, abgelaufene Geister erlöschen.
func advance(delta_ms: float) -> void:
	var still_alive := PackedFloat32Array()
	for remaining in _remaining_ms:
		if remaining - delta_ms > 0.0:
			still_alive.append(remaining - delta_ms)
	_remaining_ms = still_alive


## Wie viele zusätzliche Geister gerade leben.
func get_count() -> int:
	return _remaining_ms.size()
