class_name RuneSocketing
extends RefCounted
## Runen in einen Stab einsetzen und herausnehmen (PRD Stäbe/Runen/Passivbaum 5.2): jederzeit
## außerhalb eines Kampfs, ohne Kosten. Reine Entscheidungen (Regel 5); Erfolg ist ein
## `RuneSocketPlan` mit Besitz und Runen danach, der Eingang bleibt unverändert. Eine verderbte Rune
## (Einzelstück, PRD Barriere/Schwarzglut/Verderben 6.6) behält ihre Instanz-ID; ihre Daten in
## `CorruptedRunes` ändern sich dabei nicht.

## Der Platz der Fertigkeits-Rune; die Plätze der Unterstützungs-Runen zählen ab 0.
const SKILL_SLOT: int = -1
## Der Bindungsplatz eines Boss-Stabs: die zweite Fertigkeits-Rune (PRD Zauber, Auslöser,
## Runenwörter 5.1).
const BOUND_SLOT: int = -2
## Der Auslöser-Platz eines Boss-Stabs: die Auslöser-Rune.
const TRIGGER_SLOT: int = -3


## Setzt ein Stück dieser Rune (`rune_item_id`, ein Stapel im Besitz) in den Platz des Stabs.
## Fehlschlag, in dieser Reihenfolge: RUNE_UNKNOWN_STAFF (die Instanz ist kein Stab im Besitz),
## RUNE_NOT_OWNED (keine Rune oder keine im Besitz), RUNE_WRONG_KIND (Fertigkeits-Rune in einen
## Unterstützungs-Platz oder umgekehrt), RUNE_UNKNOWN_SLOT (den Platz hat der Stab nicht),
## RUNE_SLOT_OCCUPIED, RUNE_SLOT_BLOCKED (der Platz gehört zu einer gefräßigen Rune daneben; nur mit
## `corrupted_runes` geprüft), RUNE_DUPLICATE_SUPPORT (dieselbe Unterstützungs-Rune steckt schon,
## egal auf welcher Stufe). Bindungs- und Auslöser-Platz (PRD Zauber, Auslöser, Runenwörter 5.1):
## RUNE_NO_BOUND_SLOT (der Stab hat sie nicht, vor allem anderen nach RUNE_UNKNOWN_STAFF),
## RUNE_WRONG_TRIGGER_SLOT (eine Auslöser-Rune außerhalb des Auslöser-Platzes oder eine andere Rune
## darin), RUNE_BOUND_SAME_SPELL (dieselbe Fertigkeits-Rune in Haupt- und Bindungsplatz).
## `staff_rune_rules` (`null` = keine): die Regeln der Figur am Stab
## (Fünfter Platz, gebändigtes Gefräßig).
static func plan_insert(
	holdings: ItemHoldings,
	staff_runes: StaffRunes,
	item_qualities: Dictionary[String, int],
	staff_instance_id: String,
	rune_item_id: String,
	slot_index: int,
	game_content: GameContent,
	corrupted_runes: CorruptedRunes = null,
	staff_rune_rules: StaffRuneRules = null
) -> Outcome:
	var staff := _find_staff(holdings, staff_instance_id, game_content)
	if staff == null:
		return _unknown_staff()
	if _is_bound_pair_slot(slot_index) and not staff.has_bound_spell_slots:
		return Outcome.failure(
			ErrorCodes.RUNE_NO_BOUND_SLOT,
			"Dieser Stab hat keinen Bindungs- und Auslöser-Platz. Den haben nur Boss-Stäbe."
		)
	var trigger_item := game_content.get_item(rune_item_id) as TriggerRuneItemDef
	if trigger_item != null:
		return _plan_trigger(
			holdings, staff_runes, staff_instance_id, trigger_item, slot_index, game_content
		)
	var rune_item := game_content.get_item(rune_item_id) as RuneItemDef
	if rune_item == null or holdings.count_of(rune_item_id) < 1:
		return Outcome.failure(ErrorCodes.RUNE_NOT_OWNED, "Diese Rune hast du nicht.")
	if slot_index == TRIGGER_SLOT:
		return _wrong_trigger_slot()
	var is_skill_slot := slot_index == SKILL_SLOT or slot_index == BOUND_SLOT
	if rune_item.is_skill_rune() != is_skill_slot:
		return Outcome.failure(
			ErrorCodes.RUNE_WRONG_KIND, "Diese Rune passt nicht in diese Art von Runenplatz."
		)

	var holdings_after := holdings.with_taken(rune_item_id, 1, game_content)
	if is_skill_slot:
		return _plan_skill(
			holdings_after, staff_runes, staff_instance_id, rune_item.get_rune_id(), slot_index
		)

	return _plan_support(
		holdings_after,
		staff_runes,
		ItemQuality.get_tier(item_qualities, staff_instance_id),
		staff,
		staff_instance_id,
		SocketedRune.create(rune_item.get_rune_id(), rune_item.level),
		slot_index,
		game_content,
		corrupted_runes,
		staff_rune_rules
	)


