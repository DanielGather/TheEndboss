class_name SupportTriggerState
extends RefCounted
## Die auslösenden Unterstützungs-Runen im Kampf (PRD Zauber, Auslöser, Runenwörter 5.4, Etappe
## 11): die Obergrenzen je Sekunde von Widerhall und Todesfunke (gleitendes Fenster über die Lauf-
## bzw. Kampfzeit, wie `CorruptionRewards`) und der Zähler der Würfe für Überladung (wie das „jeder
## n-te Wurf“ der Meisterschaften: Die Werte des nächsten Wurfs wissen, ob er der n-te ist). Reine
## Regel (Regel 5), die Zeit kommt als Parameter. Zustand eines Laufs oder Kampfs.

## Das Fenster für „je Sekunde“ in Millisekunden (kein Spielwert).
const WINDOW_MS: float = 1000.0

var _reverb_times_ms: Array[float] = []
var _spark_times_ms: Array[float] = []
var _cast_count: int = 0


## Darf ein Krit zur Zeit `now_ms` widerhallen? Dann zählt er für die Obergrenze.
func take_reverb(shape: SupportTriggerShape, now_ms: float) -> bool:
	return shape.has_reverb() and _take_slot(_reverb_times_ms, shape.reverb_per_second, now_ms)


## Darf ein Kill zur Zeit `now_ms` eine Nova auslösen? Dann zählt er für die Obergrenze.
func take_spark(shape: SupportTriggerShape, now_ms: float) -> bool:
	return shape.has_death_spark() and _take_slot(_spark_times_ms, shape.spark_per_second, now_ms)


## Ist der nächste Wurf überladen (der n-te)?
func is_next_overcharged(shape: SupportTriggerShape) -> bool:
	return shape.has_overcharge() and (_cast_count + 1) % shape.overcharge_every == 0


## Ein Wurf des Hauptzaubers.
func count_cast() -> void:
	_cast_count += 1


func _take_slot(times_ms: Array[float], max_per_second: int, now_ms: float) -> bool:
	while not times_ms.is_empty() and times_ms[0] <= now_ms - WINDOW_MS:
		times_ms.pop_front()
	if times_ms.size() >= max_per_second:
		return false
	times_ms.append(now_ms)
	return true
