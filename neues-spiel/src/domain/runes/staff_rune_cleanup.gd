class_name StaffRuneCleanup
extends RefCounted
## Räumt beim Laden auf, was an den Runen der Stäbe nicht mehr passt (PRD Stäbe/Runen/Passivbaum 6):
## Runen an einer Instanz, die es nicht mehr gibt oder die kein Stab ist, Runen in Plätzen, die der
## Stab nicht mehr hat, und unbekannte Runen. Die Plätze zählen mit den Regeln der Berufung am Stab
## (`StaffRuneRules`): Ohne den Fünften Platz kommt die Rune darin zurück, ohne Gebändigte Glut auch
## eine Rune im Platz, den eine gefräßige Rune daneben wieder belegt (`GameState` räumt deshalb auch
## nach jeder Änderung der Berufung auf). Aussortierte Runen, die es noch gibt, kommen in Taschen
## oder Lager, eine verderbte Rune (PRD Barriere/Schwarzglut/Verderben 6.6) mit ihrer Instanz-ID ins
## Lager; passt eine nicht hinein, geht sie verloren. Zuletzt verschwinden die Daten verderbter
## Runen, deren Stück es nirgends mehr gibt. Reine Funktion (Regel 5).


## Der Spielstand mit aufgeräumten Runen; derselbe, wenn nichts zu tun war.
static func clean(save_data: SaveData, game_content: GameContent) -> SaveData:
	if game_content.runes == null or game_content.staff_config == null:
		return save_data
	return _without_lost_corrupted_runes(_clean_staff_sets(save_data, game_content), game_content)


static func _clean_staff_sets(save_data: SaveData, game_content: GameContent) -> SaveData:
	var staff_runes := save_data.meta_progression.staff_runes
	var holdings := save_data.holdings
	var kept: Dictionary[String, StaffRuneSet] = {}
	var returned: Array[SocketedRune] = []
	var returned_item_ids: Array[String] = []
	var has_changed := false
	var staff_rules := StaffRuneRules.from_save(save_data, game_content)
	for instance_id in staff_runes.sets:
		var rune_set := staff_runes.sets[instance_id]
		var kept_set := _keep_fitting(
			rune_set, instance_id, save_data, game_content, staff_rules, returned_item_ids, returned
		)
		if kept_set != rune_set:
			has_changed = true
		kept[instance_id] = kept_set
	if not has_changed:
		return save_data
	for item_id in returned_item_ids:
		holdings = holdings.with_material_added(item_id, 1, game_content).holdings
	for socketed in returned:
		if not socketed.is_corrupted():
			holdings = (
				holdings.with_material_added(socketed.get_item_id(), 1, game_content).holdings
			)
			continue
		var addition := holdings.add_equipment_to_storage(
			socketed.get_item_id(), socketed.instance_id, ErrorCodes.GRID_NO_SPACE, "", game_content
		)
		if addition.is_ok:
			holdings = (addition as HoldingsAddition).holdings
	return save_data.with_holdings(holdings).with_meta_progression(
		save_data.meta_progression.with_staff_runes(StaffRunes.create(kept))
	)


## Ohne die Daten verderbter Runen, deren Stück weder in einem Container noch in einem Runenplatz
## liegt; derselbe Spielstand, wenn es keine solchen gibt. Der Zähler bleibt.
static func _without_lost_corrupted_runes(
	save_data: SaveData, game_content: GameContent
) -> SaveData:
	var store := save_data.meta_progression.corrupted_runes
	var present: Dictionary[String, bool] = {}
	for grid_entry in save_data.get_all_grid_entries():
		if game_content.get_item(grid_entry.item_id) is CorruptedRuneItemDef:
			present[grid_entry.instance_id] = true
	var staff_runes := save_data.meta_progression.staff_runes
	for staff_id in staff_runes.sets:
		for socketed: SocketedRune in staff_runes.sets[staff_id].supports.values():
			present[socketed.instance_id] = true
	var cleaned := store
	for instance_id in store.runes:
		if not present.has(instance_id):
			cleaned = cleaned.without_rune(instance_id)
	if cleaned == store:
		return save_data
	return save_data.with_meta_progression(save_data.meta_progression.with_corrupted_runes(cleaned))