## Setzt diese verderbte Rune (das Stück mit `rune_instance_id` im Besitz) in den Platz des Stabs.
## Fehlschlag wie `plan_insert`: RUNE_UNKNOWN_STAFF, RUNE_NOT_OWNED (kein verderbtes Stück im
## Besitz oder keine Daten dazu), RUNE_WRONG_KIND (Haupt- oder Bindungsplatz),
## RUNE_WRONG_TRIGGER_SLOT (der Auslöser-Platz),
## RUNE_UNKNOWN_SLOT, RUNE_SLOT_OCCUPIED, RUNE_SLOT_BLOCKED, RUNE_VORACIOUS_NO_SPACE (Gefräßig ohne
## freien Platz rechts daneben), RUNE_DUPLICATE_SUPPORT (verderbte und gewöhnliche Runen derselben
## Art zählen zusammen).
static func plan_insert_corrupted(
	holdings: ItemHoldings,
	staff_runes: StaffRunes,
	corrupted_runes: CorruptedRunes,
	item_qualities: Dictionary[String, int],
	staff_instance_id: String,
	rune_instance_id: String,
	slot_index: int,
	game_content: GameContent,
	staff_rune_rules: StaffRuneRules = null
) -> Outcome:
	var staff := _find_staff(holdings, staff_instance_id, game_content)
	if staff == null:
		return _unknown_staff()
	var rune_entry := holdings.find_entry(rune_instance_id)
	var rune := corrupted_runes.get_rune(rune_instance_id)
	if (
		rune_entry == null
		or rune == null
		or not game_content.get_item(rune_entry.item_id) is CorruptedRuneItemDef
	):
		return Outcome.failure(ErrorCodes.RUNE_NOT_OWNED, "Diese Rune hast du nicht.")
	if slot_index == TRIGGER_SLOT:
		return _wrong_trigger_slot()
	if slot_index == SKILL_SLOT or slot_index == BOUND_SLOT:
		return Outcome.failure(
			ErrorCodes.RUNE_WRONG_KIND, "Diese Rune passt nicht in diese Art von Runenplatz."
		)
	return _plan_support(
		holdings.without_instance(rune_instance_id),
		staff_runes,
		ItemQuality.get_tier(item_qualities, staff_instance_id),
		staff,
		staff_instance_id,
		SocketedRune.create(rune.rune_id, rune.level, rune.instance_id),
		slot_index,
		game_content,
		corrupted_runes,
		staff_rune_rules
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
	game_content: GameContent,
	corrupted_runes: CorruptedRunes = null,
	staff_rune_rules: StaffRuneRules = null
) -> Outcome:
	var removal := _empty_slot(holdings, staff_runes, staff_instance_id, slot_index, game_content)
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
		game_content,
		corrupted_runes,
		staff_rune_rules
	)


