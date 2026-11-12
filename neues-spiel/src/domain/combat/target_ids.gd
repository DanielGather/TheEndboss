class_name TargetIds
extends RefCounted
## Ein Zähler für die Nummern der Ziele eines Bosses (Opferseelen, Anker, später Käfig und
## Schildträger): Jedes Ziel bekommt eine eigene Nummer, damit der Boss Treffer eindeutig zuordnet.
## Die Nummer des Bosses selbst (0) vergibt er nie.

var _next_id: int = 1


## Die nächste freie Nummer.
func take() -> int:
	var id := _next_id
	_next_id += 1
	return id
