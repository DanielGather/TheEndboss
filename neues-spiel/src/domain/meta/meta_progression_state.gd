class_name MetaProgressionState
extends RefCounted
## Die Meta-Progression des Charakters (Charakter-Level und Passivbaum, seit 15.11.2026; vorher die
## Account-Meilensteine): die Gesamt-Kills über alle Läufe und Kämpfe, aus denen das Level kommt
## (`CharacterLevel`), und die vergebenen Knoten des Passivbaums. Freie Punkte stehen nicht hier,
## sie ergeben sich aus Level und Knoten (`PassiveAllocation.get_available_points`). Dazu seit
## Schema 16 die Zähler des Pech-Ausgleichs der Beute und seit Schema 17 der Merker, ob das erste
## Eisenerz gefunden ist (PRD_Beute_Fortschrittskette 5 und 6); sie stehen hier statt als eigene
## Felder im `SaveData`, weil sie wie Level und Baum über alle Läufe gelten. Seit Schema 19 der
## Bestand an Verbrauchsgütern und der Merker des ersten Fundes (PRD_Verbrauchsgueter_Verbannen 4.3,
## 9; `SaveData` ist an der gdlint-Grenze); beide Resets leeren den Bestand wie das Inventar
## (`MetaProgressionReset`). Seit Schema 20 die Relikte (`RelicHoldings`, PRD_Sockel_Praegen 10),
## seit Schema 21 die gewürfelten Typen der Rahmen (PRD_Rahmen_Umrandung 5), seit Schema 22 die
## Veredelung und Extra-Sockel je Stück (PRD Essenzen 5), seit Schema 23 Gold und Ausbauten
## (`EconomyState`, PRD Gold 5), seit Schema 27 die Runen in den Stäben (`StaffRunes`), seit
## Schema 28 die verderbten Runen (`CorruptedRunes`, PRD Barriere/Schwarzglut/Verderben 6.6), seit
## Schema 29 die Berufung (`VocationState`, PRD Berufungen und Passivbaum 4.1), seit Schema 31 die
## Meisterschaften des Passivbaums (PRD Berufungen und Passivbaum 5.4), seit Schema 34 die bekannten
## Runenwörter (PRD Zauber, Auslöser, Runenwörter 6.2).
## Nach `create` nie verändert; jede Änderung gibt ein neues Objekt zurück.

## Gesamt-Kills (alle Fähigkeiten, Dungeon und Boss). Sinkt nie (außer bei einem Reset).
var total_kill_count: int
## Die vergebenen Knoten des Passivbaums (ohne den Start). Ob sie zum Baum passen, prüft
## `PassiveAllocation.keep_connected` beim Lesen im `GameState`.
var passive_node_ids: PackedStringArray = PackedStringArray()
## Fehlversuche je Schlüssel des Pech-Ausgleichs (nur Regeln mit `persistent`). Ob es die Regel
## noch gibt, prüft `PityState.create`; ein Schlüssel ohne Eintrag steht auf 0.
var loot_pity: Dictionary[String, int] = {}
## Ist das erste Eisenerz schon gefunden (der Einmal-Hinweis gezeigt)?
var first_iron_found: bool = false
## Der Bestand an Verbrauchsgütern (ID -> Anzahl über 0). Ob es die IDs gibt, prüft
## `SaveContentCheck`.
var consumables: Dictionary[String, int] = {}
## Ist das erste Verbrauchsgut schon gefunden (der Einmal-Hinweis gezeigt)?
var first_consumable_found: bool = false
## Würfe der Relikte im Lager, geprägte Relikte je Item, wartende Funde.
var relics: RelicHoldings = RelicHoldings.create_empty()
## Der gewürfelte Typ je Rahmen (Instanz-ID -> `FrameTypeDef.id`). Ein Rahmen ohne Eintrag hat den
## festen Typ aus seiner Instanz-ID (`FrameTypeRoll.resolve`).
var frame_types: Dictionary[String, String] = {}
## Was Essenzen den Stücken gebracht haben (Instanz-ID -> `ItemRefinement`).
var item_refinements: Dictionary[String, ItemRefinement] = {}
## Gold und was damit ausgebaut ist.
var economy: EconomyState = EconomyState.create_empty()
## Die Item-IDs der Ausrüstung, die der Spieler je hatte (`FoundItems`, seit Schema 25).
var found_item_ids: PackedStringArray = PackedStringArray()
## Die Runen in den Stäben (PRD Stäbe/Runen/Passivbaum 6, seit Schema 27).
var staff_runes: StaffRunes = StaffRunes.create_empty()
## Die verderbten Runen, im Lager und in den Stäben (seit Schema 28).
var corrupted_runes: CorruptedRunes = CorruptedRunes.create_empty()
## Die gewählte Berufung und ihre vergebenen Knoten (seit Schema 29).
var vocation: VocationState = VocationState.create_empty()
## Die gewählten Meisterschaften des Passivbaums (Kennung des Themas -> Kennung der Meisterschaft,
## seit Schema 31). Ob es sie gibt und ob sie wirken, prüft `PassiveSpecializations` beim Lesen.
var passive_specializations: Dictionary[String, String] = {}
## Die Kennungen der Runenwörter, die der Spieler kennt (`RuneWordDiscovery`, seit Schema 34). Eine
## Kennung, die es nicht mehr gibt, bleibt stehen und wird übergangen.
var known_rune_word_ids: PackedStringArray = PackedStringArray()
## Was die Rüstungs- und Schmuckstücke gewürfelt haben, je Instanz (PRD Item-Affixe 6.2, seit
## Schema 35).
var gear: GearAffixStore = GearAffixStore.create_empty()