## Wie `plan_swap`, aber mit einer verderbten Rune (`plan_insert_corrupted`).
static func plan_swap_corrupted(
	holdings: ItemHoldings,
	staff_runes: StaffRunes,
	corrupted_runes: CorruptedRunes,
	item_qualities: Dictionary[String, int],
	staff_instance_id: String,
	rune_instance_id: String,
	slot_index: int,
	game_content: GameContent,
	staff_rune_rules: StaffRuneRules = null
) -> Outcome:
	var removal := _empty_slot(holdings, staff_runes, staff_instance_id, slot_index, game_content)
	if not removal.is_ok:
		return removal
	var emptied := removal as RuneSocketPlan
	return plan_insert_corrupted(
		emptied.holdings,
		emptied.staff_runes,
		corrupted_runes,
		item_qualities,
		staff_instance_id,
		rune_instance_id,
		slot_index,
		game_content,
		staff_rune_rules
	)


## Nimmt die Rune aus dem Platz des Stabs; sie kommt in Taschen oder Lager zurück, eine verderbte
## Rune mit ihrer Instanz-ID ins Lager. Fehlschlag: RUNE_UNKNOWN_STAFF, RUNE_SLOT_EMPTY oder
## RUNE_NO_STORAGE_SPACE (dann bleibt sie im Stab).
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
	var socketed := rune_set.get_support(slot_index)
	if slot_index == SKILL_SLOT:
		if not String(rune_set.skill_rune_id).is_empty():
			rune_item_id = RuneItemDef.skill_item_id(rune_set.skill_rune_id)
		set_after = rune_set.with_skill(&"")
	elif slot_index == BOUND_SLOT:
		if not String(rune_set.bound_skill_rune_id).is_empty():
			rune_item_id = RuneItemDef.skill_item_id(rune_set.bound_skill_rune_id)
		set_after = rune_set.with_bound_skill(&"")
	elif slot_index == TRIGGER_SLOT:
		rune_item_id = rune_set.get_trigger_item_id()
		set_after = rune_set.without_trigger()
	elif socketed != null:
		rune_item_id = socketed.get_item_id()
		set_after = rune_set.without_support(slot_index)
	if rune_item_id.is_empty():
		return Outcome.failure(
			ErrorCodes.RUNE_SLOT_EMPTY, "In diesem Runenplatz steckt keine Rune."
		)

	var holdings_after := _return_to_storage(holdings, rune_item_id, socketed, game_content)
	if holdings_after == null:
		return Outcome.failure(
			ErrorCodes.RUNE_NO_STORAGE_SPACE,
			"Im Lager ist kein Platz für die Rune. Sie bleibt im Stab."
		)
	return RuneSocketPlan.create(holdings_after, staff_runes.with_set(staff_instance_id, set_after))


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


## Die Zauber aller Fertigkeits-Runen, die der Spieler besitzt (in Stäben und im Besitz), je
## einmal, in der Reihenfolge des Katalogs (Zauberbund, PRD Karten, Builds und Entwicklungen 10.3).
static func list_owned_skill_spells(
	holdings: ItemHoldings, staff_runes: StaffRunes, game_content: GameContent
) -> Array[DungeonAbility.Id]:
	var owned_ids: Dictionary[StringName, bool] = {}
	for instance_id in staff_runes.sets:
		var rune_set: StaffRuneSet = staff_runes.sets[instance_id]
		owned_ids[rune_set.skill_rune_id] = true
		owned_ids[rune_set.bound_skill_rune_id] = true
	for grid_entry in holdings.get_all_entries():
		var rune_item := game_content.get_item(grid_entry.item_id) as RuneItemDef
		if rune_item != null and rune_item.is_skill_rune() and grid_entry.count > 0:
			owned_ids[rune_item.skill_rune.id] = true
	var spells: Array[DungeonAbility.Id] = []
	for skill_rune in game_content.runes.skill_runes:
		if skill_rune != null and owned_ids.has(skill_rune.id):
			spells.append(skill_rune.ability_id)
	return spells


## Der Besitz mit der Rune zurück; `null`, wenn kein Platz ist. Eine verderbte Rune (`socketed`
## mit Instanz-ID) kommt als Stück mit ihrer Instanz-ID ins Lager, sonst ein Stück vom Stapel.
static func _return_to_storage(
	holdings: ItemHoldings, rune_item_id: String, socketed: SocketedRune, game_content: GameContent
) -> ItemHoldings:
	if socketed != null and socketed.is_corrupted():
		var addition := holdings.add_equipment_to_storage(
			rune_item_id, socketed.instance_id, ErrorCodes.RUNE_NO_STORAGE_SPACE, "", game_content
		)
		return (addition as HoldingsAddition).holdings if addition.is_ok else null
	var insertion := holdings.with_material_added(rune_item_id, 1, game_content)
	return insertion.holdings if insertion.leftover_count == 0 else null


