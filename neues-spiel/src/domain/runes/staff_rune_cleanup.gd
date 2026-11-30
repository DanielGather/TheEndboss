class_name StaffRuneCleanup
extends RefCounted
## Räumt beim Laden auf, was an den Runen der Stäbe nicht mehr passt (PRD Stäbe/Runen/Passivbaum
## 6): Runen an einer Instanz, die es nicht mehr gibt oder die kein Stab ist, Runen in Plätzen, die
## der Stab nicht mehr hat, und unbekannte Runen. Aussortierte Runen, die es noch gibt, kommen in
## Taschen oder Lager; passt eine nicht hinein, geht sie verloren. Reine Funktion (Regel 5).


## Der Spielstand mit aufgeräumten Runen; derselbe, wenn nichts zu tun war.
static func clean(save_data: SaveData, game_content: GameContent) -> SaveData:
	if game_content.runes == null or game_content.staff_config == null:
		return save_data
	var staff_runes := save_data.meta_progression.staff_runes
	var holdings := save_data.holdings
	var kept: Dictionary[String, StaffRuneSet] = {}
	var returned_item_ids: Array[String] = []
	var has_changed := false
	for instance_id in staff_runes.sets:
		var rune_set := staff_runes.sets[instance_id]
		var kept_set := _keep_fitting(
			rune_set, instance_id, save_data, game_content, returned_item_ids
		)
		if kept_set != rune_set:
			has_changed = true
		kept[instance_id] = kept_set
	if not has_changed:
		return save_data
	for item_id in returned_item_ids:
		holdings = holdings.with_material_added(item_id, 1, game_content).holdings
	return save_data.with_holdings(holdings).with_meta_progression(
		save_data.meta_progression.with_staff_runes(StaffRunes.create(kept))
	)


## Was von diesem Satz am Stab bleibt; dasselbe Objekt, wenn alles passt. Was nicht bleibt und
## noch eine bekannte Rune ist, steht danach in `returned_item_ids`.
static func _keep_fitting(
	rune_set: StaffRuneSet,
	instance_id: String,
	save_data: SaveData,
	game_content: GameContent,
	returned_item_ids: Array[String]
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
			instance_id
		)

	var kept_set := rune_set
	var has_skill := not String(rune_set.skill_rune_id).is_empty()
	var skill_is_known := has_skill and catalog.get_skill_rune(rune_set.skill_rune_id) != null
	if has_skill and (staff == null or not skill_is_known):
		kept_set = kept_set.with_skill(&"")
		if skill_is_known:
			returned_item_ids.append(RuneItemDef.skill_item_id(rune_set.skill_rune_id))
	for slot_index in rune_set.get_occupied_slots():
		var socketed := rune_set.get_support(slot_index)
		var is_known := (
			catalog.get_support_rune(socketed.rune_id) != null
			and socketed.level <= catalog.config.max_level
		)
		if staff != null and slot_index < slot_count and is_known:
			continue
		kept_set = kept_set.without_support(slot_index)
		if is_known:
			returned_item_ids.append(RuneItemDef.support_item_id(socketed.rune_id, socketed.level))
	return kept_set
