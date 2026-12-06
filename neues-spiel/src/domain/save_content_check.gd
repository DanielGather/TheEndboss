class_name SaveContentCheck
extends RefCounted
## Prüft einen gelesenen Spielstand gegen den Inhalt (`GameContent`): die Prüfungen, die
## `SaveDictReader` nicht ohne Inhalt machen kann. In TheIdle prüft nur der Server einen Patch
## (`validatePatch` in save-character); hier prüft das Laden die Datei für sich allein. Die Codes
## stammen, wo die Bedeutung gleich ist, von dort.
##
## Die Prüfungen laufen in dieser Reihenfolge, die erste Ablehnung gewinnt:
##   1. Skills: Level nicht über dem Höchstlevel der `SkillConfig` (SAVE_INVALID_SKILL)
##   2. Container (Raster und Taschen): bekannte Items (SAVE_UNKNOWN_ITEM), jedes Item passt in den
##      Filter seines Containers (SAVE_CONTAINER_REJECTS_ITEM; Taschen und Stationen nur im Lager,
##      im aktiven Raster nur Ausrüstung), jedes Item hat eine gültige Form (GRID_UNKNOWN_ITEM),
##      die Stückzahl liegt zwischen 1 und der Stapelgröße, Ausrüstung hat genau 1
##      (SAVE_INVALID_STACK_COUNT), der Inhalt gehört zu einer Tasche im Lager
##      (SAVE_BAG_CONTENTS_UNKNOWN_BAG), Instanz-IDs über alle Container eindeutig
##      (GRID_DUPLICATE_INSTANCE)
##   4. Instanz-IDs: `crafted-N` nur mit N < equipment_crafted_count, `boss-loot-N` nur mit
##      N < boss_loot_claim_count, `stack-N` nur mit N < next_stack_number
##      (SAVE_INSTANCE_ID_NOT_ISSUED), sonst kollidierte der nächste Fund
##   5. Upgrades: Stufe ab 0 (SAVE_INVALID_ITEM_UPGRADES), nur für Instanzen in einem Raster
##      (SAVE_ITEM_UPGRADES_UNKNOWN_INSTANCE), höchstens so viele Stufen wie Schritte in der
##      `ItemUpgradeConfig` (SAVE_ITEM_UPGRADE_LEVEL_TOO_HIGH)
##   6. Qualität (PRD Crafting-Qualität 6): bekannte Stufe (SAVE_INVALID_ITEM_QUALITIES), nur für
##      Instanzen in einem Raster (SAVE_ITEM_QUALITY_UNKNOWN_INSTANCE), nur für Ausrüstung und nie
##      für Rahmen (SAVE_ITEM_QUALITY_NOT_ALLOWED). Boss-Beute darf eine haben: Höhere Boss-Stufen
##      geben sie (PRD Balancing-Leiter 7.3, ersetzt „Boss-Beute bekommt nie Qualität“).
##   7. Kunstwerk-Effekte: nur für Instanzen in einem Raster (SAVE_ARTWORK_EFFECT_UNKNOWN_INSTANCE),
##      bekannte Effekt-ID im Pool (SAVE_INVALID_ARTWORK_EFFECT), nur an einem Kunstwerk
##      (SAVE_ARTWORK_EFFECT_WITHOUT_ARTWORK)
##   8. Verbrauchsgüter, Relikte und verderbte Runen (SAVE_CORRUPTED_RUNE_UNKNOWN_INSTANCE)
## Überlappungen und Positionen außerhalb des Rasters lehnt die Prüfung nicht ab: Das repariert
## `InventoryGrid.repair_grid_layouts` danach (die Formen können sich zwischen zwei Versionen
## ändern).


## Erfolg, wenn der Spielstand zum Inhalt passt, sonst die erste Ablehnung als `Outcome.failure()`.
static func check(save_data: SaveData, game_content: GameContent) -> Outcome:
	var checks: Array[Callable] = [
		_check_skills,
		_check_grid_items,
		_check_instance_ids,
		_check_item_upgrades,
		_check_item_qualities,
		_check_artwork_effects,
		_check_consumables,
		_check_relics,
		_check_corrupted_runes,
		_check_gear
	]
	for single_check in checks:
		var outcome: Outcome = single_check.call(save_data, game_content)
		if not outcome.is_ok:
			return outcome
	return Outcome.success()


