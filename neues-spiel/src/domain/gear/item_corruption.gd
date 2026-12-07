class_name ItemCorruption
extends RefCounted
## Verderben von Ausrüstung in der Schmiede (PRD Item-Umschmieden 6; Muster `RuneCorruption`):
## Schwarzglut verdirbt ein Rüstungs- oder Schmuckstück einmal, mit genau einem von fünf Ausgängen
## (`ItemCorruptionConfig`). Das Stück geht nie verloren; danach ist es verderbt
## (`ItemAffixes.is_corrupted`) und lässt sich nicht mehr neu würfeln, nicht mehr in der Qualität
## würfeln und nicht erneut verderben. Reine Entscheidung (Regel 5): Inhalt und Zufall kommen als
## Parameter, der Plan (`ItemCorruptionPlan`) trägt Stück und Besitz danach, `ItemReforge.apply`
## übernimmt ihn.

## Die fünf Ausgänge.
enum Result { THIRD_AFFIX, OVERLOAD, UPHEAVAL, NOTHING, DECAY }


## Was ein Verderben kostet (Item-ID → Menge, PRD 6.1: 1 Schwarzglut). Leer ohne Config.
static func get_cost(content: GameContent) -> Dictionary[String, int]:
	var cost: Dictionary[String, int] = {}
	var config := _config(content)
	if config != null:
		cost[config.currency_item_id] = config.currency_cost
	return cost


## Das Fenster des dritten Affixes: vom besten Tier der Herkunft so viele Tiers abwärts, wie
## `third_affix_window_width` sagt (Krypta T5–T4, Warlock T4–T3, Friedhof und Deathknight T2–T1).
static func get_third_affix_window(piece: ItemAffixes, content: GameContent) -> GearTierWindowDef:
	var window := GearTierWindowDef.new()
	var best := maxi(ItemReforge.get_origin_cap(piece, content), 1)
	window.best_tier = best
	window.worst_tier = mini(
		best + _config(content).third_affix_window_width - 1, GearAffixDef.TIER_COUNT
	)
	return window


## Ob sich dieses Stück verderben lässt, ohne zu würfeln. Fehlschlag, in dieser Reihenfolge:
## REFORGE_NOT_REFORGEABLE (nicht im Besitz, keine gewürfelten Werte – Stab, Rahmen – oder
## unbekannte Herkunft), ITEM_ALREADY_CORRUPTED, REFORGE_ITEM_UNIQUE (ein Unikat),
## ITEM_CORRUPT_NO_CURRENCY (zu wenig Schwarzglut).
static func check_corrupt(
	holdings: ItemHoldings, gear: GearAffixStore, instance_id: String, content: GameContent
) -> Outcome:
	var piece_check := ItemReforge.check_piece(holdings, gear, instance_id, content)
	if not piece_check.is_ok:
		return piece_check
	if _config(content) == null:
		return Outcome.failure(
			ErrorCodes.REFORGE_NOT_REFORGEABLE, "Verderben ist in diesem Inhalt nicht vorgesehen."
		)
	if gear.get_affixes(instance_id).is_corrupted:
		return Outcome.failure(ErrorCodes.ITEM_ALREADY_CORRUPTED, "Das Stück ist schon verderbt.")
	var unique := ItemReforge.check_not_unique(holdings, instance_id, content)
	if not unique.is_ok:
		return unique
	var cost := get_cost(content)
	for item_id in cost:
		var missing := cost[item_id] - holdings.count_of(item_id)
		if missing > 0:
			return Outcome.failure(
				ErrorCodes.ITEM_CORRUPT_NO_CURRENCY,
				"Zum Verderben fehlt: %d × %s." % [missing, content.get_display_name(item_id)]
			)
	return Outcome.success()