## Was von diesem Satz am Stab bleibt; dasselbe Objekt, wenn alles passt. Was nicht bleibt und
## noch eine bekannte Rune ist, steht danach in `returned_item_ids` (Fertigkeits-Rune) bzw.
## `returned` (Unterstützungs-Runen).
static func _keep_fitting(
	rune_set: StaffRuneSet,
	instance_id: String,
	save_data: SaveData,
	game_content: GameContent,
	staff_rules: StaffRuneRules,
	returned_item_ids: Array[String],
	returned: Array[SocketedRune]
) -> StaffRuneSet:
	var catalog := game_content.runes
	var staff_entry := save_data.holdings.find_entry(instance_id)
	var staff: StaffItemDef = null
	if staff_entry != null:
		staff = game_content.get_item(staff_entry.item_id) as StaffItemDef
	var slot_count := 0
	if staff != null:
		slot_count = StaffRules.support_slot_count_for(
			staff,
			ItemQuality.get_tier(save_data.item_qualities, instance_id),
			game_content.staff_config,
			instance_id,
			StaffRuneRules.get_extra_slots(staff_rules)
		)
	var blocked := VoraciousSlots.get_blocked_slots(
		rune_set, save_data.meta_progression.corrupted_runes, catalog, staff_rules
	)

	var kept_set := rune_set
	var has_skill := not String(rune_set.skill_rune_id).is_empty()
	var skill_is_known := has_skill and catalog.get_skill_rune(rune_set.skill_rune_id) != null
	if has_skill and (staff == null or not skill_is_known):
		kept_set = kept_set.with_skill(&"")
		if skill_is_known:
			returned_item_ids.append(RuneItemDef.skill_item_id(rune_set.skill_rune_id))
	kept_set = _keep_bound_pair(
		kept_set, staff != null and staff.has_bound_spell_slots, catalog, returned_item_ids
	)
	for slot_index in rune_set.get_occupied_slots():
		var socketed := rune_set.get_support(slot_index)
		var is_known := game_content.get_item(socketed.get_item_id()) != null
		if staff != null and slot_index < slot_count and is_known and not blocked.has(slot_index):
			continue
		kept_set = kept_set.without_support(slot_index)
		if is_known:
			returned.append(socketed)
	return kept_set


## Bindungs- und Auslöser-Platz (PRD Zauber, Auslöser, Runenwörter 5.1): Hat der Stab sie nicht
## (mehr) oder ist die Rune unbekannt, kommt sie heraus; eine bekannte Rune steht danach in
## `returned_item_ids`. Dieselbe Rune in beiden Fertigkeits-Plätzen geht aus dem Bindungsplatz.
static func _keep_bound_pair(
	rune_set: StaffRuneSet, has_slots: bool, catalog: RuneCatalog, returned_item_ids: Array[String]
) -> StaffRuneSet:
	var kept_set := rune_set
	var bound_id := rune_set.bound_skill_rune_id
	if not String(bound_id).is_empty():
		var is_known := catalog.get_skill_rune(bound_id) != null
		if not has_slots or not is_known or bound_id == rune_set.skill_rune_id:
			kept_set = kept_set.with_bound_skill(&"")
			if is_known:
				returned_item_ids.append(RuneItemDef.skill_item_id(bound_id))
	if rune_set.has_trigger():
		var trigger_item_id := rune_set.get_trigger_item_id()
		var is_known := catalog.get_trigger_item(trigger_item_id) != null
		if not has_slots or not is_known:
			kept_set = kept_set.without_trigger()
			if is_known:
				returned_item_ids.append(trigger_item_id)
	return kept_set