## Gewürfelte Werte gehören zu einem Rüstungs- oder Schmuckstück, das es gibt
## (SAVE_GEAR_AFFIXES_UNKNOWN_INSTANCE sonst), und passen zu den Affixen des Inhalts
## (SAVE_INVALID_GEAR_AFFIXES sonst, `GearAffixCheck`).
static func _check_gear(save_data: SaveData, game_content: GameContent) -> Outcome:
	var item_id_by_instance_id := _map_instances_to_items(save_data)
	var gear := save_data.meta_progression.gear
	for instance_id in gear.pieces:
		var item := game_content.get_item(item_id_by_instance_id.get(instance_id, ""))
		var equipment := item as GridEquipmentItemDef
		if equipment == null or not GearAffixConfig.GEAR_SLOTS.has(equipment.equipment_slot):
			return Outcome.failure(
				ErrorCodes.SAVE_GEAR_AFFIXES_UNKNOWN_INSTANCE,
				'gear: "%s" ist kein Rüstungs- oder Schmuckstück im Besitz.' % instance_id
			)
		var problem := GearAffixCheck.find_problem(
			gear.pieces[instance_id], game_content.gear_affixes
		)
		if not problem.is_empty():
			return Outcome.failure(
				ErrorCodes.SAVE_INVALID_GEAR_AFFIXES, 'gear: "%s": %s' % [instance_id, problem]
			)
	for waiting in gear.pending:
		if waiting.affixes == null:
			continue
		var waiting_problem := GearAffixCheck.find_problem(
			waiting.affixes, game_content.gear_affixes
		)
		if not waiting_problem.is_empty():
			return Outcome.failure(
				ErrorCodes.SAVE_INVALID_GEAR_AFFIXES,
				'gear: wartendes "%s": %s' % [waiting.item_id, waiting_problem]
			)
	return Outcome.success()


## Jedes Verbrauchsgut im Bestand gibt es im Katalog (SAVE_UNKNOWN_CONSUMABLE sonst).
static func _check_consumables(save_data: SaveData, game_content: GameContent) -> Outcome:
	for consumable_id in save_data.meta_progression.consumables:
		if (
			game_content.consumables == null
			or not game_content.consumables.has_consumable(consumable_id)
		):
			return Outcome.failure(
				ErrorCodes.SAVE_UNKNOWN_CONSUMABLE,
				'meta_progression.consumables: "%s" ist kein Verbrauchsgut.' % consumable_id
			)
	return Outcome.success()


## Die Relikte passen zum Inhalt (PRD_Sockel_Praegen 5.2): Jedes Relikt im Lager hat Würfe und jeder
## Wurf ein Relikt im Lager mit einer ID unter dem Zähler, jedes geprägte und wartende Relikt steht
## im Katalog und Sockel gibt es nur an Ausrüstung. Mehr belegte Sockel, als das Item hat, lehnt die
## Prüfung nicht ab: Nach einer Config-Änderung bleiben sie gespeichert, wirken aber nicht.
static func _check_relics(save_data: SaveData, game_content: GameContent) -> Outcome:
	var relics := save_data.meta_progression.relics
	var item_by_instance := _map_instances_to_items(save_data)
	for instance_id in item_by_instance:
		var is_relic := game_content.get_item(item_by_instance[instance_id]) is RelicItemDef
		if is_relic and not relics.relic_rolls.has(instance_id):
			return _relic_failure(
				ErrorCodes.SAVE_RELIC_UNKNOWN_INSTANCE, "%s hat keine Würfe." % instance_id
			)
	for instance_id in relics.relic_rolls:
		var number := instance_id.trim_prefix(RelicHoldings.INSTANCE_ID_PREFIX)
		if (
			not item_by_instance.has(instance_id)
			or not game_content.get_item(item_by_instance[instance_id]) is RelicItemDef
			or not number.is_valid_int()
			or int(number) >= relics.next_relic_number
		):
			return _relic_failure(
				ErrorCodes.SAVE_RELIC_UNKNOWN_INSTANCE, "%s ist kein Relikt im Lager." % instance_id
			)
	var minted_list: Array[MintedRelic] = relics.pending.duplicate()
	for instance_id in relics.item_sockets:
		# Fassungen des Passivbaums tragen auch Relikte; unbekannte räumt `RelicSocketCleanup` auf.
		if TreeSockets.is_holder(instance_id):
			minted_list.append_array(relics.get_sockets(instance_id))
			continue
		if not game_content.get_item(item_by_instance.get(instance_id, "")) is GridEquipmentItemDef:
			return _relic_failure(
				ErrorCodes.SAVE_RELIC_UNKNOWN_INSTANCE, "%s trägt keine Sockel." % instance_id
			)
		minted_list.append_array(relics.get_sockets(instance_id))
	for minted in minted_list:
		if game_content.relics == null or not game_content.relics.has_relic(minted.relic_id):
			return _relic_failure(
				ErrorCodes.SAVE_UNKNOWN_RELIC, '"%s" ist kein Relikt.' % minted.relic_id
			)
	return Outcome.success()


