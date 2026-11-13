class_name BoneCage
extends RefCounted
## Ein Knochengefängnis (PRD Boss3_Seelenhirte, Abschnitt 3.5): erst die Ansage über der Figur
## (folgt ihr, hält nicht fest), dann der geschlossene Käfig (hält die Figur, Ziel des Feuerballs),
## zuletzt nur noch der Zünder, wenn der Käfig zerstört oder verlassen ist. Zustand eines
## Echtzeit-Laufs; die `BoneCageAbility` führt ihn.

## Wo das Gefängnis steht.
enum State {
	## Der Boss zaubert, die Ansage folgt der Figur.
	CASTING,
	## Der Käfig ist zu; der Zünder läuft.
	CLOSED,
	## Der Käfig ist zerstört oder verlassen; nur der Zünder läuft noch.
	FUSE,
}

## Nummer des Käfigs (zugleich seine Ziel-Nummer).
var id: int
var state: State = State.CASTING
## Mitte der Ansage bzw. des Käfigs und des Einschlags (Arena-Einheiten).
var center: Vector2
var hp: float
var max_hp: float
## Wie lange der Boss noch zaubert, in Millisekunden.
var cast_remaining_ms: float
## Wie lange es bis zum Einschlag dauert, in Millisekunden (zählt ab dem Schließen).
var fuse_remaining_ms: float = 0.0


static func create(cage_id: int, cage_center: Vector2, cage_hp: float, cast_ms: float) -> BoneCage:
	assert(cage_hp > 0.0, "Ein Käfig hat Leben: %f" % cage_hp)
	var cage := BoneCage.new()
	cage.id = cage_id
	cage.center = cage_center
	cage.hp = cage_hp
	cage.max_hp = cage_hp
	cage.cast_remaining_ms = cast_ms
	return cage
