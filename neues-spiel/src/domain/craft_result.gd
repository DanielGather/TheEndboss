class_name CraftResult
extends RefCounted
## Ergebnis von `SmithingCraft.apply_smithing_craft` und `SmeltingCraft.apply_smelting_craft`
## (`SmithingCraftResult` in smithingCraft.ts): der neue Zustand und die Ereignisse für die UI.

## Der Zustand nach dem Herstellen. Der übergebene Zustand bleibt unverändert.
var state: CraftingState
## `CRAFTED` und, wenn ein Level erreicht wurde, `LEVEL_UP` (in dieser Reihenfolge).
var events: Array[GameEvent] = []


static func create(new_state: CraftingState, new_events: Array[GameEvent]) -> CraftResult:
	assert(new_state != null, "Ein Ergebnis braucht den neuen Zustand.")
	var result := CraftResult.new()
	result.state = new_state
	result.events = new_events
	return result