## Die verderbten Runen passen zum Besitz (PRD Barriere/Schwarzglut/Verderben 6.6): Jedes Stück in
## einem Container und jede verderbte Rune in einem Runenplatz hat Daten unter ihrer Instanz-ID, mit
## derselben Rune und Stufe; kein Stück liegt an zwei Stellen, und seine Nummer liegt unter dem
## Zähler. Daten ohne Stück lehnt die Prüfung nicht ab: Sie räumt `StaffRuneCleanup` auf. Jeder
## Bonus steht in `RuneCorruptionConfig.bonuses` und sein Element passt
## (SAVE_CORRUPTED_RUNE_UNKNOWN_BONUS sonst; eine Kennung umbenennen braucht eine Migration).
static func _check_corrupted_runes(save_data: SaveData, game_content: GameContent) -> Outcome:
	var store := save_data.meta_progression.corrupted_runes
	var corruption := game_content.runes.corruption if game_content.runes != null else null
	for instance_id in store.runes:
		var bonus_problem := _find_bonus_problem(store.runes[instance_id], corruption)
		if not bonus_problem.is_empty():
			return Outcome.failure(
				ErrorCodes.SAVE_CORRUPTED_RUNE_UNKNOWN_BONUS,
				"meta_progression.corrupted_runes: " + bonus_problem
			)
	var placed: Dictionary[String, bool] = {}
	for grid_entry in save_data.get_all_grid_entries():
		var item := game_content.get_item(grid_entry.item_id) as CorruptedRuneItemDef
		if item == null:
			continue
		var problem := _find_corrupted_problem(
			store, grid_entry.instance_id, item.support_rune.id, item.level, placed
		)
		if not problem.is_empty():
			return _corrupted_failure(problem)
	var staff_runes := save_data.meta_progression.staff_runes
	for staff_id in staff_runes.sets:
		for slot_index in staff_runes.sets[staff_id].get_occupied_slots():
			var socketed := staff_runes.sets[staff_id].get_support(slot_index)
			if not socketed.is_corrupted():
				continue
			var problem := _find_corrupted_problem(
				store, socketed.instance_id, socketed.rune_id, socketed.level, placed
			)
			if not problem.is_empty():
				return _corrupted_failure(problem)
	return Outcome.success()


## Was an dieser Stelle eines Stücks nicht stimmt; leer, wenn alles passt. Merkt die Stelle in
## `placed`.
static func _find_corrupted_problem(
	store: CorruptedRunes,
	instance_id: String,
	rune_id: StringName,
	level: int,
	placed: Dictionary[String, bool]
) -> String:
	var rune := store.get_rune(instance_id)
	if rune == null:
		return "%s hat keine Daten." % instance_id
	if rune.rune_id != rune_id or rune.level != level:
		return (
			"%s passt nicht zu seinen Daten (%s, Stufe %d)."
			% [instance_id, rune.rune_id, rune.level]
		)
	if placed.has(instance_id):
		return "%s liegt an zwei Stellen." % instance_id
	var number := instance_id.trim_prefix(CorruptedRunes.INSTANCE_ID_PREFIX)
	if (
		not instance_id.begins_with(CorruptedRunes.INSTANCE_ID_PREFIX)
		or not _is_issued_number(number, store.next_rune_number)
	):
		return "%s wurde nie vergeben." % instance_id
	placed[instance_id] = true
	return ""