## Verdirbt das Stück einmal: würfelt den Ausgang nach den Gewichten der Config, dann, was er
## ändert. Erfolg ist ein `ItemCorruptionPlan`; Fehlschlag wie `check_corrupt` (dann wird nicht
## gewürfelt).
static func plan_corrupt(
	holdings: ItemHoldings,
	gear: GearAffixStore,
	instance_id: String,
	content: GameContent,
	rng: RandomNumberGenerator
) -> Outcome:
	var check := check_corrupt(holdings, gear, instance_id, content)
	if not check.is_ok:
		return check
	return _plan(holdings, gear, instance_id, roll_result(_config(content), rng), content, rng)


## Wie `plan_corrupt`, aber mit diesem Ausgang statt eines gewürfelten (Tests, Dev-Werkzeug).
static func plan_forced(
	holdings: ItemHoldings,
	gear: GearAffixStore,
	instance_id: String,
	forced_result: Result,
	content: GameContent,
	rng: RandomNumberGenerator
) -> Outcome:
	var check := check_corrupt(holdings, gear, instance_id, content)
	if not check.is_ok:
		return check
	return _plan(holdings, gear, instance_id, forced_result, content, rng)


## Ein Ausgang nach den Gewichten der Config.
static func roll_result(config: ItemCorruptionConfig, rng: RandomNumberGenerator) -> Result:
	var results: Array[Result] = []
	var weights := PackedFloat64Array()
	for result: Result in Result.values():
		if config.get_weight(result) > 0:
			results.append(result)
			weights.append(config.get_weight(result))
	return results[LootRoller.pick_weighted_index(weights, rng.randf())]


static func _plan(
	holdings: ItemHoldings,
	gear: GearAffixStore,
	instance_id: String,
	result: Result,
	content: GameContent,
	rng: RandomNumberGenerator
) -> ItemCorruptionPlan:
	var piece := gear.get_affixes(instance_id)
	var affixes: Array[RolledAffix] = piece.affixes.duplicate()
	var base := piece.base_value
	var changed_index := -1
	match result:
		Result.THIRD_AFFIX:
			var added := _roll_third_affix(holdings, piece, instance_id, content, rng)
			if added == null:
				result = Result.NOTHING
			else:
				affixes.append(added)
				changed_index = affixes.size() - 1
		Result.OVERLOAD:
			base = _overload(base)
			for index in affixes.size():
				affixes[index] = _overload(affixes[index])
		Result.UPHEAVAL:
			if affixes.is_empty():
				result = Result.NOTHING
			else:
				changed_index = rng.randi_range(0, affixes.size() - 1)
				affixes[changed_index] = _reroll_place(
					holdings, piece, instance_id, changed_index, content, rng
				)
		Result.DECAY:
			if affixes.is_empty():
				result = Result.NOTHING
			else:
				changed_index = rng.randi_range(0, affixes.size() - 1)
				affixes.remove_at(changed_index)
	var paid := holdings
	var cost := get_cost(content)
	for item_id in cost:
		paid = paid.with_taken(item_id, cost[item_id], content)
	return ItemCorruptionPlan.create_corruption(
		instance_id,
		paid,
		piece,
		piece.with_values(base, affixes).with_corruption(),
		result,
		changed_index
	)


## Ein Platz ein Tier besser (auch über die Herkunfts-Grenze); auf T1 der beste Wurf. Ein
## Stückzahl-Affix ohne Tier bleibt.
static func _overload(rolled: RolledAffix) -> RolledAffix:
	if rolled.tier == RolledAffix.NO_TIER:
		return rolled
	if rolled.tier == 1:
		return RolledAffix.create(rolled.affix_id, 1, 1.0)
	return RolledAffix.create(rolled.affix_id, rolled.tier - 1, rolled.roll_t)


