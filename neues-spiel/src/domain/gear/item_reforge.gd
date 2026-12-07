class_name ItemReforge
extends RefCounted
## Die Werkbank der Schmiede (PRD Item-Umschmieden 4, 5): Neu würfeln der Affixe eines Rüstungs-
## oder Schmuckstücks. Reine Entscheidung (Regel 5): Inhalt und Zufall kommen als Parameter,
## `check_*` würfelt nie, `plan_*` würfelt und liefert einen `ReforgePlan`, `apply` übernimmt ihn in
## den Spielstand. Umschmiedbar ist nur, was gewürfelte Werte (`ItemAffixes`) trägt: Stäbe, Rahmen
## und alles andere nicht.


## Was ein Wurf mit dieser Essenz auf diesem Stück kostet: eine Essenz und die Barren seiner
## Herkunft (Item-ID → Menge). Leer, wenn das Stück nicht umschmiedbar ist.
static func get_reroll_cost(
	gear: GearAffixStore, instance_id: String, essence_item_id: String, content: GameContent
) -> Dictionary[String, int]:
	var cost: Dictionary[String, int] = {}
	var piece := gear.get_affixes(instance_id)
	if piece == null or content.reforge_config == null:
		return cost
	var ingot_id := content.reforge_config.get_ingot_item_id(piece.origin_id)
	if ingot_id.is_empty():
		return cost
	cost[essence_item_id] = 1
	cost[ingot_id] = cost.get(ingot_id, 0) + content.reforge_config.reroll_ingot_count
	return cost


## Die Herkunfts-Grenze dieses Stücks: das beste Tier, das seine Herkunft geben kann (Krypta 4,
## Warlock 3, Friedhof und Deathknight 1). 0 ohne bekannte Herkunft.
static func get_origin_cap(piece: ItemAffixes, content: GameContent) -> int:
	var source := GearOrigin.find_source(piece.origin_id, content)
	return source.get_best_tier() if source != null else 0


## Das Fenster, in dem die Affixe mit dieser Essenz landen: das der Essenz, beide Enden höchstens so
## gut wie die Herkunfts-Grenze. Eine Glorreiche Essenz (T2–T1) auf einem Krypta-Stück ergibt T4.
static func get_effective_window(essence: EssenceDef, origin_cap: int) -> GearTierWindowDef:
	var window := essence.get_tier_window()
	window.best_tier = maxi(window.best_tier, origin_cap)
	window.worst_tier = maxi(window.worst_tier, origin_cap)
	return window


## Alle Essenzen, von klein nach groß, mit dem Fenster, das sie auf diesem Stück hätten, und dem
## Vorrat. Leer, wenn das Stück nicht umschmiedbar ist.
static func list_essence_options(
	holdings: ItemHoldings, gear: GearAffixStore, instance_id: String, content: GameContent
) -> Array[ReforgeEssenceOption]:
	var options: Array[ReforgeEssenceOption] = []
	if not _check_piece(holdings, gear, instance_id, content).is_ok:
		return options
	var cap := get_origin_cap(gear.get_affixes(instance_id), content)
	for essence in content.essence_config.essences:
		options.append(
			ReforgeEssenceOption.create(
				essence.item_id,
				essence.get_tier_window(),
				get_effective_window(essence, cap),
				holdings.count_of(essence.item_id)
			)
		)
	return options


## Ob sich dieses Stück mit dieser Essenz neu würfeln lässt, ohne zu würfeln. Fehlschlag, in dieser
## Reihenfolge: REFORGE_NOT_REFORGEABLE (nicht im Besitz, keine gewürfelten Werte – Stab, Rahmen –
## oder eine Herkunft ohne Quelle oder Barren), REFORGE_NO_ESSENCE (keine Essenz oder keine im
## Besitz), REFORGE_NO_MATERIAL (zu wenig Barren).
static func check_reroll(
	holdings: ItemHoldings,
	gear: GearAffixStore,
	instance_id: String,
	essence_item_id: String,
	content: GameContent
) -> Outcome:
	var piece_check := _check_piece(holdings, gear, instance_id, content)
	if not piece_check.is_ok:
		return piece_check
	var essence := content.essence_config.get_essence(essence_item_id)
	if essence == null or holdings.count_of(essence_item_id) < 1:
		return Outcome.failure(
			ErrorCodes.REFORGE_NO_ESSENCE, "Zum Neu würfeln fehlt eine Essenz dieser Stufe."
		)
	var cost := get_reroll_cost(gear, instance_id, essence_item_id, content)
	return _check_cost(holdings, cost, content)


