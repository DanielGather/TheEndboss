class_name EndlessContinuation
extends RefCounted
## "Endlos weiterspielen" (Wunsch von Daniel, aufbauend auf PRD_Dungeon_Skalierung 9): Ist die
## Endbedingung des Dungeons erfüllt (die Stufe ist geschafft), darf der Spieler weiterspielen,
## statt zu beenden. Der Lauf geht dann in den Endlos-Modus: Die Endbedingung gilt nicht mehr, nur
## noch der Tod beendet ihn, und ab diesem Zeitpunkt greift die Druckphase (Leben, Schaden und
## Credits wachsen exponentiell). Die Stufe zählt als geschafft. Dieser Baustein hält nur den
## Zustand der Entscheidung. Zustand eines Laufs, nie im Spielstand.

var _is_allowed: bool
var _is_continued: bool = false
var _is_declined: bool = false
var _started_at_sec: float = 0.0


## Der Zustand für diesen Dungeon (`allows_endless_continuation`).
static func create(dungeon: DungeonDef) -> EndlessContinuation:
	var continuation := EndlessContinuation.new()
	continuation._is_allowed = dungeon.allows_endless_continuation
	return continuation


## Soll dem Spieler das Weiterspielen angeboten werden? Wenn die Endbedingung erfüllt ist, der
## Dungeon es erlaubt und er sich noch nicht entschieden hat.
func should_offer(end_condition_is_met: bool) -> bool:
	return _is_allowed and end_condition_is_met and not _is_continued and not _is_declined


## Der Spieler spielt weiter; `elapsed_seconds` ist die Laufzeit in diesem Moment.
func accept(elapsed_seconds: float) -> void:
	_is_continued = true
	_started_at_sec = elapsed_seconds


## Der Spieler beendet den Lauf.
func decline() -> void:
	_is_declined = true


## Läuft der Lauf im Endlos-Modus?
func is_continued() -> bool:
	return _is_continued


## Die Laufzeit, ab der der Endlos-Modus gilt (nur mit `is_continued`).
func get_started_at_sec() -> float:
	return _started_at_sec