## Der Bonus eines Stücks steht in der Liste und sein Element passt dazu (`fits_element`); ohne
## Bonus kein Element. Leer, wenn alles passt.
static func _find_bonus_problem(rune: CorruptedRune, corruption: RuneCorruptionConfig) -> String:
	if not rune.has_bonus():
		if rune.bonus_element == Element.Kind.NONE:
			return ""
		return "%s hat ein Element ohne Bonus." % rune.instance_id
	var bonus := corruption.get_bonus(rune.bonus_id) if corruption != null else null
	if bonus == null:
		return '%s hat einen unbekannten Bonus "%s".' % [rune.instance_id, rune.bonus_id]
	if not bonus.fits_element(rune.bonus_element):
		return "%s: Das Element passt nicht zum Bonus %s." % [rune.instance_id, rune.bonus_id]
	return ""


static func _corrupted_failure(detail: String) -> Outcome:
	return Outcome.failure(
		ErrorCodes.SAVE_CORRUPTED_RUNE_UNKNOWN_INSTANCE,
		"meta_progression.corrupted_runes: " + detail
	)


static func _relic_failure(code: String, detail: String) -> Outcome:
	return Outcome.failure(code, "meta_progression.relics: " + detail)


static func _check_skills(save_data: SaveData, game_content: GameContent) -> Outcome:
	for skill_type: Skills.SkillType in Skills.SkillType.values():
		var max_level := game_content.get_skill_config(skill_type).max_level
		var level := save_data.skills.get_progress(skill_type).level
		if level > max_level:
			return Outcome.failure(
				ErrorCodes.SAVE_INVALID_SKILL,
				(
					"%s.%s: Level %d liegt über dem Höchstlevel %d."
					% [SaveData.KEY_SKILLS, SaveData.get_skill_key(skill_type), level, max_level]
				)
			)
	return Outcome.success()


static func _check_grid_items(save_data: SaveData, game_content: GameContent) -> Outcome:
	var shape_by_item_id := game_content.get_item_shapes_by_item_id()
	var seen_instance_ids: Dictionary[String, bool] = {}
	var containers: Array[_ContainerContents] = _collect_containers(save_data, game_content)
	for contents in containers:
		for grid_entry in contents.entries:
			var entry_outcome := _check_grid_entry(
				grid_entry, contents.container_def, game_content, shape_by_item_id
			)
			if not entry_outcome.is_ok:
				return entry_outcome
			if seen_instance_ids.has(grid_entry.instance_id):
				return Outcome.failure(
					ErrorCodes.GRID_DUPLICATE_INSTANCE,
					'Die Instanz "%s" liegt mehrfach in den Containern.' % grid_entry.instance_id
				)
			seen_instance_ids[grid_entry.instance_id] = true
	return _check_bag_owners(save_data, game_content)


## Aktives Raster, Lager und jede Tasche mit Inhalt, je mit der Filter-Definition. Eine Tasche, die
## es nicht im Lager gibt, hat keine Definition und kommt nicht vor (`_check_bag_owners` meldet
## sie).
static func _collect_containers(
	save_data: SaveData, game_content: GameContent
) -> Array[_ContainerContents]:
	var grid_config := game_content.inventory_grid_config
	var containers: Array[_ContainerContents] = [
		_ContainerContents.create(
			grid_config.get_container_def(GridLayouts.GridName.ACTIVE), save_data.active_grid
		),
		_ContainerContents.create(
			grid_config.get_container_def(GridLayouts.GridName.STORAGE), save_data.storage_grid
		),
	]
	for container_id in save_data.holdings.bag_contents:
		var container_def := save_data.holdings.get_container_def(container_id, game_content)
		if container_def != null:
			containers.append(
				_ContainerContents.create(
					container_def, save_data.holdings.get_bag_entries(container_id)
				)
			)
	return containers


## Gehört jeder Inhalt zu einer Tasche, die im Lager liegt?
static func _check_bag_owners(save_data: SaveData, game_content: GameContent) -> Outcome:
	for bag_id in save_data.holdings.bag_contents:
		if save_data.holdings.get_container_def(bag_id, game_content) == null:
			return Outcome.failure(
				ErrorCodes.SAVE_BAG_CONTENTS_UNKNOWN_BAG,
				'bag_contents: "%s" ist keine Tasche oder kein Stationsfach im Lager.' % bag_id
			)
	return Outcome.success()


