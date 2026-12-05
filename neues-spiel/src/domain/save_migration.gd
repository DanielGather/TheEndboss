class_name SaveMigration
extends RefCounted
## Hebt ein älteres Spielstand-Dokument Stufe für Stufe auf die aktuelle Schema-Version
## (`SaveData.SCHEMA_VERSION`), bevor `SaveDictReader` es liest. Der Leser verlangt genau die Felder
## der aktuellen Version; ohne diesen Schritt würde jeder ältere Spielstand als beschädigt gelten.
## Neue Version = neue Stufe in `upgrade`, die `n` auf `n + 1` hebt.
##
## Die Migration prüft nichts: Ist ein Teil des Dokuments kaputt (kein Objekt, falscher Typ), bleibt
## er, wie er ist, und der Leser meldet den Fehler. Ein Dokument unbekannter Version bleibt
## unverändert und wird vom Leser abgelehnt. Das übergebene Dokument bleibt unverändert.

## Die Version, auf die Dokumente der Version 1 gehoben werden.
const _VERSION_WITH_BEST_TIMES: int = 2
## Die Version, auf die Dokumente der Version 2 gehoben werden.
const _VERSION_WITH_DUNGEON_PROGRESS: int = 3
## Die Version, auf die Dokumente der Version 3 gehoben werden.
const _VERSION_WITH_MIRRORING: int = 4
## Die Version, auf die Dokumente der Version 4 gehoben werden.
const _VERSION_WITH_JEWELCRAFTING: int = 5
## Die Version, auf die Dokumente der Version 5 gehoben werden.
const _VERSION_WITH_QUALITY: int = 6
## Die Version, auf die Dokumente der Version 6 gehoben werden.
const _VERSION_WITH_BAGS: int = 7
## Die Version, auf die Dokumente der Version 7 gehoben werden.
const _VERSION_WITH_STATIONS: int = 8
## Die Version, auf die Dokumente der Version 8 gehoben werden (Schmiede als Station).
const _VERSION_WITH_FORGE: int = 9
## Die Version, auf die Dokumente der Version 9 gehoben werden (Juwelier als Station).
const _VERSION_WITH_JEWELER: int = 10
## Die Version, auf die Dokumente der Version 10 gehoben werden (Talentbäume).
const _VERSION_WITH_MASTERY: int = 11
## Die Version, auf die Dokumente der Version 11 gehoben werden (Account-Meilensteine).
const _VERSION_WITH_META_PROGRESSION: int = 12
## Die Version, auf die Dokumente der Version 12 gehoben werden (Boss-Stufen).
const _VERSION_WITH_BOSS_TIERS: int = 13
## Die Version, auf die Dokumente der Version 13 gehoben werden (Passivbaum).
const _VERSION_WITH_PASSIVE_TREE: int = 14
## Die Version, auf die Dokumente der Version 14 gehoben werden (Meilensteine entfallen).
const _VERSION_WITHOUT_MILESTONES: int = 15
## Die Version, auf die Dokumente der Version 15 gehoben werden (Pech-Ausgleich der Beute).
const _VERSION_WITH_LOOT_PITY: int = 16
## Die Version, auf die Dokumente der Version 16 gehoben werden (erstes Eisenerz).
const _VERSION_WITH_FIRST_IRON: int = 17
## Die Version, auf die Dokumente der Version 17 gehoben werden (Schatz-Goblins, Läufe).
const _VERSION_WITH_TREASURE_GOBLINS: int = 18
## Die Version, auf die Dokumente der Version 18 gehoben werden (Verbrauchsgüter).
const _VERSION_WITH_CONSUMABLES: int = 19
## Die Version, auf die Dokumente der Version 19 gehoben werden (Relikte).
const _VERSION_WITH_RELICS: int = 20
## Die Version, auf die Dokumente der Version 20 gehoben werden (Typen der Rahmen).
const _VERSION_WITH_FRAME_TYPES: int = 21
## Die Version, auf die Dokumente der Version 21 gehoben werden (Veredelung durch Essenzen).
const _VERSION_WITH_REFINEMENTS: int = 22
## Die Version, auf die Dokumente der Version 22 gehoben werden (Gold und Ausbauten).
const _VERSION_WITH_ECONOMY: int = 23
## Die Version, auf die Dokumente der Version 23 gehoben werden (neuer Rang 3 im Feuerball-Baum).
const _VERSION_WITH_TALENT_RANK_3: int = 24
## Die Version, auf die Dokumente der Version 24 gehoben werden (gefundene Ausrüstung).
const _VERSION_WITH_FOUND_ITEMS: int = 25
## Die Talent-Ränge 5 (5.500 Kills) und 7 (11.500 Kills) kamen dazu.
const _VERSION_WITH_FULL_TALENT_TREE: int = 26
## Die Version, auf die Dokumente der Version 26 gehoben werden (Stäbe, Runen, neuer Passivbaum).
const _VERSION_WITH_STAFF_RUNES: int = 27
## Die Version, auf die Dokumente der Version 27 gehoben werden (verderbte Runen).
const _VERSION_WITH_CORRUPTED_RUNES: int = 28
## Die Version, auf die Dokumente der Version 28 gehoben werden (Berufungen).
const _VERSION_WITH_VOCATION: int = 29
## Die Version, auf die Dokumente der Version 29 gehoben werden (sieben neue Cluster im Passivbaum).
const _VERSION_WITH_WIDER_PASSIVE_TREE: int = 30
## Die Version, auf die Dokumente der Version 30 gehoben werden (Meisterschaften im Passivbaum).
const _VERSION_WITH_PASSIVE_SPECIALIZATIONS: int = 31
## Die Version, auf die Dokumente der Version 31 gehoben werden (Cluster Gefolge im Passivbaum).
const _VERSION_WITH_FOLLOWER_TREE: int = 32
## Die Version, auf die Dokumente der Version 32 gehoben werden (Bindungs- und Auslöser-Platz).
const _VERSION_WITH_BOUND_SPELL_SLOTS: int = 33
## Die Version, auf die Dokumente der Version 33 gehoben werden (bekannte Runenwörter).
const _VERSION_WITH_RUNE_WORDS: int = 34
## Item-ID der Schmiede und Name ihres früheren Zusatzfachs (bis Version 21).
const _FORGE_ID: String = "station_forge"
const _FORGE_ADDITIVE_COMPARTMENT: String = "additive"


