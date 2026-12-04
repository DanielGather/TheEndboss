class_name BarrierDisplay
extends RefCounted
## Was die Anzeige der Barriere aus den Werten jedes Bildes liest (PRD Barriere, Schwarzglut und
## Verderben 4.3): den Füllstand, ob ein Treffer sie getroffen hat (Welle über die Hülle), ob sie
## gebrochen ist (Scherben) und ob sie sich danach von unten wieder aufbaut. Reine Entscheidung ohne
## Node; Leiste und Hülle zeigen nur, was hier steht.
##
## Ein niedrigeres Maximum, das die Barriere nur begrenzt (neue Endwerte), ist kein Treffer. Eine
## tote Figur zeigt keine Barriere (ein tödlicher Treffer geht an ihr vorbei, sie zerspringt nicht).

## Was seit dem letzten Bild passiert ist.
enum Cue { NONE, HIT, BROKEN }

## Kleiner als jede sichtbare Änderung (Rundung beim Aufladen).
const EPSILON: float = 0.0001

var _barrier: float = 0.0
var _max_barrier: float = 0.0
var _is_shown: bool = false
var _is_rebuilding: bool = false
var _has_reading: bool = false


## Liest die Werte dieses Bildes und sagt, was passiert ist.
func observe(barrier: float, max_barrier: float, is_alive: bool) -> Cue:
	var cue := _find_cue(barrier, max_barrier, is_alive)
	_barrier = barrier
	_max_barrier = max_barrier
	_has_reading = true
	_is_shown = is_alive and max_barrier > 0.0
	if cue == Cue.BROKEN:
		_is_rebuilding = true
	if not _is_shown or barrier >= max_barrier - EPSILON:
		_is_rebuilding = false
	return cue


## Gibt es etwas zu zeigen (eine Barriere an einer lebenden Figur, auch leer)?
func is_shown() -> bool:
	return _is_shown


## Der Füllstand, 0 bis 1.
func get_fraction() -> float:
	return clampf(_barrier / _max_barrier, 0.0, 1.0) if _max_barrier > 0.0 else 0.0


## Baut sie sich nach dem Brechen von unten wieder auf (bis sie voll ist)?
func is_rebuilding() -> bool:
	return _is_rebuilding


func _find_cue(barrier: float, max_barrier: float, is_alive: bool) -> Cue:
	if not _has_reading or not is_alive or max_barrier <= 0.0:
		return Cue.NONE
	if barrier >= _barrier - EPSILON:
		return Cue.NONE
	var is_only_limited := max_barrier < _max_barrier and barrier >= max_barrier - EPSILON
	if is_only_limited:
		return Cue.NONE
	return Cue.BROKEN if barrier <= EPSILON else Cue.HIT
