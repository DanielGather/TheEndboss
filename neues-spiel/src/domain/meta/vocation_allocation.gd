class_name VocationAllocation
extends RefCounted
## Die Regeln der Berufungen (PRD Berufungen und Passivbaum 4.1): Freigeschaltet sind sie mit dem
## ersten Sieg über den Boss des Katalogs (Deathknight). Jede geschaffte Boss-Stufe ist ein Punkt
## (Summe von `highest_cleared_tier` über alle Bosse; ein Sieg mit Bedingungen zählt als höhere
## Stufe und gibt die übersprungenen mit), vergeben lassen sich höchstens
## `max_allocatable_points`. Ein Knoten lässt sich vergeben, wenn sein Vorgänger vergeben ist; nur
## eine Kernregel. Zurücknehmen ist kostenlos, solange nichts daran hängt. Die erste Wahl ist
## kostenlos, ein Wechsel kostet Schwarzglut, leert die Vergabe und lässt die Punkte. Reine
## Entscheidung (Regel 5): `plan_*` gibt einen `VocationPlan` oder einen Fehler mit Code;
## `GameState` führt aus.
##
## Beim Lesen wird gekürzt (`get_allocated`): unbekannte, doppelte und nicht verbundene Knoten und
## eine zweite Kernregel zählen nicht, und fehlen Punkte (etwa ohne Freischaltung), fallen die
## zuletzt vergebenen Knoten zuerst weg. Die gewählte Berufung bleibt.


## Die verdienten Punkte: die Summe der geschafften Stufen aller Bosse (ohne Obergrenze).
static func count_earned_points(boss_records: Dictionary[String, BossRecord]) -> int:
	var points := 0
	for boss_id in boss_records:
		points += boss_records[boss_id].highest_cleared_tier
	return points


## Ist der Boss der Freischaltung mindestens einmal besiegt (Stufe 1 geschafft)?
static func is_unlocked(
	boss_records: Dictionary[String, BossRecord], catalog: VocationCatalog
) -> bool:
	var record: BossRecord = boss_records.get(catalog.unlock_boss_id)
	return record != null and record.highest_cleared_tier > 0


## Die gewählte Berufung, oder null (keine gewählt, oder es gibt sie nicht mehr).
static func find_vocation(state: VocationState, catalog: VocationCatalog) -> VocationDef:
	return catalog.find_vocation(state.vocation_id) if state.has_vocation() else null


## Die vergebenen Knoten, die zählen, in der Reihenfolge der Vergabe (siehe Klassenkommentar).
static func get_allocated(
	state: VocationState, catalog: VocationCatalog, boss_records: Dictionary[String, BossRecord]
) -> PackedStringArray:
	var kept := PackedStringArray()
	var vocation := find_vocation(state, catalog)
	if vocation == null:
		return kept
	var has_core := false
	for node_id in state.node_ids:
		var node_def := vocation.find_node_def(StringName(node_id))
		if node_def == null or kept.has(node_id) or (node_def.is_core and has_core):
			continue
		if node_def.parent_id != &"" and not kept.has(String(node_def.parent_id)):
			continue
		kept.append(node_id)
		has_core = has_core or node_def.is_core
	var limit := _get_point_limit(catalog, boss_records)
	if kept.size() > limit:
		kept.resize(limit)
	return kept


## Freie Punkte: die vergebbaren Punkte minus die vergebenen Knoten (0 ohne Freischaltung).
static func get_available_points(
	state: VocationState, catalog: VocationCatalog, boss_records: Dictionary[String, BossRecord]
) -> int:
	var allocated := get_allocated(state, catalog, boss_records)
	return maxi(_get_point_limit(catalog, boss_records) - allocated.size(), 0)


## Die Regeln der vergebenen Knoten, in der Reihenfolge der Vergabe.
static func collect_rules(
	state: VocationState, catalog: VocationCatalog, boss_records: Dictionary[String, BossRecord]
) -> Array[PassiveRuleDef]:
	var rules: Array[PassiveRuleDef] = []
	var vocation := find_vocation(state, catalog)
	for node_id in get_allocated(state, catalog, boss_records):
		rules.append_array(vocation.find_node_def(StringName(node_id)).get_rules())
	return rules