## Das Dokument auf der aktuellen Version, oder unverändert, wenn seine Version nicht bekannt ist.
static func upgrade(raw_data: Variant) -> Variant:
	if typeof(raw_data) != TYPE_DICTIONARY:
		return raw_data
	var document: Dictionary = (raw_data as Dictionary).duplicate(true)
	while _read_version(document) == _VERSION_WITH_BEST_TIMES - 1:
		_upgrade_to_best_times(document)
	while _read_version(document) == _VERSION_WITH_DUNGEON_PROGRESS - 1:
		_upgrade_to_dungeon_progress(document)
	while _read_version(document) == _VERSION_WITH_MIRRORING - 1:
		_upgrade_to_mirroring(document)
	while _read_version(document) == _VERSION_WITH_JEWELCRAFTING - 1:
		_upgrade_to_jewelcrafting(document)
	while _read_version(document) == _VERSION_WITH_QUALITY - 1:
		_upgrade_to_quality(document)
	while _read_version(document) == _VERSION_WITH_BAGS - 1:
		_upgrade_to_bags(document)
	while _read_version(document) == _VERSION_WITH_STATIONS - 1:
		_upgrade_to_stations(document)
	while _read_version(document) == _VERSION_WITH_FORGE - 1:
		_upgrade_to_forge(document)
	while _read_version(document) == _VERSION_WITH_JEWELER - 1:
		_upgrade_to_jeweler(document)
	while _read_version(document) == _VERSION_WITH_MASTERY - 1:
		_upgrade_to_mastery(document)
	while _read_version(document) == _VERSION_WITH_META_PROGRESSION - 1:
		_upgrade_to_meta_progression(document)
	while _read_version(document) == _VERSION_WITH_BOSS_TIERS - 1:
		_upgrade_to_boss_tiers(document)
	while _read_version(document) == _VERSION_WITH_PASSIVE_TREE - 1:
		_upgrade_to_passive_tree(document)
	while _read_version(document) == _VERSION_WITHOUT_MILESTONES - 1:
		_upgrade_without_milestones(document)
	while _read_version(document) == _VERSION_WITH_LOOT_PITY - 1:
		_upgrade_to_loot_pity(document)
	while _read_version(document) == _VERSION_WITH_FIRST_IRON - 1:
		_upgrade_to_first_iron(document)
	while _read_version(document) == _VERSION_WITH_TREASURE_GOBLINS - 1:
		_upgrade_to_treasure_goblins(document)
	while _read_version(document) == _VERSION_WITH_CONSUMABLES - 1:
		_upgrade_to_consumables(document)
	while _read_version(document) == _VERSION_WITH_RELICS - 1:
		_upgrade_to_relics(document)
	while _read_version(document) == _VERSION_WITH_FRAME_TYPES - 1:
		_upgrade_to_frame_types(document)
	while _read_version(document) == _VERSION_WITH_REFINEMENTS - 1:
		_upgrade_to_refinements(document)
	while _read_version(document) == _VERSION_WITH_ECONOMY - 1:
		_upgrade_to_economy(document)
	while _read_version(document) == _VERSION_WITH_TALENT_RANK_3 - 1:
		_insert_fireball_rank(document, 2)
		document[SaveData.KEY_SCHEMA_VERSION] = _VERSION_WITH_TALENT_RANK_3
	while _read_version(document) == _VERSION_WITH_FOUND_ITEMS - 1:
		_upgrade_to_found_items(document)
	while _read_version(document) == _VERSION_WITH_FULL_TALENT_TREE - 1:
		_insert_fireball_rank(document, 4)
		_insert_fireball_rank(document, 6)
		document[SaveData.KEY_SCHEMA_VERSION] = _VERSION_WITH_FULL_TALENT_TREE
	while _read_version(document) == _VERSION_WITH_STAFF_RUNES - 1:
		_upgrade_to_staff_runes(document)
	while _read_version(document) == _VERSION_WITH_CORRUPTED_RUNES - 1:
		_upgrade_to_corrupted_runes(document)
	while _read_version(document) == _VERSION_WITH_VOCATION - 1:
		_upgrade_to_vocation(document)
	while _read_version(document) == _VERSION_WITH_WIDER_PASSIVE_TREE - 1:
		_upgrade_to_wider_passive_tree(document)
	while _read_version(document) == _VERSION_WITH_PASSIVE_SPECIALIZATIONS - 1:
		_upgrade_to_passive_specializations(document)
	while _read_version(document) == _VERSION_WITH_FOLLOWER_TREE - 1:
		_upgrade_to_follower_tree(document)
	while _read_version(document) == _VERSION_WITH_BOUND_SPELL_SLOTS - 1:
		_upgrade_to_bound_spell_slots(document)
	while _read_version(document) == _VERSION_WITH_RUNE_WORDS - 1:
		_upgrade_to_rune_words(document)
	return document