static func create(
	kill_count: int,
	node_ids: PackedStringArray = PackedStringArray(),
	pity_misses: Dictionary[String, int] = {},
	has_found_first_iron: bool = false,
	consumable_stock: Dictionary[String, int] = {},
	has_found_first_consumable: bool = false,
	relic_holdings: RelicHoldings = null,
	frame_type_ids: Dictionary[String, String] = {},
	refinements: Dictionary[String, ItemRefinement] = {},
	economy_state: EconomyState = null
) -> MetaProgressionState:
	assert(kill_count >= 0, "Die Gesamt-Kills sind nie negativ: %d" % kill_count)
	var state := MetaProgressionState.new()
	state.total_kill_count = kill_count
	state.passive_node_ids = node_ids.duplicate()
	state.loot_pity = pity_misses.duplicate()
	state.first_iron_found = has_found_first_iron
	state.consumables = consumable_stock.duplicate()
	state.first_consumable_found = has_found_first_consumable
	state.relics = relic_holdings if relic_holdings != null else RelicHoldings.create_empty()
	state.frame_types = frame_type_ids.duplicate()
	state.item_refinements = refinements.duplicate()
	state.economy = economy_state if economy_state != null else EconomyState.create_empty()
	return state


static func create_empty() -> MetaProgressionState:
	return create(0)


func with_kill_count(kill_count: int) -> MetaProgressionState:
	return _copy(kill_count, passive_node_ids, loot_pity, first_iron_found)


## Dieser Stand mit diesen vergebenen Knoten des Passivbaums.
func with_passive_nodes(node_ids: PackedStringArray) -> MetaProgressionState:
	return _copy(total_kill_count, node_ids, loot_pity, first_iron_found)


## Dieser Stand mit diesen Zählern des Pech-Ausgleichs (`PityState.get_persistent_misses`).
func with_loot_pity(pity_misses: Dictionary[String, int]) -> MetaProgressionState:
	return _copy(total_kill_count, passive_node_ids, pity_misses, first_iron_found)


## Dieser Stand mit gefundenem erstem Eisenerz.
func with_first_iron_found() -> MetaProgressionState:
	return _copy(total_kill_count, passive_node_ids, loot_pity, true)


## Dieser Stand mit diesem Bestand an Verbrauchsgütern.
func with_consumables(stock: Dictionary[String, int]) -> MetaProgressionState:
	var state := _copy(total_kill_count, passive_node_ids, loot_pity, first_iron_found)
	state.consumables = stock.duplicate()
	return state


## Dieser Stand mit gefundenem erstem Verbrauchsgut.
func with_first_consumable_found() -> MetaProgressionState:
	var state := _copy(total_kill_count, passive_node_ids, loot_pity, first_iron_found)
	state.first_consumable_found = true
	return state


## Dieser Stand mit diesen Relikten.
func with_relics(relic_holdings: RelicHoldings) -> MetaProgressionState:
	var state := _copy(total_kill_count, passive_node_ids, loot_pity, first_iron_found)
	state.relics = relic_holdings
	return state


## Dieser Stand mit diesen Typen der Rahmen.
func with_frame_types(frame_type_ids: Dictionary[String, String]) -> MetaProgressionState:
	var state := _copy(total_kill_count, passive_node_ids, loot_pity, first_iron_found)
	state.frame_types = frame_type_ids.duplicate()
	return state


