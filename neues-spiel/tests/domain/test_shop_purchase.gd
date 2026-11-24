extends GutTest

# Neu, ohne TS-Vorlage (PRD Gold 3.3, Etappe 4): `ShopPurchase` mit dem echten Angebot.

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


func _offer(id: String) -> ShopOfferDef:
	for offer in _content.shop_config.offers:
		if offer.get_id() == id:
			return offer
	return null


func _save(gold: int) -> SaveData:
	var save_data := SaveData.create_new(_content)
	return save_data.with_meta_progression(
		save_data.meta_progression.with_economy(EconomyState.create(gold))
	)


func _buy(save_data: SaveData, id: String) -> SaveData:
	var plan := ShopPurchase.plan_purchase(save_data, _offer(id), _content)
	assert_true(plan.is_ok, plan.message)
	return ShopPurchase.apply_purchase(save_data, plan as ShopPurchasePlan)


func _code(save_data: SaveData, id: String) -> String:
	return ShopPurchase.plan_purchase(save_data, _offer(id), _content).code


func test_a_bag_lands_in_the_storage_with_its_own_id() -> void:
	var before := _save(1000)

	var after := _buy(before, "bag_ore")

	assert_eq(ShopPurchase.count_owned(before, _offer("bag_ore"), _content), 0)
	assert_eq(ShopPurchase.count_owned(after, _offer("bag_ore"), _content), 1)
	assert_eq(after.meta_progression.economy.gold_amount, 600)
	var new_id := "shop-%d" % before.holdings.next_stack_number
	assert_true(after.holdings.has_instance(new_id))
	assert_eq(after.holdings.next_stack_number, before.holdings.next_stack_number + 1)


func test_the_limit_counts_every_owned_bag() -> void:
	var after := _buy(_buy(_save(2000), "bag_ore"), "bag_ore")

	assert_eq(_code(after, "bag_ore"), ErrorCodes.SHOP_LIMIT_REACHED)


func test_a_bought_bag_survives_saving_and_loading() -> void:
	var document: Variant = SaveFixture.through_json(_buy(_save(400), "bag_ore").to_dict())

	var loaded := SaveData.from_dict(document, _content)

	assert_true(loaded.is_ok, loaded.message)


func test_material_and_consumables_are_added() -> void:
	var after := _buy(_buy(_save(100), "bone_dust"), "startfunke")

	assert_eq(after.holdings.count_of("bone_dust"), 5)
	assert_eq(after.meta_progression.consumables["startfunke"], 1)
	assert_eq(after.meta_progression.economy.gold_amount, 15)


func test_too_little_gold_is_refused_with_the_missing_amount() -> void:
	var outcome := ShopPurchase.plan_purchase(_save(280), _offer("bag_ore"), _content)

	assert_eq(outcome.code, ErrorCodes.SHOP_NOT_ENOUGH_GOLD)
	assert_eq(outcome.message, "Es fehlen 120 Gold.")


func test_a_full_stock_of_consumables_is_refused() -> void:
	var save_data := _save(1000)
	var stock: Dictionary[String, int] = {"startfunke": _content.consumables.max_stack}
	save_data = save_data.with_meta_progression(save_data.meta_progression.with_consumables(stock))

	assert_eq(_code(save_data, "startfunke"), ErrorCodes.SHOP_LIMIT_REACHED)


func test_a_full_storage_is_refused() -> void:
	var storage: Array[GridItemEntry] = []
	var size := _content.inventory_grid_config.storage_grid_size
	for row in size.y:
		for column in size.x:
			storage.append(
				GridItemEntry.create("x-%d-%d" % [column, row], "copper_ring", column, row, 0)
			)
	var save_data := _save(1000).with_holdings(ItemHoldings.create([], storage))

	assert_eq(_code(save_data, "bag_ore"), ErrorCodes.SHOP_NO_SPACE)
	assert_eq(_code(save_data, "bone_dust"), ErrorCodes.SHOP_NO_SPACE)


func test_an_unknown_offer_is_refused() -> void:
	var outcome := ShopPurchase.plan_purchase(_save(1000), ShopOfferDef.new(), _content)

	assert_eq(outcome.code, ErrorCodes.SHOP_UNKNOWN_OFFER)