## Was die vergebenen Knoten geben (`PassiveNodeBonus`), in der Reihenfolge der Vergabe (PRD
## 4.2–4.4: Werte in die Endwerte im Kampf, Effekte für die Fähigkeiten; nicht in die gemessene
## Stärke, 5.7).
static func collect_bonuses(
	state: VocationState, catalog: VocationCatalog, boss_records: Dictionary[String, BossRecord]
) -> Array[PassiveNodeBonus]:
	var bonuses: Array[PassiveNodeBonus] = []
	var vocation := find_vocation(state, catalog)
	for node_id in get_allocated(state, catalog, boss_records):
		var bonus := vocation.find_node_def(StringName(node_id)).bonus
		if bonus != null:
			bonuses.append(bonus)
	return bonuses


## Die flachen Werte (`percent` false) oder die Prozent-Werte (`percent` true) dieser Boni zusammen.
static func sum_stats(bonuses: Array[PassiveNodeBonus], percent: bool) -> StatBlock:
	var sum := StatBlock.new()
	for bonus in bonuses:
		var block := bonus.get_percent_stats() if percent else bonus.get_stats()
		for stat_key: Stats.StatKey in Stats.StatKey.values():
			sum.set_value(stat_key, sum.get_value(stat_key) + block.get_value(stat_key))
	return sum


## Die erste Wahl (kostenlos). Fehlschlag, in dieser Reihenfolge: VOCATION_LOCKED, VOCATION_UNKNOWN
## (keine Berufung mit dieser ID), VOCATION_ALREADY_CHOSEN (ein Wechsel geht über `plan_change`).
static func plan_choose(
	state: VocationState,
	catalog: VocationCatalog,
	boss_records: Dictionary[String, BossRecord],
	vocation_id: StringName
) -> Outcome:
	if not is_unlocked(boss_records, catalog):
		return _locked()
	if catalog.find_vocation(vocation_id) == null:
		return _unknown_vocation(vocation_id)
	if find_vocation(state, catalog) != null:
		return Outcome.failure(
			ErrorCodes.VOCATION_ALREADY_CHOSEN,
			"Es ist schon eine Berufung gewählt; ein Wechsel kostet Schwarzglut."
		)
	return VocationPlan.create(VocationState.create(vocation_id))


## Einen Knoten vergeben. Fehlschlag, in dieser Reihenfolge: VOCATION_LOCKED, VOCATION_NOT_CHOSEN,
## VOCATION_UNKNOWN (kein Knoten der Berufung), VOCATION_NODE_ALREADY_ALLOCATED,
## VOCATION_NODE_NOT_REACHABLE (Vorgänger nicht vergeben), VOCATION_CORE_EXCLUSIVE (schon eine
## Kernregel vergeben), VOCATION_NO_POINTS.
static func plan_allocate(
	state: VocationState,
	catalog: VocationCatalog,
	boss_records: Dictionary[String, BossRecord],
	node_id: StringName
) -> Outcome:
	if not is_unlocked(boss_records, catalog):
		return _locked()
	var vocation := find_vocation(state, catalog)
	if vocation == null:
		return _not_chosen()
	var node_def := vocation.find_node_def(node_id)
	if node_def == null:
		return Outcome.failure(
			ErrorCodes.VOCATION_UNKNOWN, 'Den Knoten "%s" hat diese Berufung nicht.' % node_id
		)
	var allocated := get_allocated(state, catalog, boss_records)
	if allocated.has(String(node_id)):
		return Outcome.failure(
			ErrorCodes.VOCATION_NODE_ALREADY_ALLOCATED, "Dieser Knoten ist schon vergeben."
		)
	if node_def.parent_id != &"" and not allocated.has(String(node_def.parent_id)):
		return Outcome.failure(
			ErrorCodes.VOCATION_NODE_NOT_REACHABLE, "Zuerst den Knoten davor vergeben."
		)
	if node_def.is_core and _has_core(vocation, allocated):
		return Outcome.failure(
			ErrorCodes.VOCATION_CORE_EXCLUSIVE, "Nur eine Kernregel lässt sich vergeben."
		)
	if allocated.size() >= _get_point_limit(catalog, boss_records):
		return Outcome.failure(ErrorCodes.VOCATION_NO_POINTS, "Kein Berufungspunkt frei.")
	allocated.append(String(node_id))
	return VocationPlan.create(state.with_node_ids(allocated))