## Version 33 → 34 (PRD Zauber, Auslöser, Runenwörter 6.2): noch kein Runenwort bekannt. Ein Wort,
## das schon in einem Stab steht, entdeckt der `GameState` beim Laden (`RuneWordDiscovery`).
static func _upgrade_to_rune_words(document: Dictionary) -> void:
	var meta: Variant = document.get(SaveData.KEY_META_PROGRESSION)
	if typeof(meta) == TYPE_DICTIONARY and not (meta as Dictionary).has("known_rune_words"):
		meta["known_rune_words"] = []
	document[SaveData.KEY_SCHEMA_VERSION] = _VERSION_WITH_RUNE_WORDS


## Version 32 → 33 (PRD Zauber, Auslöser, Runenwörter 5.1): Jeder Runensatz eines Stabs bekommt
## einen leeren Bindungsplatz (`bound_skill`) und einen leeren Auslöser-Platz (`trigger`). Alle
## Runen bleiben, wo sie sind.
static func _upgrade_to_bound_spell_slots(document: Dictionary) -> void:
	var meta: Variant = document.get(SaveData.KEY_META_PROGRESSION)
	if typeof(meta) == TYPE_DICTIONARY:
		var staff_runes: Variant = (meta as Dictionary).get("staff_runes")
		if typeof(staff_runes) == TYPE_DICTIONARY:
			for rune_set: Variant in (staff_runes as Dictionary).values():
				if typeof(rune_set) != TYPE_DICTIONARY:
					continue
				if not (rune_set as Dictionary).has("bound_skill"):
					rune_set["bound_skill"] = ""
				if not (rune_set as Dictionary).has("trigger"):
					rune_set["trigger"] = {}
	document[SaveData.KEY_SCHEMA_VERSION] = _VERSION_WITH_BOUND_SPELL_SLOTS


## Version 31 → 32 (PRD Zauber, Auslöser, Runenwörter 4.9): Der äußere Ring hat den Cluster
## Gefolge mehr, der Weg zwischen Seelenhunger und Opfergabe führt jetzt durch ihn. Der Baum wird
## noch einmal zurückgesetzt: alle Punkte sind frei. Relikte in den Fassungen, Meisterschaften und
## Berufung bleiben (wie bei Version 30).
static func _upgrade_to_follower_tree(document: Dictionary) -> void:
	var meta: Variant = document.get(SaveData.KEY_META_PROGRESSION)
	if typeof(meta) == TYPE_DICTIONARY:
		meta["passive_nodes"] = []
	document[SaveData.KEY_SCHEMA_VERSION] = _VERSION_WITH_FOLLOWER_TREE