## Der Platz geleert (für das Tauschen); ein leerer Platz ist kein Fehler.
static func _empty_slot(
	holdings: ItemHoldings,
	staff_runes: StaffRunes,
	staff_instance_id: String,
	slot_index: int,
	game_content: GameContent
) -> Outcome:
	var removal := plan_remove(holdings, staff_runes, staff_instance_id, slot_index, game_content)
	if removal.code == ErrorCodes.RUNE_SLOT_EMPTY:
		return RuneSocketPlan.create(holdings, staff_runes)
	return removal


## Setzt diese Unterstützungs-Rune (aus dem Besitz schon genommen: `holdings_after`) in den Platz.
## Fehlschlag: RUNE_UNKNOWN_SLOT, RUNE_SLOT_OCCUPIED, RUNE_SLOT_BLOCKED, RUNE_VORACIOUS_NO_SPACE
## oder RUNE_DUPLICATE_SUPPORT. Gefräßig prüft es nur mit `corrupted_runes`.
static func _plan_support(
	holdings_after: ItemHoldings,
	staff_runes: StaffRunes,
	quality: ItemQuality.Tier,
	staff: StaffItemDef,
	staff_instance_id: String,
	socketed: SocketedRune,
	slot_index: int,
	game_content: GameContent,
	corrupted_runes: CorruptedRunes,
	staff_rune_rules: StaffRuneRules = null
) -> Outcome:
	var rune_set := staff_runes.get_set(staff_instance_id)
	var slot_count := StaffRules.support_slot_count_for(
		staff,
		quality,
		game_content.staff_config,
		staff_instance_id,
		StaffRuneRules.get_extra_slots(staff_rune_rules)
	)
	if slot_index < 0 or slot_index >= slot_count:
		return Outcome.failure(
			ErrorCodes.RUNE_UNKNOWN_SLOT, "Diesen Runenplatz hat der Stab nicht."
		)
	if rune_set.get_support(slot_index) != null:
		return _occupied()
	var span_check := _check_voracious(
		rune_set,
		socketed,
		slot_index,
		slot_count,
		corrupted_runes,
		game_content.runes,
		staff_rune_rules
	)
	if not span_check.is_ok:
		return span_check
	if rune_set.count_support_rune(socketed.rune_id) >= StaffRules.max_copies_of_support(staff):
		return Outcome.failure(
			ErrorCodes.RUNE_DUPLICATE_SUPPORT,
			"Dieselbe Unterstützungs-Rune passt nur einmal in einen Stab."
		)
	return RuneSocketPlan.create(
		holdings_after,
		staff_runes.with_set(staff_instance_id, rune_set.with_support(slot_index, socketed))
	)


## Gefräßig (PRD Barriere/Schwarzglut/Verderben 6.4): Der Platz darf nicht zu einer gefräßigen Rune
## daneben gehören, und eine gefräßige Rune braucht die Plätze rechts daneben frei.
static func _check_voracious(
	rune_set: StaffRuneSet,
	socketed: SocketedRune,
	slot_index: int,
	slot_count: int,
	corrupted_runes: CorruptedRunes,
	catalog: RuneCatalog,
	staff_rune_rules: StaffRuneRules = null
) -> Outcome:
	if corrupted_runes == null:
		return Outcome.success()
	var blocked := VoraciousSlots.get_blocked_slots(
		rune_set, corrupted_runes, catalog, staff_rune_rules
	)
	if blocked.has(slot_index):
		return Outcome.failure(
			ErrorCodes.RUNE_SLOT_BLOCKED, "Diesen Platz belegt die gefräßige Rune links daneben."
		)
	var span := VoraciousSlots.get_span(socketed, corrupted_runes, catalog, staff_rune_rules)
	for offset in range(1, span):
		if slot_index + offset >= slot_count or rune_set.get_support(slot_index + offset) != null:
			return Outcome.failure(
				ErrorCodes.RUNE_VORACIOUS_NO_SPACE,
				"Eine gefräßige Rune braucht auch den Platz rechts daneben frei."
			)
	return Outcome.success()


