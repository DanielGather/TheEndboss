class_name ItemSale
extends RefCounted
## Verkaufen von Ausrüstung für Gold (PRD Gold 3.2, neu, nicht in TheIdle). Zwei reine Schritte
## (Regel 5): `plan_sale` entscheidet, `apply_sale` nimmt die Stücke aus dem Spielstand und
## schreibt das Gold gut. Was das Massen-Fenster anbietet, bestimmt dieselbe Wahl wie beim
## Einschmelzen (`ItemSalvage.find_bulk_candidates`).


## Entscheidet, ob diese Stücke verkauft werden dürfen. Erfolg ist ein `SalePlan`. Fehlschlag:
## SALE_NOTHING_SELECTED, SALE_NOT_SELLABLE (Inhalt ohne Goldwerte, keine Ausrüstung, oder sie liegt
## nicht in Lager oder Tasche), SALE_HAS_RELIC (für das erste Stück, auf das es zutrifft) oder
## STAFF_HAS_RUNES oder STAFF_LAST_ONE (es bliebe kein Stab im Besitz).
static func plan_sale(
	save_data: SaveData, instance_ids: Array[String], game_content: GameContent
) -> Outcome:
	if game_content.gold_config == null:
		return Outcome.failure(ErrorCodes.SALE_NOT_SELLABLE, "Hier lässt sich nichts verkaufen.")
	var unique_ids: Array[String] = []
	for instance_id in instance_ids:
		if not unique_ids.has(instance_id):
			unique_ids.append(instance_id)
	if unique_ids.is_empty():
		return Outcome.failure(
			ErrorCodes.SALE_NOTHING_SELECTED, "Es ist nichts zum Verkaufen ausgewählt."
		)

	var gold_amount := 0
	for instance_id in unique_ids:
		var grid_entry := save_data.holdings.find_entry(instance_id)
		if grid_entry == null:
			return Outcome.failure(
				ErrorCodes.SALE_NOT_SELLABLE,
				'Das Item "%s" liegt in keinem Inventar.' % instance_id
			)
		if not game_content.get_item(grid_entry.item_id) is GridEquipmentItemDef:
			return Outcome.failure(
				ErrorCodes.SALE_NOT_SELLABLE, "Nur Ausrüstung lässt sich verkaufen."
			)
		var container_id := save_data.holdings.find_container_id(instance_id)
		if container_id == ContainerIds.ACTIVE or ContainerIds.is_compartment(container_id):
			return Outcome.failure(
				ErrorCodes.SALE_NOT_SELLABLE,
				"Verkaufen geht nur aus Lager und Taschen, nicht aus dem aktiven Raster."
			)
		if not save_data.meta_progression.relics.get_sockets(instance_id).is_empty():
			return Outcome.failure(
				ErrorCodes.SALE_HAS_RELIC,
				"Stücke mit geprägtem Relikt lassen sich nicht verkaufen."
			)
		gold_amount += ItemSaleValue.get_value(
			grid_entry.item_id,
			ItemQuality.get_tier(save_data.item_qualities, instance_id),
			game_content
		)
	var staff_check := StaffRules.check_may_leave(
		save_data.holdings, unique_ids, game_content, save_data.meta_progression.staff_runes
	)
	if not staff_check.is_ok:
		return staff_check
	return SalePlan.create(unique_ids, gold_amount)


## Führt einen gültigen Plan aus: Die Stücke verlassen den Besitz samt Upgrade-Stufe, Qualität und
## Veredelung, das Gold wird gutgeschrieben.
static func apply_sale(save_data: SaveData, plan: SalePlan) -> SaveData:
	var sold_save := save_data
	var item_upgrades: Dictionary[String, int] = save_data.item_upgrades.duplicate()
	for instance_id in plan.instance_ids:
		item_upgrades.erase(instance_id)
		sold_save = (
			sold_save
			. with_holdings(sold_save.holdings.without_instance(instance_id))
			. without_quality_of(instance_id)
		)
	var meta := save_data.meta_progression.without_refinements_of(plan.instance_ids)
	var economy := meta.economy.with_gold(meta.economy.gold_amount + plan.gold_amount)
	return sold_save.with_item_upgrades(item_upgrades).with_meta_progression(
		meta.with_economy(economy)
	)