## Version 30 → 31 (PRD Berufungen und Passivbaum 5.4): noch keine Meisterschaft gewählt. Ein schon
## vorhandenes Feld bleibt, die Stufe ist idempotent.
static func _upgrade_to_passive_specializations(document: Dictionary) -> void:
	var meta: Variant = document.get(SaveData.KEY_META_PROGRESSION)
	if typeof(meta) == TYPE_DICTIONARY and not (meta as Dictionary).has("passive_specializations"):
		meta["passive_specializations"] = {}
	document[SaveData.KEY_SCHEMA_VERSION] = _VERSION_WITH_PASSIVE_SPECIALIZATIONS


## Version 29 → 30 (PRD Berufungen und Passivbaum 5.8): Der äußere Ring hat sieben Cluster mehr,
## Wege zwischen alten Nachbarn fallen weg. Der Baum wird einmal zurückgesetzt: alle Punkte sind
## frei. Die Relikte in den Fassungen bleiben, wo sie sind (die vier Fassungen gibt es weiter), und
## wirken wieder, sobald ihre Fassung vergeben ist. Die Berufung bleibt.
static func _upgrade_to_wider_passive_tree(document: Dictionary) -> void:
	var meta: Variant = document.get(SaveData.KEY_META_PROGRESSION)
	if typeof(meta) == TYPE_DICTIONARY:
		meta["passive_nodes"] = []
	document[SaveData.KEY_SCHEMA_VERSION] = _VERSION_WITH_WIDER_PASSIVE_TREE


## Version 28 → 29 (PRD Berufungen und Passivbaum 4.1): noch keine Berufung gewählt. Ein schon
## vorhandenes Feld bleibt, die Stufe ist idempotent.
static func _upgrade_to_vocation(document: Dictionary) -> void:
	var meta: Variant = document.get(SaveData.KEY_META_PROGRESSION)
	if typeof(meta) == TYPE_DICTIONARY and not (meta as Dictionary).has("vocation"):
		meta["vocation"] = VocationState.create_empty().to_dict()
	document[SaveData.KEY_SCHEMA_VERSION] = _VERSION_WITH_VOCATION


## Version 27 → 28 (PRD Barriere/Schwarzglut/Verderben 6.6): noch keine verderbten Runen; jeder
## Runenplatz trägt eine gewöhnliche Rune (`instance_id` leer). Schon vorhandene Felder bleiben, die
## Stufe ist idempotent.
static func _upgrade_to_corrupted_runes(document: Dictionary) -> void:
	var meta: Variant = document.get(SaveData.KEY_META_PROGRESSION)
	if typeof(meta) == TYPE_DICTIONARY:
		if not (meta as Dictionary).has("corrupted_runes"):
			meta["corrupted_runes"] = CorruptedRunes.create_empty().to_dict()
		var staff_runes: Variant = (meta as Dictionary).get("staff_runes")
		if typeof(staff_runes) == TYPE_DICTIONARY:
			for rune_set: Variant in (staff_runes as Dictionary).values():
				_add_empty_instance_ids(rune_set)
	document[SaveData.KEY_SCHEMA_VERSION] = _VERSION_WITH_CORRUPTED_RUNES


## Jeder Runenplatz dieses Satzes ohne `instance_id` bekommt eine leere.
static func _add_empty_instance_ids(rune_set: Variant) -> void:
	if typeof(rune_set) != TYPE_DICTIONARY:
		return
	var supports: Variant = (rune_set as Dictionary).get("supports")
	if typeof(supports) != TYPE_ARRAY:
		return
	for support: Variant in supports:
		if typeof(support) == TYPE_DICTIONARY and not (support as Dictionary).has("instance_id"):
			support["instance_id"] = ""


## Version 26 → 27 (PRD Stäbe/Runen/Passivbaum 6): noch keine Runen in Stäben; den Starter-Stab
## legt `StaffStarter` nach dem Lesen an. Die vergebenen Knoten des Passivbaums werden frei (der
## Baum ist neu, die Punkte kommen weiter aus den Kills).
static func _upgrade_to_staff_runes(document: Dictionary) -> void:
	var meta: Variant = document.get(SaveData.KEY_META_PROGRESSION)
	if typeof(meta) == TYPE_DICTIONARY:
		if not (meta as Dictionary).has("staff_runes"):
			meta["staff_runes"] = {}
		meta["passive_nodes"] = []
	document[SaveData.KEY_SCHEMA_VERSION] = _VERSION_WITH_STAFF_RUNES


