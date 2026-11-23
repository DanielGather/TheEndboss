class_name ForgeResult
extends Outcome
## Erfolg von `ForgeCraft.forge`: Das Stück liegt in der Ausgabe der Schmiede. Der Zustand danach,
## die Ereignisse für die Oberfläche, die Instanz-ID und die gewürfelte Qualität des Stücks.

## Der Zustand nach dem Schmieden. Der übergebene Zustand bleibt unverändert.
var state: CraftingState
## `CRAFTED` und, wenn ein Level erreicht wurde, `LEVEL_UP`.
var events: Array[GameEvent] = []
## Die Instanz-ID des neuen Stücks (`crafted-<n>`).
var instance_id: String
## Die Qualitätsstufe des Stücks.
var tier: ItemQuality.Tier = ItemQuality.Tier.NORMAL
## Was eine Essenz dem Stück gebracht hat (Veredelung, Extra-Sockel); `null` = nichts.
var refinement: ItemRefinement = null


func _init() -> void:
	super(true, "", "")


static func create(
	new_state: CraftingState,
	new_events: Array[GameEvent],
	crafted_instance_id: String,
	rolled_tier: ItemQuality.Tier,
	rolled_refinement: ItemRefinement = null
) -> ForgeResult:
	assert(new_state != null, "Ein Ergebnis braucht den neuen Zustand.")
	assert(not crafted_instance_id.is_empty(), "Ein Ergebnis braucht die ID des Stücks.")
	var result := ForgeResult.new()
	result.state = new_state
	result.events = new_events
	result.instance_id = crafted_instance_id
	result.tier = rolled_tier
	result.refinement = rolled_refinement
	return result
