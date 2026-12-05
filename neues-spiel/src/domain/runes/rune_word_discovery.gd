class_name RuneWordDiscovery
extends RefCounted
## Welche Runenwörter der Spieler kennt (PRD Zauber, Auslöser, Runenwörter 6.2, Etappe 14): Ein
## Wort wird bekannt, wenn es zum ersten Mal in einem Stab entsteht (`record_formed`) oder eine
## Runentafel es verrät (`RuneTabletRead`). Die bekannten Wörter stehen im Spielstand
## (`MetaProgressionState.known_rune_word_ids`, seit Schema 34). Wirken tut ein Wort auch
## unentdeckt. Reine Funktionen (Regel 5).

## Der Spielstand danach (unverändert, wenn nichts Neues entstand).
var save_data: SaveData
## Die Kennungen der eben entdeckten Wörter, von links nach rechts.
var new_word_ids: Array[StringName] = []


## Merkt jedes Wort, das gerade in einem Stab steht (jeder Stab mit Runen, auch einer im Lager oder
## in einer Tasche), und noch unbekannt war. `rules` sind die Regeln der Figur am Stab (mehr Plätze
## des Runenmeisters; `null` = keine).
static func record_formed(
	start: SaveData, game_content: GameContent, rules: StaffRuneRules
) -> RuneWordDiscovery:
	var discovery := RuneWordDiscovery.new()
	discovery.save_data = start
	var known := start.meta_progression.known_rune_word_ids.duplicate()
	for loadout_word in find_formed(start, game_content, rules):
		var word_id := loadout_word.word.id
		if known.has(String(word_id)):
			continue
		known.append(String(word_id))
		discovery.new_word_ids.append(word_id)
	if not discovery.new_word_ids.is_empty():
		discovery.save_data = start.with_meta_progression(
			start.meta_progression.with_known_rune_words(known)
		)
	return discovery


## Die Wörter, die in den Stäben dieses Spielstands stehen (je Stab von links nach rechts).
static func find_formed(
	save_data: SaveData, game_content: GameContent, rules: StaffRuneRules
) -> Array[LoadoutRuneWord]:
	var formed: Array[LoadoutRuneWord] = []
	if game_content.runes == null or game_content.runes.words == null:
		return formed
	var staff_runes := save_data.meta_progression.staff_runes
	for entry in save_data.holdings.get_all_entries():
		var staff := game_content.get_item(entry.item_id) as StaffItemDef
		if staff == null or not staff_runes.sets.has(entry.instance_id):
			continue
		var outcome := StaffLoadout.build(
			staff,
			ItemQuality.get_tier(save_data.item_qualities, entry.instance_id),
			staff_runes.get_set(entry.instance_id),
			game_content,
			entry.instance_id,
			save_data.meta_progression.corrupted_runes,
			rules
		)
		if outcome.is_ok:
			formed.append_array((outcome as StaffLoadout).rune_words)
	return formed


## Die Wörter des Katalogs, die nicht in `known_ids` stehen, in der Reihenfolge des Katalogs.
static func find_unknown(
	known_ids: PackedStringArray, catalog: RuneWordCatalog
) -> Array[RuneWordDef]:
	var unknown: Array[RuneWordDef] = []
	if catalog == null:
		return unknown
	for word in catalog.words:
		if word != null and not known_ids.has(String(word.id)):
			unknown.append(word)
	return unknown


## Die Runenfolge eines Worts als Text (Namen der Runen mit `separator`).
static func describe_runes(word: RuneWordDef, runes: RuneCatalog, separator: String) -> String:
	var names: PackedStringArray = []
	for rune_id in word.rune_ids:
		var rune := runes.get_support_rune(rune_id)
		names.append(rune.display_name if rune != null else String(rune_id))
	return separator.join(names)