## Version 23 → 24 und 25 → 26 (Talentbaum-Umbau): Ein neuer Rang an `rank_index` (0-basiert)
## im Feuerball-Baum,
## noch ohne Wahl; die Wahlen dahinter rücken eins weiter.
static func _insert_fireball_rank(document: Dictionary, rank_index: int) -> void:
	var mastery: Variant = document.get(SaveData.KEY_ABILITY_MASTERY)
	if typeof(mastery) != TYPE_DICTIONARY:
		return
	var entry: Variant = (mastery as Dictionary).get("fireball")
	if typeof(entry) != TYPE_DICTIONARY:
		return
	var chosen: Variant = (entry as Dictionary).get("chosen_option_index")
	if typeof(chosen) == TYPE_ARRAY and (chosen as Array).size() > rank_index:
		(chosen as Array).insert(rank_index, AbilityMasteryProgress.NOT_CHOSEN)


## Version 24 → 25: noch nichts gefunden; was der Spieler hat, merkt `FoundItems` nach dem Laden.
static func _upgrade_to_found_items(document: Dictionary) -> void:
	var meta: Variant = document.get(SaveData.KEY_META_PROGRESSION)
	if typeof(meta) == TYPE_DICTIONARY and not (meta as Dictionary).has("found_items"):
		meta["found_items"] = []
	document[SaveData.KEY_SCHEMA_VERSION] = _VERSION_WITH_FOUND_ITEMS


## Version 22 → 23 (PRD Gold 5): noch kein Gold, nichts ausgebaut. Ein schon
## vorhandenes Feld bleibt.
static func _upgrade_to_economy(document: Dictionary) -> void:
	var meta: Variant = document.get(SaveData.KEY_META_PROGRESSION)
	if typeof(meta) == TYPE_DICTIONARY and not (meta as Dictionary).has("economy"):
		meta["economy"] = EconomyState.create_empty().to_dict()
	document[SaveData.KEY_SCHEMA_VERSION] = _VERSION_WITH_ECONOMY


## Version 21 → 22 (PRD Essenzen 4, 5): noch keine Veredelung. Wie bei 7 → 8 wird vorgemerkt, dass
## fehlende Starter-Taschen (die neue Essenz-Tasche) und Stationen ins Lager gehören. Das
## Zusatzfach der Schmiede gibt es nicht mehr: Was darin liegt, kommt ins Lager. Schon vorhandene
## Felder bleiben, die Stufe ist idempotent.
static func _upgrade_to_refinements(document: Dictionary) -> void:
	var meta: Variant = document.get(SaveData.KEY_META_PROGRESSION)
	if typeof(meta) == TYPE_DICTIONARY and not (meta as Dictionary).has("item_refinements"):
		meta["item_refinements"] = {}
	document[SaveData.KEY_ADD_STARTER_STATIONS] = true
	_move_forge_additives_to_storage(document)
	document[SaveData.KEY_SCHEMA_VERSION] = _VERSION_WITH_REFINEMENTS


## Legt den Inhalt der Zusatzfächer aller Schmieden oben links ins Lager; `SaveData.from_dict`
## rückt überlappende Stapel danach an die erste freie Stelle (`repair_grid_layouts`).
static func _move_forge_additives_to_storage(document: Dictionary) -> void:
	var contents: Variant = document.get(SaveData.KEY_BAG_CONTENTS)
	var storage: Variant = document.get(SaveData.KEY_STORAGE_GRID)
	if typeof(contents) != TYPE_DICTIONARY or typeof(storage) != TYPE_ARRAY:
		return
	var forge_ids: Array[String] = []
	for storage_entry: Variant in storage:
		if typeof(storage_entry) == TYPE_DICTIONARY and storage_entry.get("item_id") == _FORGE_ID:
			forge_ids.append(str(storage_entry.get("instance_id")))
	for forge_id in forge_ids:
		var additive_key := ContainerIds.of_compartment(forge_id, _FORGE_ADDITIVE_COMPARTMENT)
		var additive_entries: Variant = (contents as Dictionary).get(additive_key)
		if typeof(additive_entries) != TYPE_ARRAY:
			continue
		for additive_entry: Variant in additive_entries:
			if typeof(additive_entry) == TYPE_DICTIONARY:
				additive_entry["column"] = 0
				additive_entry["row"] = 0
				(storage as Array).append(additive_entry)
		(contents as Dictionary).erase(additive_key)


## Version 20 → 21 (PRD_Rahmen_Umrandung 5): noch keine gewürfelten Typen; alte Rahmen haben den
## festen Typ ihrer Instanz-ID. Schon vorhandene Felder bleiben, die Stufe ist idempotent.
static func _upgrade_to_frame_types(document: Dictionary) -> void:
	var meta: Variant = document.get(SaveData.KEY_META_PROGRESSION)
	if typeof(meta) == TYPE_DICTIONARY and not (meta as Dictionary).has("frame_types"):
		meta["frame_types"] = {}
	document[SaveData.KEY_SCHEMA_VERSION] = _VERSION_WITH_FRAME_TYPES