static func _find_staff(
	holdings: ItemHoldings, staff_instance_id: String, game_content: GameContent
) -> StaffItemDef:
	var staff_entry := holdings.find_entry(staff_instance_id)
	if staff_entry == null:
		return null
	return game_content.get_item(staff_entry.item_id) as StaffItemDef


## Bindungs- oder Auslöser-Platz?
static func _is_bound_pair_slot(slot_index: int) -> bool:
	return slot_index == BOUND_SLOT or slot_index == TRIGGER_SLOT


## Setzt diese Fertigkeits-Rune (aus dem Besitz schon genommen) in den Platz der Fertigkeits-Rune
## oder den Bindungsplatz. Fehlschlag: RUNE_SLOT_OCCUPIED oder RUNE_BOUND_SAME_SPELL (dieselbe Rune
## steckt schon im anderen der beiden Plätze).
static func _plan_skill(
	holdings_after: ItemHoldings,
	staff_runes: StaffRunes,
	staff_instance_id: String,
	skill_id: StringName,
	slot_index: int
) -> Outcome:
	var rune_set := staff_runes.get_set(staff_instance_id)
	var is_main := slot_index == SKILL_SLOT
	var current := rune_set.skill_rune_id if is_main else rune_set.bound_skill_rune_id
	var other := rune_set.bound_skill_rune_id if is_main else rune_set.skill_rune_id
	if not String(current).is_empty():
		return _occupied()
	if other == skill_id:
		return Outcome.failure(
			ErrorCodes.RUNE_BOUND_SAME_SPELL,
			"Dieselbe Fertigkeits-Rune passt nicht in Haupt- und Bindungsplatz zugleich."
		)
	var set_after := (
		rune_set.with_skill(skill_id) if is_main else rune_set.with_bound_skill(skill_id)
	)
	return RuneSocketPlan.create(holdings_after, staff_runes.with_set(staff_instance_id, set_after))


## Setzt diese Auslöser-Rune in den Auslöser-Platz. Fehlschlag: RUNE_NOT_OWNED,
## RUNE_WRONG_TRIGGER_SLOT (ein anderer Platz) oder RUNE_SLOT_OCCUPIED.
static func _plan_trigger(
	holdings: ItemHoldings,
	staff_runes: StaffRunes,
	staff_instance_id: String,
	trigger_item: TriggerRuneItemDef,
	slot_index: int,
	game_content: GameContent
) -> Outcome:
	if holdings.count_of(trigger_item.id) < 1:
		return Outcome.failure(ErrorCodes.RUNE_NOT_OWNED, "Diese Rune hast du nicht.")
	if slot_index != TRIGGER_SLOT:
		return _wrong_trigger_slot()
	var rune_set := staff_runes.get_set(staff_instance_id)
	if rune_set.has_trigger():
		return _occupied()
	return RuneSocketPlan.create(
		holdings.with_taken(trigger_item.id, 1, game_content),
		staff_runes.with_set(
			staff_instance_id,
			rune_set.with_trigger(trigger_item.trigger_rune.id, trigger_item.level)
		)
	)


static func _wrong_trigger_slot() -> Outcome:
	return Outcome.failure(
		ErrorCodes.RUNE_WRONG_TRIGGER_SLOT,
		"Eine Auslöser-Rune passt nur in den Auslöser-Platz, und dort passt nur eine Auslöser-Rune."
	)


static func _unknown_staff() -> Outcome:
	return Outcome.failure(ErrorCodes.RUNE_UNKNOWN_STAFF, "Das ist kein Stab in deinem Besitz.")


static func _occupied() -> Outcome:
	return Outcome.failure(
		ErrorCodes.RUNE_SLOT_OCCUPIED, "In diesem Runenplatz steckt schon eine Rune."
	)
