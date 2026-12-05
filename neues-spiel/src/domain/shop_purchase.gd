class_name ShopPurchase
extends RefCounted
## Kaufen im Shop (PRD Gold 3.3, neu, nicht in TheIdle). Zwei reine Schritte (Regel 5):
## `plan_purchase` entscheidet, `apply_purchase` legt die Ware ab und zieht das Gold ab.

## Präfix der Instanz-IDs gekaufter Taschen (`shop-<n>`, derselbe Zähler wie bei den Stapeln).
const BAG_ID_PREFIX: String = "shop"


## Wie viele Stück dieser Ware der Spieler besitzt.
static func count_owned(save_data: SaveData, offer: ShopOfferDef, game_content: GameContent) -> int:
	if offer.is_consumable():
		return save_data.meta_progression.consumables.get(offer.consumable_id, 0)
	if not game_content.get_item(offer.item_id) is BagItemDef:
		return save_data.holdings.count_of(offer.item_id)
	var owned_bags := 0
	for grid_entry in save_data.holdings.get_all_entries():
		if grid_entry.item_id == offer.item_id:
			owned_bags += 1
	return owned_bags


## Entscheidet, ob diese Ware gekauft werden darf. Erfolg ist ein `ShopPurchasePlan`. Fehlschlag, in
## dieser Reihenfolge: SHOP_UNKNOWN_OFFER, SHOP_OFFER_LOCKED (Fertigkeits-Rune vor dem ersten Sieg
## über ihren Boss bzw. Abschluss ihrer Dungeon-Stufe), SHOP_LIMIT_REACHED (Grenze der Ware oder
## des Bestands an Verbrauchsgütern), SHOP_NOT_ENOUGH_GOLD oder SHOP_NO_SPACE.
static func plan_purchase(
	save_data: SaveData, offer: ShopOfferDef, game_content: GameContent
) -> Outcome:
	if game_content.shop_config == null or not game_content.shop_config.offers.has(offer):
		return Outcome.failure(ErrorCodes.SHOP_UNKNOWN_OFFER, "Diese Ware gibt es nicht.")
	var lock_text := find_lock_text(save_data, offer, game_content)
	if not lock_text.is_empty():
		return Outcome.failure(ErrorCodes.SHOP_OFFER_LOCKED, lock_text)
	if _is_owed_skill_rune(save_data, offer, game_content):
		return Outcome.failure(ErrorCodes.SHOP_OFFER_LOCKED, "Kommt geschenkt, sobald Platz ist.")
	var limit := offer.owned_limit
	if offer.is_consumable() and limit == 0:
		limit = game_content.consumables.max_stack
	var owned := count_owned(save_data, offer, game_content)
	if limit > 0 and owned + offer.quantity > limit:
		return Outcome.failure(
			ErrorCodes.SHOP_LIMIT_REACHED, "Mehr als %d kannst du nicht besitzen." % limit
		)
	var missing_gold := offer.price - save_data.meta_progression.economy.gold_amount
	if missing_gold > 0:
		return Outcome.failure(ErrorCodes.SHOP_NOT_ENOUGH_GOLD, "Es fehlen %d Gold." % missing_gold)

	var holdings := save_data.holdings
	var consumables := save_data.meta_progression.consumables
	if offer.is_consumable():
		var gains: Dictionary[String, int] = {offer.consumable_id: offer.quantity}
		consumables = ConsumableStock.add(consumables, gains, game_content.consumables).stock
		return ShopPurchasePlan.create(offer, holdings, consumables)
	if game_content.get_item(offer.item_id) is BagItemDef:
		return _plan_bag(holdings, consumables, offer, game_content)
	var insertion := holdings.with_material_added(offer.item_id, offer.quantity, game_content)
	if insertion.leftover_count > 0:
		return Outcome.failure(
			ErrorCodes.SHOP_NO_SPACE, "In Taschen und Lager ist kein Platz dafür."
		)
	return ShopPurchasePlan.create(offer, insertion.holdings, consumables)


## Warum es diese Ware noch nicht gibt: eine Fertigkeits-Rune vor dem ersten Sieg über ihren Boss
## (`first_victory_boss_id`, PRD Kettenblitz/Pulsschlag 5.3: „danach beim Händler“) bzw. vor dem
## ersten Abschluss ihres Dungeons auf ihrer Stufe (`first_clear_dungeon_id`, PRD Zauber, Auslöser,
## Runenwörter 4.7). Leer, wenn sie schon zu haben ist.
static func find_lock_text(
	save_data: SaveData, offer: ShopOfferDef, game_content: GameContent
) -> String:
	if offer.is_consumable():
		return ""
	var rune := game_content.get_item(offer.item_id) as RuneItemDef
	if rune == null or not rune.is_skill_rune():
		return ""
	var skill_rune := rune.skill_rune
	if not skill_rune.has_source() or SkillRuneGrant.is_source_reached(skill_rune, save_data):
		return ""
	var encounter := game_content.get_boss_encounter(skill_rune.first_victory_boss_id)
	if encounter != null:
		return "Erst nach Sieg gegen %s." % encounter.display_name
	var dungeon := game_content.dungeon.get_dungeon(skill_rune.first_clear_dungeon_id)
	var dungeon_name := (
		dungeon.display_name if dungeon != null else skill_rune.first_clear_dungeon_id
	)
	return "Erst nach Stufe %d in %s." % [skill_rune.first_clear_dungeon_tier, dungeon_name]


## Ist das eine Fertigkeits-Rune, die der Spieler noch geschenkt bekommt (`SkillRuneGrant`: Boss
## besiegt, aber bei vollem Lager noch nicht abgelegt)? Dann verkauft der Händler sie nicht, sonst
## zahlte er 300 Gold für eine Rune, die ihm zusteht.
static func _is_owed_skill_rune(
	save_data: SaveData, offer: ShopOfferDef, game_content: GameContent
) -> bool:
	if offer.is_consumable():
		return false
	var rune := game_content.get_item(offer.item_id) as RuneItemDef
	if rune == null or not rune.is_skill_rune():
		return false
	return SkillRuneGrant.find_owed(save_data, game_content).has(rune.skill_rune)


## Führt einen gültigen Plan aus.
static func apply_purchase(save_data: SaveData, plan: ShopPurchasePlan) -> SaveData:
	var meta := save_data.meta_progression.with_consumables(plan.consumables_after)
	var economy := meta.economy.with_gold(meta.economy.gold_amount - plan.offer.price)
	return save_data.with_holdings(plan.holdings_after).with_meta_progression(
		meta.with_economy(economy)
	)


static func _plan_bag(
	holdings: ItemHoldings,
	consumables: Dictionary[String, int],
	offer: ShopOfferDef,
	game_content: GameContent
) -> Outcome:
	var id_source := InstanceIdSource.create(BAG_ID_PREFIX, holdings.next_stack_number)
	var addition := holdings.add_equipment_to_storage(
		offer.item_id,
		id_source.next_id(),
		ErrorCodes.SHOP_NO_SPACE,
		"Im Lager ist kein Platz dafür.",
		game_content
	)
	if not addition.is_ok:
		return addition
	return ShopPurchasePlan.create(
		offer,
		(addition as HoldingsAddition).holdings.with_next_stack_number(id_source.next_counter),
		consumables
	)