## Version 19 → 20 (PRD_Sockel_Praegen 10): noch keine Relikte. Schon vorhandene Felder bleiben, die
## Stufe ist idempotent.
static func _upgrade_to_relics(document: Dictionary) -> void:
	var meta: Variant = document.get(SaveData.KEY_META_PROGRESSION)
	if typeof(meta) == TYPE_DICTIONARY and not (meta as Dictionary).has("relics"):
		meta["relics"] = RelicHoldings.create_empty().to_dict()
	document[SaveData.KEY_SCHEMA_VERSION] = _VERSION_WITH_RELICS


## Version 18 → 19 (PRD_Verbrauchsgueter_Verbannen 4.3, 9): kein Bestand an Verbrauchsgütern, noch
## keins gefunden. Schon vorhandene Felder bleiben, die Stufe ist idempotent.
static func _upgrade_to_consumables(document: Dictionary) -> void:
	var meta: Variant = document.get(SaveData.KEY_META_PROGRESSION)
	if typeof(meta) == TYPE_DICTIONARY:
		if not (meta as Dictionary).has("consumables"):
			meta["consumables"] = {}
		if not (meta as Dictionary).has("first_consumable_found"):
			meta["first_consumable_found"] = false
	document[SaveData.KEY_SCHEMA_VERSION] = _VERSION_WITH_CONSUMABLES


## Version 17 → 18 (PRD_Beute_Fortschrittskette 7.5): die Zahl der Dungeon-Läufe und die
## Schatz-Goblins, anfangs 0. Schon vorhandene Felder bleiben, die Stufe ist idempotent.
static func _upgrade_to_treasure_goblins(document: Dictionary) -> void:
	var stats: Variant = document.get(SaveData.KEY_ACCOUNT_STATS)
	if typeof(stats) == TYPE_DICTIONARY:
		for key: String in [
			"dungeon_run_count",
			"treasure_goblins_seen",
			"treasure_goblins_killed",
			"treasure_goblins_escaped",
		]:
			if not (stats as Dictionary).has(key):
				stats[key] = 0
	document[SaveData.KEY_SCHEMA_VERSION] = _VERSION_WITH_TREASURE_GOBLINS


## Version 16 → 17 (PRD_Beute_Fortschrittskette 6): Das erste Eisenerz ist noch nicht gefunden. Ein
## schon vorhandenes Feld bleibt, die Stufe ist idempotent.
static func _upgrade_to_first_iron(document: Dictionary) -> void:
	var meta: Variant = document.get(SaveData.KEY_META_PROGRESSION)
	if typeof(meta) == TYPE_DICTIONARY and not (meta as Dictionary).has("first_iron_found"):
		meta["first_iron_found"] = false
	document[SaveData.KEY_SCHEMA_VERSION] = _VERSION_WITH_FIRST_IRON


## Version 15 → 16 (PRD_Beute_Fortschrittskette 5, 14): die Zähler des Pech-Ausgleichs der Beute,
## anfangs keine. Ein schon vorhandenes Feld bleibt, die Stufe ist idempotent.
static func _upgrade_to_loot_pity(document: Dictionary) -> void:
	var meta: Variant = document.get(SaveData.KEY_META_PROGRESSION)
	if typeof(meta) == TYPE_DICTIONARY and not (meta as Dictionary).has("loot_pity"):
		meta["loot_pity"] = {}
	document[SaveData.KEY_SCHEMA_VERSION] = _VERSION_WITH_LOOT_PITY


## Version 14 → 15 (15.11.2026): Die Account-Meilensteine sind entfallen, ihre verteilten Punkte
## (`invested_points`) fallen weg; Kills und Knoten bleiben. Idempotent.
static func _upgrade_without_milestones(document: Dictionary) -> void:
	var meta: Variant = document.get(SaveData.KEY_META_PROGRESSION)
	if typeof(meta) == TYPE_DICTIONARY:
		(meta as Dictionary).erase("invested_points")
	document[SaveData.KEY_SCHEMA_VERSION] = _VERSION_WITHOUT_MILESTONES


## Version 13 → 14 (Passivbaum, Wunsch von Daniel vom 15.11.2026): die vergebenen Knoten, anfangs
## keine. Ein schon vorhandenes Feld bleibt, die Stufe ist idempotent.
static func _upgrade_to_passive_tree(document: Dictionary) -> void:
	var meta: Variant = document.get(SaveData.KEY_META_PROGRESSION)
	if typeof(meta) == TYPE_DICTIONARY and not (meta as Dictionary).has("passive_nodes"):
		meta["passive_nodes"] = []
	document[SaveData.KEY_SCHEMA_VERSION] = _VERSION_WITH_PASSIVE_TREE


