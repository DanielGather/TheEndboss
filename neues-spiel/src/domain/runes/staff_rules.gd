class_name StaffRules
extends RefCounted
## Regeln für Stäbe im Besitz (PRD Stäbe/Runen/Passivbaum 4.1 und 4.2): wie viele Runenplätze ein
## Stab trägt, dass nur ein Stab im aktiven Raster liegt und dass der letzte Stab im Besitz bleibt.
## Reine Funktionen (Regel 5).


## Plätze für Unterstützungs-Runen dieses Stabs mit dieser Qualität: die des Stabs plus der Bonus
## der Stufe, höchstens `StaffConfig.max_support_slots`, dann `extra_slots` darüber hinaus
## (Kernregel Fünfter Platz des Runenmeisters, `StaffRuneRules`). Nie gespeichert, immer berechnet
## (wie die Relikt-Sockel). `instance_id` nennt die Instanz eines Stabs, der seine Plätze würfelt;
## ohne sie gilt die niedrigste Zahl.
static func support_slot_count_for(
	staff: StaffItemDef,
	quality: ItemQuality.Tier,
	config: StaffConfig,
	instance_id: String = "",
	extra_slots: int = 0
) -> int:
	return (
		mini(
			get_base_slot_count(staff, instance_id) + config.get_extra_support_slots(quality),
			config.max_support_slots
		)
		+ maxi(0, extra_slots)
	)


## Die Plätze dieses Stabs ohne Qualitätsbonus. Ein Stab mit `support_slot_count_max` würfelt sie
## je Instanz: fest aus der Instanz-ID, bei jedem Lesen dieselben (wie der Typ eines Rahmens ohne
## gespeicherten Wurf, `FrameTypeRoll.resolve`).
static func get_base_slot_count(staff: StaffItemDef, instance_id: String = "") -> int:
	var spread := staff.support_slot_count_max - staff.support_slot_count
	if spread <= 0 or instance_id.is_empty():
		return staff.support_slot_count
	return staff.support_slot_count + hash(instance_id) % (spread + 1)


## Der Stab im aktiven Raster, oder `null`, wenn dort keiner liegt.
static func find_active_staff_entry(
	holdings: ItemHoldings, game_content: GameContent
) -> GridItemEntry:
	for grid_entry in holdings.active_grid:
		if game_content.get_item(grid_entry.item_id) is StaffItemDef:
			return grid_entry
	return null


## Wie viele Stäbe im Besitz liegen (aktives Raster, Lager, Taschen, Fächer).
static func count_owned_staffs(holdings: ItemHoldings, game_content: GameContent) -> int:
	var staff_count := 0
	for grid_entry in holdings.get_all_entries():
		if game_content.get_item(grid_entry.item_id) is StaffItemDef:
			staff_count += 1
	return staff_count


## Darf diese Instanz in diesen Container? Fehlschlag STAFF_ALREADY_ACTIVE, wenn sie ein Stab ist,
## ins aktive Raster soll und dort schon ein anderer liegt.
static func check_enters_container(
	holdings: ItemHoldings,
	moved_entry: GridItemEntry,
	target_container_id: String,
	game_content: GameContent
) -> Outcome:
	if target_container_id != ContainerIds.ACTIVE:
		return Outcome.success()
	if not game_content.get_item(moved_entry.item_id) is StaffItemDef:
		return Outcome.success()
	var active_staff := find_active_staff_entry(holdings, game_content)
	if active_staff == null or active_staff.instance_id == moved_entry.instance_id:
		return Outcome.success()
	return Outcome.failure(
		ErrorCodes.STAFF_ALREADY_ACTIVE, "Im aktiven Raster liegt schon ein Stab."
	)


## Wie oft dieselbe Unterstützungs-Rune in diesem Stab stecken darf: einmal, mit der
## Stabeigenschaft Resonanz so oft, wie sie sagt.
static func max_copies_of_support(staff: StaffItemDef) -> int:
	var duplicate_trait := staff.staff_trait as StaffTraitDuplicateSupport
	return duplicate_trait.max_copies if duplicate_trait != null else 1


## Dürfen diese Instanzen den Besitz verlassen (zerstören, verkaufen, einschmelzen)? Fehlschlag
## STAFF_HAS_RUNES, wenn in einem der Stäbe noch Runen stecken, und STAFF_LAST_ONE, wenn danach
## kein Stab mehr übrig wäre. Ohne Stab unter den Instanzen immer erlaubt.
static func check_may_leave(
	holdings: ItemHoldings,
	instance_ids: Array[String],
	game_content: GameContent,
	staff_runes: StaffRunes = null
) -> Outcome:
	var leaving_staffs := 0
	for instance_id in instance_ids:
		var grid_entry := holdings.find_entry(instance_id)
		if grid_entry != null and game_content.get_item(grid_entry.item_id) is StaffItemDef:
			leaving_staffs += 1
			if staff_runes != null and staff_runes.has_runes(instance_id):
				return Outcome.failure(
					ErrorCodes.STAFF_HAS_RUNES,
					"In diesem Stab stecken noch Runen. Nimm sie zuerst heraus."
				)
	if leaving_staffs == 0 or leaving_staffs < count_owned_staffs(holdings, game_content):
		return Outcome.success()
	return Outcome.failure(
		ErrorCodes.STAFF_LAST_ONE,
		"Dein letzter Stab lässt sich nicht zerstören, verkaufen oder einschmelzen."
	)