## Ein weiterer Affix aus dem Pool, keiner, den das Stück schon trägt; `null`, wenn das Stück schon
## `ItemAffixes.MAX_AFFIXES` trägt oder der Pool keinen mehr hat.
static func _roll_third_affix(
	holdings: ItemHoldings,
	piece: ItemAffixes,
	instance_id: String,
	content: GameContent,
	rng: RandomNumberGenerator
) -> RolledAffix:
	if piece.affixes.size() >= ItemAffixes.MAX_AFFIXES:
		return null
	var taken: Array[StringName] = []
	for rolled in piece.get_all():
		taken.append(rolled.affix_id)
	var candidates := _candidates(holdings, piece, instance_id, taken, content)
	if candidates.is_empty():
		return null
	var affix_id := _draw(candidates, rng)
	return _roll_on_tier(affix_id, 0, piece, content, rng)


## Der Platz `index` neu: ein Affix aus dem Pool (auch derselbe wieder, nie der Grundwert oder ein
## anderer Affix des Stücks) auf dem bisherigen Tier, mit neuem Wurf.
static func _reroll_place(
	holdings: ItemHoldings,
	piece: ItemAffixes,
	instance_id: String,
	index: int,
	content: GameContent,
	rng: RandomNumberGenerator
) -> RolledAffix:
	var taken: Array[StringName] = [piece.base_value.affix_id]
	for other_index in piece.affixes.size():
		if other_index != index:
			taken.append(piece.affixes[other_index].affix_id)
	var candidates := _candidates(holdings, piece, instance_id, taken, content)
	if candidates.is_empty():
		return piece.affixes[index]
	var affix_id := _draw(candidates, rng)
	return _roll_on_tier(affix_id, piece.affixes[index].tier, piece, content, rng)


## Ein Platz mit diesem Affix: ein Stückzahl-Affix ohne Tier; sonst auf `tier`, oder ohne Tier
## (`NO_TIER`) eins aus dem Fenster des dritten Affixes; der Wurf ist neu.
static func _roll_on_tier(
	affix_id: StringName,
	tier: int,
	piece: ItemAffixes,
	content: GameContent,
	rng: RandomNumberGenerator
) -> RolledAffix:
	var affix := content.gear_affixes.get_affix(affix_id)
	if affix == null or not affix.has_tiers():
		return RolledAffix.create(affix_id, RolledAffix.NO_TIER, 0.0)
	var rolled_tier := tier
	if rolled_tier == RolledAffix.NO_TIER:
		rolled_tier = GearRoll.roll_tier(
			get_third_affix_window(piece, content),
			content.reforge_config.better_tier_weight_factor,
			rng
		)
	return RolledAffix.create(affix_id, rolled_tier, rng.randf())


## Die Einträge des Pools der Item-Art ohne `taken`; Stückzahl-Affixe nur, wenn die Herkunft sie
## fallen lässt.
static func _candidates(
	holdings: ItemHoldings,
	piece: ItemAffixes,
	instance_id: String,
	taken: Array[StringName],
	content: GameContent
) -> Array[GearAffixPoolEntry]:
	var candidates: Array[GearAffixPoolEntry] = []
	var equipment := (
		content.get_item(holdings.find_entry(instance_id).item_id) as GridEquipmentItemDef
	)
	var pool := content.gear_affixes.get_pool(equipment.equipment_slot)
	if pool == null:
		return candidates
	var source := GearOrigin.find_source(piece.origin_id, content)
	var count_ids := source.get_count_affix_ids() if source != null else [] as Array[StringName]
	for entry in pool.affixes:
		if taken.has(entry.affix_id):
			continue
		var is_count := content.gear_affixes.get_affix(entry.affix_id) is CountGearAffixDef
		if is_count and not count_ids.has(entry.affix_id):
			continue
		candidates.append(entry)
	return candidates


## Ein Affix nach Gewicht.
static func _draw(candidates: Array[GearAffixPoolEntry], rng: RandomNumberGenerator) -> StringName:
	var weights := PackedFloat64Array()
	for entry in candidates:
		weights.append(entry.weight)
	return candidates[LootRoller.pick_weighted_index(weights, rng.randf())].affix_id


static func _config(content: GameContent) -> ItemCorruptionConfig:
	return content.reforge_config.corruption if content.reforge_config != null else null
