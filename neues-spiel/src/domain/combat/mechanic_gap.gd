class_name MechanicGap
extends RefCounted
## Die Abstandsregel des Seelenhirten (PRD Boss3_Seelenhirte, Abschnitt 3.7): Nach dem Start einer
## großen Mechanik (Knochengefängnis, Seelenflut) startet `gap_s` lang keine andere; die wartende
## startet, sobald die Zeit um ist. Zustand eines Echtzeit-Laufs.

var _gap_ms: float
## Seit dem letzten Start, in Millisekunden (`INF`: noch keiner).
var _ms_since_start: float = INF


static func create(gap_s: float) -> MechanicGap:
	var gap := MechanicGap.new()
	gap._gap_ms = gap_s * 1000.0
	return gap


## Eine große Mechanik hat gerade begonnen.
func register_start() -> void:
	_ms_since_start = 0.0


## Lässt Zeit vergehen.
func advance(delta_ms: float) -> void:
	_ms_since_start += delta_ms


## Darf jetzt eine große Mechanik starten?
func allows_start() -> bool:
	return _ms_since_start >= _gap_ms