## Einen Knoten kostenlos zurücknehmen. Fehlschlag, in dieser Reihenfolge: VOCATION_NOT_CHOSEN,
## VOCATION_NODE_NOT_ALLOCATED, VOCATION_REFUND_DISCONNECTS (ein vergebener Knoten hängt daran).
static func plan_refund(
	state: VocationState,
	catalog: VocationCatalog,
	boss_records: Dictionary[String, BossRecord],
	node_id: StringName
) -> Outcome:
	var vocation := find_vocation(state, catalog)
	if vocation == null:
		return _not_chosen()
	var allocated := get_allocated(state, catalog, boss_records)
	if not allocated.has(String(node_id)):
		return Outcome.failure(
			ErrorCodes.VOCATION_NODE_NOT_ALLOCATED, "Dieser Knoten ist nicht vergeben."
		)
	for other_id in allocated:
		if vocation.find_node_def(StringName(other_id)).parent_id == node_id:
			return Outcome.failure(
				ErrorCodes.VOCATION_REFUND_DISCONNECTS, "Zuerst die Knoten dahinter zurücknehmen."
			)
	allocated.remove_at(allocated.find(String(node_id)))
	return VocationPlan.create(state.with_node_ids(allocated))


## Die Berufung wechseln: Die Vergabe ist danach leer, die Punkte bleiben, es kostet
## `change_cost_black_ember` Schwarzglut (`black_ember_owned`: so viel ist im Besitz). Fehlschlag,
## in dieser Reihenfolge: VOCATION_LOCKED, VOCATION_NOT_CHOSEN (die erste Wahl geht über
## `plan_choose`), VOCATION_UNKNOWN, VOCATION_ALREADY_CHOSEN (dieselbe Berufung),
## VOCATION_CHANGE_NO_CURRENCY.
static func plan_change(
	state: VocationState,
	catalog: VocationCatalog,
	boss_records: Dictionary[String, BossRecord],
	vocation_id: StringName,
	black_ember_owned: int
) -> Outcome:
	if not is_unlocked(boss_records, catalog):
		return _locked()
	var current := find_vocation(state, catalog)
	if current == null:
		return _not_chosen()
	if catalog.find_vocation(vocation_id) == null:
		return _unknown_vocation(vocation_id)
	if current.id == vocation_id:
		return Outcome.failure(
			ErrorCodes.VOCATION_ALREADY_CHOSEN, "Diese Berufung ist schon gewählt."
		)
	var cost := catalog.change_cost_black_ember
	if black_ember_owned < cost:
		return Outcome.failure(
			ErrorCodes.VOCATION_CHANGE_NO_CURRENCY,
			"Der Wechsel kostet %d Schwarzglut (vorhanden: %d)." % [cost, black_ember_owned]
		)
	return VocationPlan.create(VocationState.create(vocation_id), cost)


## So viele Punkte lassen sich vergeben: die verdienten, höchstens die Obergrenze; 0 ohne
## Freischaltung.
static func _get_point_limit(
	catalog: VocationCatalog, boss_records: Dictionary[String, BossRecord]
) -> int:
	if not is_unlocked(boss_records, catalog):
		return 0
	return mini(count_earned_points(boss_records), catalog.max_allocatable_points)


static func _has_core(vocation: VocationDef, allocated: PackedStringArray) -> bool:
	for node_id in allocated:
		if vocation.find_node_def(StringName(node_id)).is_core:
			return true
	return false


static func _locked() -> Outcome:
	return Outcome.failure(ErrorCodes.VOCATION_LOCKED, "Berufungen sind noch gesperrt.")


static func _not_chosen() -> Outcome:
	return Outcome.failure(ErrorCodes.VOCATION_NOT_CHOSEN, "Es ist noch keine Berufung gewählt.")


static func _unknown_vocation(vocation_id: StringName) -> Outcome:
	return Outcome.failure(
		ErrorCodes.VOCATION_UNKNOWN, 'Die Berufung "%s" gibt es nicht.' % vocation_id
	)