## Würfelt beide Affixe dieses Stücks neu (PRD 4.1, 4.2): jeder mit seinem Tier im Fenster der
## Essenz, gesetzt auf die Herkunfts-Grenze, wenn er besser wäre. Grundwert, Sockel und Herkunft
## bleiben, Qualität und Effekt liegen woanders und bleiben ebenso. Stückzahl-Affixe nur, wenn die
## Herkunft sie fallen lässt und die Essenz sie erlaubt (`EssenceDef.count_affix_ids`). Erfolg ist
## ein `ReforgePlan`; Fehlschlag wie `check_reroll` (dann wird nicht gewürfelt).
static func plan_reroll(
	holdings: ItemHoldings,
	gear: GearAffixStore,
	instance_id: String,
	essence_item_id: String,
	content: GameContent,
	rng: RandomNumberGenerator
) -> Outcome:
	var check := check_reroll(holdings, gear, instance_id, essence_item_id, content)
	if not check.is_ok:
		return check
	var piece := gear.get_affixes(instance_id)
	var essence := content.essence_config.get_essence(essence_item_id)
	var source := GearOrigin.find_source(piece.origin_id, content)
	var allowed_count_ids: Array[StringName] = []
	for affix_id in source.get_count_affix_ids():
		if essence.count_affix_ids.has(affix_id):
			allowed_count_ids.append(affix_id)
	var new_affixes := GearRoll.roll_affixes(
		content.gear_affixes.get_pool(_slot_of(holdings, instance_id, content)),
		piece.base_value.affix_id,
		allowed_count_ids,
		essence.get_tier_window(),
		content.reforge_config.better_tier_weight_factor,
		source.get_best_tier(),
		content.gear_affixes,
		rng
	)
	var rerolled := ItemAffixes.create(
		piece.base_value, new_affixes, piece.socket_count, piece.origin_id
	)
	var cost := get_reroll_cost(gear, instance_id, essence_item_id, content)
	return ReforgePlan.create(instance_id, _pay(holdings, cost, content), piece, rerolled)


## Übernimmt einen Plan in den Spielstand: Besitz, die Werte des Stücks und, beim Qualitäts-Wurf,
## Qualität und Kunstwerk-Effekt. Der übergebene Stand bleibt unverändert.
static func apply(save_data: SaveData, plan: ReforgePlan) -> SaveData:
	var gear := save_data.meta_progression.gear.with_piece(plan.instance_id, plan.affixes_after)
	var updated := save_data.with_holdings(plan.holdings_after).with_meta_progression(
		save_data.meta_progression.with_gear(gear)
	)
	if not plan.changes_quality:
		return updated
	var qualities: Dictionary[String, int] = updated.item_qualities.duplicate()
	var effects: Dictionary[String, String] = updated.item_artwork_effects.duplicate()
	qualities.erase(plan.instance_id)
	effects.erase(plan.instance_id)
	if plan.quality_after != ItemQuality.Tier.NORMAL:
		qualities[plan.instance_id] = plan.quality_after
	if not plan.artwork_effect_after.is_empty():
		effects[plan.instance_id] = plan.artwork_effect_after
	return updated.with_quality_data(qualities, effects)


## Erfolg, wenn das Stück im Besitz ist und gewürfelte Werte trägt (Rüstung, Schmuck); sonst
## REFORGE_NOT_REFORGEABLE.
static func _check_owned(
	holdings: ItemHoldings, gear: GearAffixStore, instance_id: String, content: GameContent
) -> Outcome:
	var piece := gear.get_affixes(instance_id)
	if piece == null or holdings.find_entry(instance_id) == null or content.reforge_config == null:
		return Outcome.failure(
			ErrorCodes.REFORGE_NOT_REFORGEABLE,
			"Umschmieden lässt sich nur Rüstung und Schmuck mit Affixen."
		)
	if _slot_of(holdings, instance_id, content) == GridEquipmentItemDef.EquipmentSlot.UNSET:
		return Outcome.failure(
			ErrorCodes.REFORGE_NOT_REFORGEABLE, 'Das Item "%s" ist keine Ausrüstung.' % instance_id
		)
	return Outcome.success()


## Wie `_check_owned`, dazu muss die Herkunft eine Quelle und Barren haben (Neu würfeln).
static func _check_piece(
	holdings: ItemHoldings, gear: GearAffixStore, instance_id: String, content: GameContent
) -> Outcome:
	var owned := _check_owned(holdings, gear, instance_id, content)
	if not owned.is_ok:
		return owned
	var piece := gear.get_affixes(instance_id)
	var has_source := GearOrigin.find_source(piece.origin_id, content) != null
	if not has_source or content.reforge_config.get_ingot_item_id(piece.origin_id).is_empty():
		return Outcome.failure(
			ErrorCodes.REFORGE_NOT_REFORGEABLE,
			(
				'Die Herkunft "%s" ist unbekannt; das Stück lässt sich nicht umschmieden.'
				% piece.origin_id
			)
		)
	return Outcome.success()


## Erfolg, wenn alles aus `cost` im Besitz ist, sonst REFORGE_NO_MATERIAL mit dem, was fehlt.
static func _check_cost(
	holdings: ItemHoldings, cost: Dictionary[String, int], content: GameContent
) -> Outcome:
	for item_id in cost:
		if holdings.count_of(item_id) < cost[item_id]:
			return Outcome.failure(
				ErrorCodes.REFORGE_NO_MATERIAL,
				"Es fehlt: %d × %s." % [cost[item_id], content.get_display_name(item_id)]
			)
	return Outcome.success()


static func _pay(
	holdings: ItemHoldings, cost: Dictionary[String, int], content: GameContent
) -> ItemHoldings:
	var paid := holdings
	for item_id in cost:
		paid = paid.with_taken(item_id, cost[item_id], content)
	return paid


static func _slot_of(
	holdings: ItemHoldings, instance_id: String, content: GameContent
) -> GridEquipmentItemDef.EquipmentSlot:
	var grid_entry := holdings.find_entry(instance_id)
	var equipment := (
		content.get_item(grid_entry.item_id) as GridEquipmentItemDef if grid_entry != null else null
	)
	if equipment == null:
		return GridEquipmentItemDef.EquipmentSlot.UNSET
	return equipment.equipment_slot
