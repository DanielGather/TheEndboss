class_name RuneSocketing
extends RefCounted
## Runen in einen Stab einsetzen und herausnehmen (PRD Stäbe/Runen/Passivbaum 5.2): jederzeit
## außerhalb eines Kampfs, ohne Kosten. Reine Entscheidungen (Regel 5); Erfolg ist ein
## `RuneSocketPlan` mit Besitz und Runen danach, der Eingang bleibt unverändert.

## Der Platz der Fertigkeits-Rune; die Plätze der Unterstützungs-Runen zählen ab 0.
const SKILL_SLOT: int = -1


## Setzt ein Stück dieser Rune (`rune_item_id`, ein Stapel im Besitz) in den Platz des Stabs.
## Fehlschlag, in dieser Reihenfolge: RUNE_UNKNOWN_STAFF (die Instanz ist kein Stab im Besitz),
## RUNE_NOT_OWNED (keine Rune oder keine im Besitz), RUNE_WRONG_KIND (Fertigkeits-Rune in einen
## Unterstützungs-Platz oder umgekehrt), RUNE_UNKNOWN_SLOT (den Platz hat der Stab nicht),
## RUNE_SLOT_OCCUPIED, RUNE_DUPLICATE_SUPPORT (dieselbe Unterstützungs-Rune steckt schon, egal
## auf welcher Stufe).
static func plan_insert(
	holdings: ItemHoldings,
	staff_runes: StaffRunes,
	item_qualities: Dictionary[String, int],
	staff_instance_id: String,
	rune_item_id: String,
	slot_index: int,
	game_content: GameContent
) -> Outcome:
	var staff := _find_staff(holdings, staff_instance_id, game_content)
	if staff == null:
		return _unknown_staff()
	var rune_item := game_content.get_item(rune_item_id) as RuneItemDef
	if rune_item == null or holdings.count_of(rune_item_id) < 1:
		return Outcome.failure(ErrorCodes.RUNE_NOT_OWNED, "Diese Rune hast du nicht.")
	if rune_item.is_skill_rune() != (slot_index == SKILL_SLOT):
		return Outcome.failure(
			ErrorCodes.RUNE_WRONG_KIND, "Diese Rune passt nicht in diese Art von Runenplatz."
		)

	var rune_set := staff_runes.get_set(staff_instance_id)
	var holdings_after := holdings.with_taken(rune_item_id, 1, game_content)
	if slot_index == SKILL_SLOT:
		if not String(rune_set.skill_rune_id).is_empty():
			return _occupied()
		return RuneSocketPlan.create(
			holdings_after,
			staff_runes.with_set(staff_instance_id, rune_set.with_skill(rune_item.get_rune_id()))
		)

	var slot_count := StaffRules.support_slot_count_for(
		staff,
		ItemQuality.get_tier(item_qualities, staff_instance_id),
		game_content.staff_config,
		staff_instance_id
	)
	if slot_index < 0 or slot_index >= slot_count:
		return Outcome.failure(
			ErrorCodes.RUNE_UNKNOWN_SLOT, "Diesen Runenplatz hat der Stab nicht."
		)
	if rune_set.get_support(slot_index) != null:
		return _occupied()
	if (
		rune_set.count_support_rune(rune_item.get_rune_id())
		>= StaffRules.max_copies_of_support(staff)
	):
		return Outcome.failure(
			ErrorCodes.RUNE_DUPLICATE_SUPPORT,
			"Dieselbe Unterstützungs-Rune passt nur einmal in einen Stab."
		)
	var socketed := SocketedRune.create(rune_item.get_rune_id(), rune_item.level)
	return RuneSocketPlan.create(
		holdings_after,
		staff_runes.with_set(staff_instance_id, rune_set.with_support(slot_index, socketed))
	)