## Version 12 → 13 (PRD Balancing-Leiter 7.1): die höchste geschaffte Stufe je Boss. Jeder bisherige
## Sieg war Stufe 1: mit Sieg 1, sonst 0. Ein schon vorhandenes Feld bleibt.
static func _upgrade_to_boss_tiers(document: Dictionary) -> void:
	var boss_records: Variant = document.get(SaveData.KEY_BOSS_RECORDS)
	if typeof(boss_records) == TYPE_DICTIONARY:
		for boss_id: Variant in boss_records:
			var boss_record: Variant = boss_records[boss_id]
			if (
				typeof(boss_record) == TYPE_DICTIONARY
				and not boss_record.has("highest_cleared_tier")
			):
				var wins: Variant = boss_record.get("wins", 0)
				var has_won := typeof(wins) in [TYPE_INT, TYPE_FLOAT] and float(wins) > 0.0
				boss_record["highest_cleared_tier"] = 1 if has_won else 0
	document[SaveData.KEY_SCHEMA_VERSION] = _VERSION_WITH_BOSS_TIERS


## Version 11 → 12 (PRD Account-Meilensteine 7): Gesamt-Kills und verteilte Punkte, anfangs leer
## (0 Kills, keine Punkte). Ein schon vorhandenes Feld bleibt, die Stufe ist idempotent.
static func _upgrade_to_meta_progression(document: Dictionary) -> void:
	if not document.has(SaveData.KEY_META_PROGRESSION):
		document[SaveData.KEY_META_PROGRESSION] = {"total_kill_count": 0, "invested_points": {}}
	document[SaveData.KEY_SCHEMA_VERSION] = _VERSION_WITH_META_PROGRESSION


## Version 10 → 11 (PRD Feuerball-Talentbaum 7): Fortschritt der Talentbäume, anfangs leer (jede
## Fähigkeit bei 0 Kills ohne Wahl). Ein schon vorhandenes Feld bleibt, die Stufe ist idempotent.
static func _upgrade_to_mastery(document: Dictionary) -> void:
	if not document.has(SaveData.KEY_ABILITY_MASTERY):
		document[SaveData.KEY_ABILITY_MASTERY] = {}
	document[SaveData.KEY_SCHEMA_VERSION] = _VERSION_WITH_MASTERY


## Version 9 → 10 (Inventar 2.0, Phase C): Die Juwelier-Station liegt im Lager. Wie bei 8 → 9 wird
## nur vorgemerkt, dass die Starter-Stationen ins Lager gehören; `add_starter_stations` legt nur
## die an, die fehlen.
static func _upgrade_to_jeweler(document: Dictionary) -> void:
	document[SaveData.KEY_ADD_STARTER_STATIONS] = true
	document[SaveData.KEY_SCHEMA_VERSION] = _VERSION_WITH_JEWELER


## Version 8 → 9 (Inventar 2.0, Phase C): Die Schmiede liegt als Station im Lager. Wie bei 7 → 8
## wird nur vorgemerkt, dass die Starter-Stationen ins Lager gehören; `add_starter_stations` legt
## nur die an, die fehlen.
static func _upgrade_to_forge(document: Dictionary) -> void:
	document[SaveData.KEY_ADD_STARTER_STATIONS] = true
	document[SaveData.KEY_SCHEMA_VERSION] = _VERSION_WITH_FORGE


## Version 7 → 8 (Inventar 2.0, Phase C): Stationen liegen im Lager. Die Migration kennt den
## Inhalt nicht; sie merkt nur vor, dass die Starter-Stationen noch ins Lager gehören
## (`SaveData.from_dict` legt sie an).
static func _upgrade_to_stations(document: Dictionary) -> void:
	document[SaveData.KEY_ADD_STARTER_STATIONS] = true
	document[SaveData.KEY_SCHEMA_VERSION] = _VERSION_WITH_STATIONS


## Version 6 → 7 (Inventar 2.0): Jeder Eintrag in den Rastern hat ein Feld `count` (1), es gibt
## `bag_contents` (leer) und `next_stack_number` (0), und das Mengen-Inventar heißt nun
## `legacy_inventory`. Die Migration kennt den Inhalt nicht: Taschen und Stapel legt
## `SaveInventoryMigration` nach dem Lesen an. Ein schon vorhandenes Feld bleibt.
static func _upgrade_to_bags(document: Dictionary) -> void:
	for grid_key: String in [SaveData.KEY_ACTIVE_GRID, SaveData.KEY_STORAGE_GRID]:
		var grid_entries: Variant = document.get(grid_key)
		if typeof(grid_entries) != TYPE_ARRAY:
			continue
		for grid_entry: Variant in grid_entries:
			if typeof(grid_entry) == TYPE_DICTIONARY and not grid_entry.has("count"):
				grid_entry["count"] = 1
	if not document.has(SaveData.KEY_BAG_CONTENTS):
		document[SaveData.KEY_BAG_CONTENTS] = {}
	if not document.has(SaveData.KEY_NEXT_STACK_NUMBER):
		document[SaveData.KEY_NEXT_STACK_NUMBER] = 0
	if document.has("inventory") and not document.has(SaveData.KEY_LEGACY_INVENTORY):
		document[SaveData.KEY_LEGACY_INVENTORY] = document["inventory"]
	document.erase("inventory")
	document[SaveData.KEY_SCHEMA_VERSION] = _VERSION_WITH_BAGS


