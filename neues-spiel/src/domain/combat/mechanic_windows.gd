class_name MechanicWindows
extends RefCounted
## Die gefährlichen Fenster der großen Mechaniken des Archivars (PRD Boss4_Archivar, Abschnitt
## 5.12): Zwischen zwei Fenstern liegt ein Mindestabstand. Zeiten in Millisekunden seit
## Phasenbeginn.

var _gap_ms: float
## Je Fenster Anfang und Ende.
var _reserved: Array[Vector2] = []


static func create(gap_s: float) -> MechanicWindows:
	var windows := MechanicWindows.new()
	windows._gap_ms = gap_s * 1000.0
	return windows


## Hält dieses Fenster zu allen anderen den Abstand?
func allows(start_ms: float, end_ms: float) -> bool:
	for window in _reserved:
		if start_ms < window.y + _gap_ms and end_ms > window.x - _gap_ms:
			return false
	return true


func reserve(start_ms: float, end_ms: float) -> void:
	_reserved.append(Vector2(start_ms, end_ms))
