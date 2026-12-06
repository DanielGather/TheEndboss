class_name CraftingState
extends RefCounted
## Der Teil des Spielstands, den Herstellen liest und schreibt (`SmithingCraftState` in
## smithingCraft.ts, dort ein `Pick` aus `skills`, `inventory`, `storageGrid` und `accountStats`
## von `ProgressionState`; der gehörte zum Tick und entfällt). Schmelzen, Juwelier und Einschmelzen
## nutzen dieselbe Klasse. Berufs-Level gibt es nicht mehr (Daniel, 06.12.2026); was ein Rezept
## freischaltet, liest `Eligibility` aus `dungeon_progress` und `boss_records`.
##
## Die Funktionen in `SmeltingCraft`, `JewelcraftingCraft` und `ItemSalvage` verändern ihn nie,
## `apply_*` gibt einen neuen zurück (`derive`).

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
## Fortschritt je Dungeon (wie SaveData.dungeon_progress); nur gelesen, für die Freischaltung der
## Rezepte.
var dungeon_progress: Dictionary[String, DungeonProgressEntry] = {}
## Rekord je Boss (wie SaveData.boss_records); nur gelesen, für die Freischaltung der Rezepte.
var boss_records: Dictionary[String, BossRecord] = {}


static func create(
	item_holdings: ItemHoldings,
	stats: AccountStats,
	qualities: Dictionary[String, int] = {},
	artwork_effects: Dictionary[String, String] = {},
	pity_counters: Dictionary[Skills.SkillType, int] = {},
	frame_type_ids: Dictionary[String, String] = {},
	progress_by_dungeon: Dictionary[String, DungeonProgressEntry] = {},
	records_by_boss: Dictionary[String, BossRecord] = {}
) -> CraftingState:
	assert(item_holdings != null, "Der Herstell-Zustand braucht den Besitz.")
	assert(stats != null, "Der Herstell-Zustand braucht die Account-Stats.")
	var state := CraftingState.new()
	state.holdings = item_holdings
	state.account_stats = stats
	state.item_qualities = qualities
	state.item_artwork_effects = artwork_effects
	state.quality_pity = pity_counters
	state.frame_types = frame_type_ids
	state.dungeon_progress = progress_by_dungeon
	state.boss_records = records_by_boss
	return state


## Der Zustand nach einer Aktion: die genannten Teile neu, Fortschritt und Boss-Rekorde von
## diesem übernommen (sie ändert kein Herstellen; ein Folgeschritt braucht sie wieder).
func derive(
	item_holdings: ItemHoldings,
	stats: AccountStats,
	qualities: Dictionary[String, int],
	artwork_effects: Dictionary[String, String],
	pity_counters: Dictionary[Skills.SkillType, int],
	frame_type_ids: Dictionary[String, String]
) -> CraftingState:
	return CraftingState.create(
		item_holdings,
		stats,
		qualities,
		artwork_effects,
		pity_counters,
		frame_type_ids,
		dungeon_progress,
		boss_records
	)