static func _check_grid_entry(
	grid_entry: GridItemEntry,
	container_def: ContainerDef,
	game_content: GameContent,
	shape_by_item_id: Dictionary[String, ItemShape]
) -> Outcome:
	var item := game_content.get_item(grid_entry.item_id)
	if item == null:
		return Outcome.failure(
			ErrorCodes.SAVE_UNKNOWN_ITEM,
			(
				'Container: unbekannte Item-ID "%s" (Instanz "%s").'
				% [grid_entry.item_id, grid_entry.instance_id]
			)
		)
	if not container_def.accepts(item):
		return Outcome.failure(
			ErrorCodes.SAVE_CONTAINER_REJECTS_ITEM,
			(
				'Container: "%s" passt nicht in den Filter des Containers (Instanz "%s").'
				% [grid_entry.item_id, grid_entry.instance_id]
			)
		)
	var item_shape: ItemShape = shape_by_item_id.get(grid_entry.item_id, null)
	if item_shape == null or item_shape.get_cells().is_empty():
		return Outcome.failure(
			ErrorCodes.GRID_UNKNOWN_ITEM,
			(
				'Container: "%s" hat keine gültige Form (Instanz "%s").'
				% [grid_entry.item_id, grid_entry.instance_id]
			)
		)
	var stack_max := 1
	if item is StackableItemDef:
		stack_max = (item as StackableItemDef).stack_max
	if grid_entry.count < 1 or grid_entry.count > stack_max:
		return Outcome.failure(
			ErrorCodes.SAVE_INVALID_STACK_COUNT,
			(
				'Container: "%s" hat %d Stück, erlaubt sind 1 bis %d (Instanz "%s").'
				% [grid_entry.item_id, grid_entry.count, stack_max, grid_entry.instance_id]
			)
		)
	return Outcome.success()


static func _check_instance_ids(save_data: SaveData, _game_content: GameContent) -> Outcome:
	var issued_count_by_prefix: Dictionary[String, int] = {
		JewelcraftingCraft.INSTANCE_ID_PREFIX: save_data.account_stats.equipment_crafted_count,
		BossLootClaim.INSTANCE_ID_PREFIX: save_data.boss_loot_claim_count,
		ItemHoldings.STACK_ID_PREFIX: save_data.holdings.next_stack_number,
		GearAffixStore.INSTANCE_ID_PREFIX: save_data.meta_progression.gear.next_number,
	}
	for grid_entry in save_data.get_all_grid_entries():
		for prefix in issued_count_by_prefix:
			if not grid_entry.instance_id.begins_with(prefix):
				continue
			var number_text := grid_entry.instance_id.trim_prefix(prefix)
			if not _is_issued_number(number_text, issued_count_by_prefix[prefix]):
				return Outcome.failure(
					ErrorCodes.SAVE_INSTANCE_ID_NOT_ISSUED,
					(
						'Raster: Instanz "%s" wurde nie vergeben (%s0 bis %s%d sind vergeben).'
						% [
							grid_entry.instance_id,
							prefix,
							prefix,
							issued_count_by_prefix[prefix] - 1
						]
					)
				)
	return Outcome.success()


## Ist der Text eine Zahl ohne Vorzeichen und ohne führende Nullen, die kleiner als `issued_count`
## ist? Nur so entsteht eine ID, die `crafted-<n>` bzw. `boss-loot-<n>` je vergeben hat.
static func _is_issued_number(number_text: String, issued_count: int) -> bool:
	if not number_text.is_valid_int():
		return false
	var number := number_text.to_int()
	return str(number) == number_text and number >= 0 and number < issued_count