## Dieser Stand mit dieser Veredelung je Stück.
func with_item_refinements(refinements: Dictionary[String, ItemRefinement]) -> MetaProgressionState:
	var state := _copy(total_kill_count, passive_node_ids, loot_pity, first_iron_found)
	state.item_refinements = refinements.duplicate()
	return state


## Dieser Stand mit diesem Gold und diesen Ausbauten.
func with_economy(economy_state: EconomyState) -> MetaProgressionState:
	var state := _copy(total_kill_count, passive_node_ids, loot_pity, first_iron_found)
	state.economy = economy_state
	return state


## Dieser Stand mit diesen je gefundenen Ausrüstungs-Items.
func with_found_items(item_ids: PackedStringArray) -> MetaProgressionState:
	var state := _copy(total_kill_count, passive_node_ids, loot_pity, first_iron_found)
	state.found_item_ids = item_ids.duplicate()
	return state


## Dieser Stand mit diesen Runen in den Stäben.
func with_staff_runes(runes: StaffRunes) -> MetaProgressionState:
	var state := _copy(total_kill_count, passive_node_ids, loot_pity, first_iron_found)
	state.staff_runes = runes
	return state


## Dieser Stand mit diesen verderbten Runen.
func with_corrupted_runes(runes: CorruptedRunes) -> MetaProgressionState:
	var state := _copy(total_kill_count, passive_node_ids, loot_pity, first_iron_found)
	state.corrupted_runes = runes
	return state


## Dieser Stand mit dieser Berufung.
func with_vocation(vocation_state: VocationState) -> MetaProgressionState:
	var state := _copy(total_kill_count, passive_node_ids, loot_pity, first_iron_found)
	state.vocation = vocation_state
	return state


## Dieser Stand mit diesen Meisterschaften des Passivbaums.
func with_passive_specializations(choices: Dictionary[String, String]) -> MetaProgressionState:
	var state := _copy(total_kill_count, passive_node_ids, loot_pity, first_iron_found)
	state.passive_specializations = choices.duplicate()
	return state


## Dieser Stand mit diesen bekannten Runenwörtern.
func with_known_rune_words(word_ids: PackedStringArray) -> MetaProgressionState:
	var state := _copy(total_kill_count, passive_node_ids, loot_pity, first_iron_found)
	state.known_rune_word_ids = word_ids.duplicate()
	return state


## Dieser Stand mit diesen gewürfelten Stücken.
func with_gear(gear_store: GearAffixStore) -> MetaProgressionState:
	var state := _copy(total_kill_count, passive_node_ids, loot_pity, first_iron_found)
	state.gear = gear_store
	return state


## Dieser Stand ohne das, was er je Stück weiß: Veredelung und gewürfelte Werte dieser Stücke
## (verkauft, eingeschmolzen, zerstört).
func without_item_data_of(instance_ids: Array[String]) -> MetaProgressionState:
	var refinements: Dictionary[String, ItemRefinement] = item_refinements.duplicate()
	for instance_id in instance_ids:
		refinements.erase(instance_id)
	return with_item_refinements(refinements).with_gear(gear.without_pieces(instance_ids))


## Die Veredelung dieses Stücks, oder null.
func get_refinement(instance_id: String) -> ItemRefinement:
	return item_refinements.get(instance_id, null)


## Die Extra-Sockel dieses Stücks (0 ohne Veredelung).
func get_extra_sockets(instance_id: String) -> int:
	var refinement := get_refinement(instance_id)
	return 0 if refinement == null else refinement.extra_sockets


## Eine Kopie mit diesen Werten; Verbrauchsgüter, Relikte, Typen der Rahmen, Veredelung und
## Gold bleiben.
func _copy(
	kill_count: int, node_ids: PackedStringArray, pity_misses: Dictionary[String, int], iron: bool
) -> MetaProgressionState:
	var state := create(
		kill_count,
		node_ids,
		pity_misses,
		iron,
		consumables,
		first_consumable_found,
		relics,
		frame_types,
		item_refinements,
		economy
	)
	state.found_item_ids = found_item_ids.duplicate()
	state.staff_runes = staff_runes
	state.corrupted_runes = corrupted_runes
	state.vocation = vocation
	state.passive_specializations = passive_specializations.duplicate()
	state.known_rune_word_ids = known_rune_word_ids.duplicate()
	state.gear = gear
	return state