## Setzt die Rune in den Platz; steckt dort schon eine, kommt sie in einem Schritt zurück in Taschen
## oder Lager (PRD GUI-Untermenüs P1: Tauschen im Runenwahl-Fenster). Fehlschlag wie `plan_remove`
## und `plan_insert`; dann bleibt alles, wie es war.
static func plan_swap(
	holdings: ItemHoldings,
	staff_runes: StaffRunes,
	item_qualities: Dictionary[String, int],
	staff_instance_id: String,
	rune_item_id: String,
	slot_index: int,
	game_content: GameContent
) -> Outcome:
	var removal := plan_remove(holdings, staff_runes, staff_instance_id, slot_index, game_content)
	if removal.code == ErrorCodes.RUNE_SLOT_EMPTY:
		removal = RuneSocketPlan.create(holdings, staff_runes)
	if not removal.is_ok:
		return removal
	var emptied := removal as RuneSocketPlan
	return plan_insert(
		emptied.holdings,
		emptied.staff_runes,
		item_qualities,
		staff_instance_id,
		rune_item_id,
		slot_index,
		game_content
	)


## Nimmt die Rune aus dem Platz des Stabs; sie kommt in Taschen oder Lager zurück. Fehlschlag:
## RUNE_UNKNOWN_STAFF, RUNE_SLOT_EMPTY oder RUNE_NO_STORAGE_SPACE (dann bleibt sie im Stab).
static func plan_remove(
	holdings: ItemHoldings,
	staff_runes: StaffRunes,
	staff_instance_id: String,
	slot_index: int,
	game_content: GameContent
) -> Outcome:
	if _find_staff(holdings, staff_instance_id, game_content) == null:
		return _unknown_staff()
	var rune_set := staff_runes.get_set(staff_instance_id)
	var rune_item_id := ""
	var set_after := rune_set
	if slot_index == SKILL_SLOT:
		if not String(rune_set.skill_rune_id).is_empty():
			rune_item_id = RuneItemDef.skill_item_id(rune_set.skill_rune_id)
		set_after = rune_set.with_skill(&"")
	elif rune_set.get_support(slot_index) != null:
		var socketed := rune_set.get_support(slot_index)
		rune_item_id = RuneItemDef.support_item_id(socketed.rune_id, socketed.level)
		set_after = rune_set.without_support(slot_index)
	if rune_item_id.is_empty():
		return Outcome.failure(
			ErrorCodes.RUNE_SLOT_EMPTY, "In diesem Runenplatz steckt keine Rune."
		)

	var insertion := holdings.with_material_added(rune_item_id, 1, game_content)
	if insertion.leftover_count > 0:
		return Outcome.failure(
			ErrorCodes.RUNE_NO_STORAGE_SPACE,
			"Im Lager ist kein Platz für die Rune. Sie bleibt im Stab."
		)
	return RuneSocketPlan.create(
		insertion.holdings, staff_runes.with_set(staff_instance_id, set_after)
	)


## Wie viele Fertigkeits-Runen der Spieler besitzt: in Stäben und als Stapel im Besitz.
static func count_owned_skill_runes(
	holdings: ItemHoldings, staff_runes: StaffRunes, game_content: GameContent
) -> int:
	var owned := staff_runes.count_skill_runes()
	for grid_entry in holdings.get_all_entries():
		var rune_item := game_content.get_item(grid_entry.item_id) as RuneItemDef
		if rune_item != null and rune_item.is_skill_rune():
			owned += grid_entry.count
	return owned


static func _find_staff(
	holdings: ItemHoldings, staff_instance_id: String, game_content: GameContent
) -> StaffItemDef:
	var staff_entry := holdings.find_entry(staff_instance_id)
	if staff_entry == null:
		return null
	return game_content.get_item(staff_entry.item_id) as StaffItemDef


static func _unknown_staff() -> Outcome:
	return Outcome.failure(ErrorCodes.RUNE_UNKNOWN_STAFF, "Das ist kein Stab in deinem Besitz.")


static func _occupied() -> Outcome:
	return Outcome.failure(
		ErrorCodes.RUNE_SLOT_OCCUPIED, "In diesem Runenplatz steckt schon eine Rune."
	)
