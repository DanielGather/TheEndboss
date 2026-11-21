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
## Alles, was der Spieler besitzt: Material liegt als Stapel in Taschen und Lager, gefertigte
## Ausrüstung landet im Lager.
var holdings: ItemHoldings
## All-Time-Zähler; `equipment_crafted_count` liefert die Instanz-IDs gefertigter Stücke.
var account_stats: AccountStats
## Qualitätsstufe je Item-Instanz (wie SaveData.item_qualities); fehlend = Normal.
var item_qualities: Dictionary[String, int] = {}
## Kunstwerk-Effekt je Item-Instanz (wie SaveData.item_artwork_effects).
var item_artwork_effects: Dictionary[String, String] = {}
## Mitleids-Zähler je Beruf (wie SaveData.quality_pity).
var quality_pity: Dictionary[Skills.SkillType, int] = {}
## Gewürfelter Typ je Rahmen (wie `MetaProgressionState.frame_types`).
var frame_types: Dictionary[String, String] = {}


static func create(
	skill_set: SkillSet,
	item_holdings: ItemHoldings,
	stats: AccountStats,
	qualities: Dictionary[String, int] = {},
	artwork_effects: Dictionary[String, String] = {},
	pity_counters: Dictionary[Skills.SkillType, int] = {},
	frame_type_ids: Dictionary[String, String] = {}
) -> CraftingState:
	assert(skill_set != null, "Der Herstell-Zustand braucht einen Skill-Stand.")
	assert(item_holdings != null, "Der Herstell-Zustand braucht den Besitz.")
	assert(stats != null, "Der Herstell-Zustand braucht die Account-Stats.")
	var state := CraftingState.new()
	state.skills = skill_set
	state.holdings = item_holdings
	state.account_stats = stats
	state.item_qualities = qualities
	state.item_artwork_effects = artwork_effects
	state.quality_pity = pity_counters
	state.frame_types = frame_type_ids
	return state