## Version 5 → 6: Qualitätsstufen, Kunstwerk-Effekte und Mitleids-Zähler, anfangs leer (Normal).
## Ein schon vorhandenes Feld bleibt, die Stufe ist idempotent.
static func _upgrade_to_quality(document: Dictionary) -> void:
	for quality_key: String in [
		SaveData.KEY_ITEM_QUALITIES, SaveData.KEY_ITEM_ARTWORK_EFFECTS, SaveData.KEY_QUALITY_PITY
	]:
		if not document.has(quality_key):
			document[quality_key] = {}
	document[SaveData.KEY_SCHEMA_VERSION] = _VERSION_WITH_QUALITY


## Version 4 → 5: Der Juwelier steht auf Level 1 ohne XP.
static func _upgrade_to_jewelcrafting(document: Dictionary) -> void:
	var skills: Variant = document.get(SaveData.KEY_SKILLS)
	var jewelcrafting_key := SaveData.get_skill_key(Skills.SkillType.JEWELCRAFTING)
	if typeof(skills) == TYPE_DICTIONARY and not skills.has(jewelcrafting_key):
		skills[jewelcrafting_key] = {"level": 1, "xp": 0}
	document[SaveData.KEY_SCHEMA_VERSION] = _VERSION_WITH_JEWELCRAFTING


## Version 3 → 4: Jedes Item in den Rastern hat ein Feld `mirrored`, anfangs ungespiegelt.
static func _upgrade_to_mirroring(document: Dictionary) -> void:
	for grid_key: String in [SaveData.KEY_ACTIVE_GRID, SaveData.KEY_STORAGE_GRID]:
		var grid_entries: Variant = document.get(grid_key)
		if typeof(grid_entries) != TYPE_ARRAY:
			continue
		for grid_entry: Variant in grid_entries:
			if typeof(grid_entry) == TYPE_DICTIONARY:
				grid_entry["mirrored"] = false
	document[SaveData.KEY_SCHEMA_VERSION] = _VERSION_WITH_MIRRORING


## Version 2 → 3: Fortschritt je Dungeon, anfangs leer.
static func _upgrade_to_dungeon_progress(document: Dictionary) -> void:
	document[SaveData.KEY_DUNGEON_PROGRESS] = {}
	document[SaveData.KEY_SCHEMA_VERSION] = _VERSION_WITH_DUNGEON_PROGRESS


## Version 1 → 2: Bestzeit je Boss, Dungeon-Bestwerte und Spielzeit in den Account-Stats.
static func _upgrade_to_best_times(document: Dictionary) -> void:
	var boss_records: Variant = document.get(SaveData.KEY_BOSS_RECORDS)
	if typeof(boss_records) == TYPE_DICTIONARY:
		for boss_id: Variant in boss_records:
			var boss_record: Variant = boss_records[boss_id]
			if typeof(boss_record) == TYPE_DICTIONARY:
				boss_record["best_time_ms"] = BossRecord.NO_BEST_TIME_MS
				boss_record["best_time_at_unix"] = 0
				boss_record["best_time_build"] = ""

	var account_stats: Variant = document.get(SaveData.KEY_ACCOUNT_STATS)
	if typeof(account_stats) == TYPE_DICTIONARY:
		account_stats["dungeon_best_survival_ms"] = 0
		account_stats["dungeon_best_kills"] = 0
		account_stats["play_time_ms"] = 0

	document[SaveData.KEY_SCHEMA_VERSION] = _VERSION_WITH_BEST_TIMES


## Die Version des Dokuments; 0, wenn sie fehlt oder keine ganze Zahl ist (JSON liefert auch ganze
## Zahlen als `float`).
static func _read_version(document: Dictionary) -> int:
	var version: Variant = document.get(SaveData.KEY_SCHEMA_VERSION)
	if typeof(version) == TYPE_INT:
		return version
	if typeof(version) == TYPE_FLOAT and is_finite(version) and version == floorf(version):
		return int(version)
	return 0
