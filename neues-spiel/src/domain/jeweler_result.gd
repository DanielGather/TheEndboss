class_name JewelerResult
extends Outcome
## Erfolg von `JewelerCraft.craft`: Das Stück liegt in der Ausgabe der Juwelier-Station. Der Zustand
## danach, die Ereignisse für die Oberfläche, die Instanz-ID und der gewürfelte Typ des Rahmens.

## Der Zustand nach dem Herstellen. Der übergebene Zustand bleibt unverändert.
var state: CraftingState
## `CRAFTED` für das hergestellte Stück.
var events: Array[GameEvent] = []
## Die Instanz-ID des neuen Stücks (`crafted-<n>`).
var instance_id: String
## Der gewürfelte Typ eines Rahmens (PRD_Rahmen_Umrandung 3.2); leer bei Schmuck.
var frame_type_id: String = ""


func _init() -> void:
	super(true, "", "")


static func create(
	new_state: CraftingState, new_events: Array[GameEvent], crafted_instance_id: String
) -> JewelerResult:
	assert(new_state != null, "Ein Ergebnis braucht den neuen Zustand.")
	assert(not crafted_instance_id.is_empty(), "Ein Ergebnis braucht die ID des Stücks.")
	var result := JewelerResult.new()
	result.state = new_state
	result.events = new_events
	result.instance_id = crafted_instance_id
	result.frame_type_id = new_state.frame_types.get(crafted_instance_id, "")
	return result
