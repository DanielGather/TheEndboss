class_name CraftingState
extends RefCounted
## Der Teil des Spielstands, den Herstellen liest und schreibt (`SmithingCraftState` in
## smithingCraft.ts, dort ein `Pick` aus `skills`, `inventory`, `storageGrid` und `accountStats`
## von `ProgressionState`; der gehörte zum Tick und entfällt). Schmelzen und Schmieden nutzen
## dieselbe Klasse. In Phase 4b entsteht `SaveData` aus diesen Feldern plus Raster, Upgrades und
## Boss-Zählern.
##
## Die Funktionen in `SmithingCraft` und `SmeltingCraft` verändern ihn nie, `apply_*` gibt einen
## neuen zurück.

## Level und XP beider Skills.
var skills: SkillSet
## Menge je Item-ID im Mengen-Inventar (Rohstoffe und Barren).
var inventory: Dictionary[String, int] = {}
## Items im Lager (gefertigte Ausrüstung landet hier).
var storage_grid: Array[GridItemEntry] = []
## All-Time-Zähler; `equipment_crafted_count` liefert die Instanz-IDs gefertigter Stücke.
var account_stats: AccountStats


static func create(
	skill_set: SkillSet,
	quantities: Dictionary[String, int],
	storage_entries: Array[GridItemEntry],
	stats: AccountStats
) -> CraftingState:
	assert(skill_set != null, "Der Herstell-Zustand braucht einen Skill-Stand.")
	assert(stats != null, "Der Herstell-Zustand braucht die Account-Stats.")
	var state := CraftingState.new()
	state.skills = skill_set
	state.inventory = quantities
	state.storage_grid = storage_entries
	state.account_stats = stats
	return state
