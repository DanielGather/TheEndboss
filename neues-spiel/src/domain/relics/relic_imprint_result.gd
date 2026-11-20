class_name RelicImprintResult
extends Outcome
## Ergebnis von Prägen, Umprägen oder Leeren: der neue Spielstand und die Ereignisse (Level-up des
## Juweliers).

var save_data: SaveData
var events: Array[GameEvent] = []


func _init() -> void:
	super(true, "", "")


static func create(new_save_data: SaveData, new_events: Array[GameEvent]) -> RelicImprintResult:
	var result := RelicImprintResult.new()
	result.save_data = new_save_data
	result.events = new_events
	return result
