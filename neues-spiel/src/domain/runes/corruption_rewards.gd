class_name CorruptionRewards
extends RefCounted
## Schildfunke und Blutquell (PRD Barriere/Schwarzglut/Verderben 6.4) in einem Lauf oder Kampf:
## Jeder Auslöser (im Dungeon ein Kill des Zaubers, im Boss-Kampf jeder Krit) gibt Barriere zurück
## bzw. heilt, höchstens so oft je Sekunde, wie die Form sagt (gleitendes Fenster über die Lauf-
## bzw. Kampfzeit, kein `Time`). Die Wirkung sammelt sich, bis `pay_out` sie an der Figur ausführt.
## Zustand eines Laufs oder Kampfs.

## Das Fenster für „je Sekunde“ in Millisekunden (kein Spielwert).
const WINDOW_MS: float = 1000.0

var _heal_times_ms: Array[float] = []
var _barrier_times_ms: Array[float] = []
var _pending_heal_share: float = 0.0
var _pending_barrier_share: float = 0.0


## Ein Auslöser zur Zeit `now_ms` (Lauf- oder Kampfzeit).
func trigger(shape: CorruptionShape, now_ms: float) -> void:
	if shape.heal_per_trigger > 0.0:
		if _take_slot(_heal_times_ms, shape.heal_triggers_per_second, now_ms):
			_pending_heal_share += shape.heal_per_trigger
	if shape.barrier_per_trigger > 0.0:
		if _take_slot(_barrier_times_ms, shape.barrier_triggers_per_second, now_ms):
			_pending_barrier_share += shape.barrier_per_trigger


## Führt das Gesammelte an der Figur aus: Blutquell heilt (`PlayerVitals.heal`, mal
## `healing_factor`, z. B. der Heilungsminderung des Bosses), Schildfunke füllt die Barriere (ohne
## Barriere nichts). Gibt die tatsächliche Heilung zurück.
func pay_out(vitals: PlayerVitals, healing_factor: float = 1.0) -> float:
	var healed := 0.0
	if _pending_heal_share > 0.0:
		healed = vitals.heal(
			vitals.max_hp * _pending_heal_share * healing_factor, PlayerVitals.SOURCE_BLOOD_SPRING
		)
	if _pending_barrier_share > 0.0:
		vitals.restore_barrier(vitals.max_barrier * _pending_barrier_share)
	_pending_heal_share = 0.0
	_pending_barrier_share = 0.0
	return healed


## Ist im Fenster bis `now_ms` noch ein Auslöser frei? Dann zählt er.
func _take_slot(times_ms: Array[float], max_per_second: int, now_ms: float) -> bool:
	while not times_ms.is_empty() and times_ms[0] <= now_ms - WINDOW_MS:
		times_ms.pop_front()
	if times_ms.size() >= max_per_second:
		return false
	times_ms.append(now_ms)
	return true
