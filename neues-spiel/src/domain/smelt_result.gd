class_name SmeltResult
extends Outcome
## Erfolg von `SmelterCraft.smelt`: mindestens ein Barren ist entstanden. Der Zustand danach, die
## Ereignisse für die Oberfläche und warum das Schmelzen aufgehört hat, wenn es nicht von selbst
## fertig war.

## Der Zustand nach dem Schmelzen. Der übergebene Zustand bleibt unverändert.
var state: CraftingState
## `CRAFTED` je Barren-Rezept und, wenn ein Level erreicht wurde, `LEVEL_UP`.
var events: Array[GameEvent] = []
## Wie viele Barren entstanden sind (mindestens 1).
var ingots_made: int
## Warum es vor dem Wunsch aufhörte: `SMELTER_OUTPUT_FULL` (die Ausgabe war voll). Leer, wenn die
## gewünschte Zahl erreicht ist oder kein Erz mehr da war.
var stop_code: String = ""


func _init() -> void:
	super(true, "", "")


static func create(
	new_state: CraftingState, new_events: Array[GameEvent], made: int, reason_code: String
) -> SmeltResult:
	assert(new_state != null, "Ein Ergebnis braucht den neuen Zustand.")
	assert(made >= 1, "Ein Erfolg hat mindestens einen Barren: %d" % made)
	var result := SmeltResult.new()
	result.state = new_state
	result.events = new_events
	result.ingots_made = made
	result.stop_code = reason_code
	return result