static func _check_item_upgrades(save_data: SaveData, game_content: GameContent) -> Outcome:
	var item_id_by_instance_id: Dictionary[String, String] = {}
	for grid_entry in save_data.get_all_grid_entries():
		item_id_by_instance_id[grid_entry.instance_id] = grid_entry.item_id

	for instance_id in save_data.item_upgrades:
		var level := save_data.item_upgrades[instance_id]
		if level < 0:
			return Outcome.failure(
				ErrorCodes.SAVE_INVALID_ITEM_UPGRADES,
				(
					'item_upgrades: Stufe von "%s" muss eine ganze Zahl ab 0 sein (ist %d).'
					% [instance_id, level]
				)
			)
		if not item_id_by_instance_id.has(instance_id):
			return Outcome.failure(
				ErrorCodes.SAVE_ITEM_UPGRADES_UNKNOWN_INSTANCE,
				'item_upgrades: unbekannte Instanz "%s".' % instance_id
			)
		var item_id := item_id_by_instance_id[instance_id]
		var highest_level := game_content.item_upgrade_config.get_steps(item_id).size()
		if level > highest_level:
			return Outcome.failure(
				ErrorCodes.SAVE_ITEM_UPGRADE_LEVEL_TOO_HIGH,
				(
					'item_upgrades: "%s" (%s) hat Stufe %d, die höchste ist %d.'
					% [instance_id, item_id, level, highest_level]
				)
			)
	return Outcome.success()


static func _check_item_qualities(save_data: SaveData, game_content: GameContent) -> Outcome:
	var item_id_by_instance_id := _map_instances_to_items(save_data)
	for instance_id in save_data.item_qualities:
		var tier_value := save_data.item_qualities[instance_id]
		if not ItemQuality.Tier.values().has(tier_value):
			return Outcome.failure(
				ErrorCodes.SAVE_INVALID_ITEM_QUALITIES,
				'item_qualities: "%s" hat die unbekannte Stufe %d.' % [instance_id, tier_value]
			)
		if not item_id_by_instance_id.has(instance_id):
			return Outcome.failure(
				ErrorCodes.SAVE_ITEM_QUALITY_UNKNOWN_INSTANCE,
				'item_qualities: unbekannte Instanz "%s".' % instance_id
			)
		var item_id := item_id_by_instance_id[instance_id]
		var item := game_content.get_item(item_id) as GridEquipmentItemDef
		if item == null or item.frame != null:
			return Outcome.failure(
				ErrorCodes.SAVE_ITEM_QUALITY_NOT_ALLOWED,
				'item_qualities: "%s" (%s) darf keine Qualität haben.' % [instance_id, item_id]
			)
	return Outcome.success()


static func _check_artwork_effects(save_data: SaveData, game_content: GameContent) -> Outcome:
	var item_id_by_instance_id := _map_instances_to_items(save_data)
	for instance_id in save_data.item_artwork_effects:
		var effect_id := save_data.item_artwork_effects[instance_id]
		if not item_id_by_instance_id.has(instance_id):
			return Outcome.failure(
				ErrorCodes.SAVE_ARTWORK_EFFECT_UNKNOWN_INSTANCE,
				'item_artwork_effects: unbekannte Instanz "%s".' % instance_id
			)
		if game_content.find_artwork_effect(effect_id) == null:
			return Outcome.failure(
				ErrorCodes.SAVE_INVALID_ARTWORK_EFFECT,
				(
					'item_artwork_effects: "%s" hat den unbekannten Effekt "%s".'
					% [instance_id, effect_id]
				)
			)
		var quality: int = save_data.item_qualities.get(instance_id, ItemQuality.Tier.NORMAL)
		if quality != ItemQuality.Tier.ARTWORK:
			return Outcome.failure(
				ErrorCodes.SAVE_ARTWORK_EFFECT_WITHOUT_ARTWORK,
				(
					'item_artwork_effects: "%s" ist kein Kunstwerk, hat aber einen Effekt.'
					% instance_id
				)
			)
	return Outcome.success()


static func _map_instances_to_items(save_data: SaveData) -> Dictionary[String, String]:
	var item_id_by_instance_id: Dictionary[String, String] = {}
	for grid_entry in save_data.get_all_grid_entries():
		item_id_by_instance_id[grid_entry.instance_id] = grid_entry.item_id
	return item_id_by_instance_id


## Die Einträge eines Containers mit seiner Filter-Definition (Eingabe von `_check_grid_items`).
class _ContainerContents:
	extends RefCounted

	var container_def: ContainerDef
	var entries: Array[GridItemEntry] = []

	static func create(
		def: ContainerDef, container_entries: Array[GridItemEntry]
	) -> _ContainerContents:
		var contents := _ContainerContents.new()
		contents.container_def = def
		contents.entries = container_entries
		return contents
