class_name MagnetSpawnTimer
extends RefCounted
## Der Takt der Magnete (PRD_Magnet_Pickup 2.2): fällig nach `first_spawn_s` Sekunden Laufzeit, dann
## alle `interval_s` Sekunden. Liegen zum fälligen Zeitpunkt schon `max_on_field` Magnete im Feld,
## verfällt er (kein Nachholen); springt ein Schritt über mehrere Zeitpunkte, zählen sie als einer.
## Die Zeitpunkte werden aus ihrer Nummer gerechnet, nicht aufaddiert, damit sich über einen langen
## Lauf kein Rundungsfehler sammelt. Zustand eines Laufs, nie im Spielstand.

## Wie viele fällige Zeitpunkte schon vorbei sind (erschienen oder verfallen).
var _passed_count: int = 0


## Sagt, ob jetzt ein Magnet erscheint. `elapsed_s` ist die Laufzeit, `on_field_count` die Zahl der
## Magnete, die gerade im Feld liegen.
func advance(elapsed_s: float, on_field_count: int, config: MagnetPickupConfig) -> bool:
	if not config.enabled:
		return false
	if elapsed_s < _get_due_s(_passed_count, config):
		return false
	_passed_count = floori((elapsed_s - config.first_spawn_s) / config.interval_s) + 1
	return on_field_count < config.max_on_field


static func _get_due_s(due_index: int, config: MagnetPickupConfig) -> float:
	return config.first_spawn_s + due_index * config.interval_s
