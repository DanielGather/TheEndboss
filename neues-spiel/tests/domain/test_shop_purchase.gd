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


## Der echte Inhalt mit einem Angebot über 5 Knochenstaub für 25 Gold, wie es bis Item-Umbau Teil 2
## im Laden stand: Der Händler verkauft zurzeit kein Material, der Kauf eines Stapels soll trotzdem
## gehen.
func _with_material_offer() -> GameContent:
	var offer := ShopOfferDef.new()
	offer.item_id = "bone_dust"
	offer.quantity = 5
	offer.price = 25
	var content := _content.duplicate() as GameContent
	content.shop_config = _content.shop_config.duplicate() as ShopConfig
	content.shop_config.offers = _content.shop_config.offers.duplicate()
	content.shop_config.offers.append(offer)
	return content


func _plan(save_data: SaveData, id: String) -> Outcome:
	if id != "bone_dust":
		return ShopPurchase.plan_purchase(save_data, _offer(id), _content)
	var content := _with_material_offer()
	return ShopPurchase.plan_purchase(save_data, content.shop_config.offers.back(), content)


func _buy(save_data: SaveData, id: String) -> SaveData:
	var plan := _plan(save_data, id)
	assert_true(plan.is_ok, plan.message)
	return ShopPurchase.apply_purchase(save_data, plan as ShopPurchasePlan)


func _code(save_data: SaveData, id: String) -> String:
	return ShopPurchase.plan_purchase(save_data, _offer(id), _content).code


# PRD Kettenblitz/Pulsschlag 5.3 und 6 (Etappe 9): Der Händler verkauft je eine Rune für jeden
# Zauber (Stufe 1, 120 Gold) und die Fertigkeits-Runen, diese erst nach dem ersten Sieg über ihren
# Boss (wer sie verkauft oder eingeschmolzen hat, kauft sie zurück).
func test_the_merchant_sells_a_rune_for_every_spell() -> void:
	for rune_id: String in ["rune_branching_1", "rune_expansion_1", "rune_blood_magic_1"]:
		assert_not_null(_offer(rune_id), rune_id)
		assert_eq(_offer(rune_id).price, 120, rune_id)
	var after := _buy(_save(120), "rune_blood_magic_1")
	assert_eq(after.holdings.count_of("rune_blood_magic_1"), 1)


# PRD Zauber, Auslöser, Runenwörter 4.7 (Etappe 3): Die Glutgeister gibt es erst nach dem ersten
# Abschluss des Friedhofs auf Stufe 5; Stufe 4 reicht nicht.
func test_the_ember_spirits_are_sold_only_after_tier_5_of_the_graveyard() -> void:
	var tier_4 := _with_graveyard(_save(1000), 4)
	var locked := ShopPurchase.plan_purchase(tier_4, _offer("skill_rune_ember_spirits"), _content)
	assert_eq(locked.code, ErrorCodes.SHOP_OFFER_LOCKED)
	assert_eq(locked.message, "Erst nach Stufe 5 in Friedhof.")

	var tier_5 := _with_graveyard(_save(1000), 5)
	var had_it := SaveFixture.with_materials(tier_5, {"skill_rune_ember_spirits": 1}, _content)
	tier_5 = FoundItems.record(had_it, _content).with_holdings(tier_5.holdings)
	var after := _buy(tier_5, "skill_rune_ember_spirits")
	assert_eq(after.holdings.count_of("skill_rune_ember_spirits"), 1)


# PRD Zauber, Auslöser, Runenwörter 4.7 (Etappe 4): Die Runenmine hat keine Quelle; ein neuer
# Spielstand hat sie nicht und kauft sie von Anfang an für 600 Gold.
func test_the_rune_mine_is_sold_from_the_start_for_600_gold() -> void:
	var fresh := _save(599)
	assert_eq(fresh.holdings.count_of("skill_rune_rune_mine"), 0)
	assert_ne(_code(fresh, "skill_rune_rune_mine"), ErrorCodes.SHOP_OFFER_LOCKED)

	var after := _buy(_save(600), "skill_rune_rune_mine")

	assert_eq(after.holdings.count_of("skill_rune_rune_mine"), 1)
	assert_eq(after.meta_progression.economy.gold_amount, 0)


func _with_graveyard(save_data: SaveData, cleared_tier: int) -> SaveData:
	var progress := save_data.dungeon_progress.duplicate()
	progress["graveyard"] = DungeonProgressEntry.create(cleared_tier, cleared_tier)
	return save_data.with_dungeon_progress(progress)


func test_a_skill_rune_is_sold_only_after_the_first_victory_over_its_boss() -> void:
	var fresh := _save(1000)
	var outcome := ShopPurchase.plan_purchase(fresh, _offer("skill_rune_chain_lightning"), _content)
	assert_eq(outcome.code, ErrorCodes.SHOP_OFFER_LOCKED)
	assert_eq(outcome.message, "Erst nach Sieg gegen Warlock.")
	assert_eq(_code(fresh, "skill_rune_pulse"), ErrorCodes.SHOP_OFFER_LOCKED)

	var records := fresh.boss_records.duplicate()
	records["warlock"] = BossRecord.create(1, 1, 60000, 1, "0.1.8", 1)
	var won := fresh.with_boss_records(records)
	# Etappe 10: Solange die Rune geschuldet ist (Lager voll), verkauft der Händler sie nicht; sie
	# kommt geschenkt. Gekauft wird sie, nachdem sie einmal da war (verkauft oder eingeschmolzen).
	var owed := ShopPurchase.plan_purchase(won, _offer("skill_rune_chain_lightning"), _content)
	assert_eq(owed.code, ErrorCodes.SHOP_OFFER_LOCKED)
	assert_eq(owed.message, "Kommt geschenkt, sobald Platz ist.")
	var had_it := SaveFixture.with_materials(won, {"skill_rune_chain_lightning": 1}, _content)
	won = FoundItems.record(had_it, _content).with_holdings(won.holdings)

	var after := _buy(won, "skill_rune_chain_lightning")
	assert_eq(after.holdings.count_of("skill_rune_chain_lightning"), 1)
	assert_eq(
		after.meta_progression.economy.gold_amount,
		1000 - _offer("skill_rune_chain_lightning").price
	)
	assert_eq(_code(after, "skill_rune_chain_lightning"), ErrorCodes.SHOP_LIMIT_REACHED)
	assert_eq(_code(after, "skill_rune_pulse"), ErrorCodes.SHOP_OFFER_LOCKED)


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
				GridItemEntry.create("x-%d-%d" % [column, row], "gear_ring", column, row, 0)
			)
	var save_data := _save(1000).with_holdings(ItemHoldings.create([], storage))

	assert_eq(_code(save_data, "bag_ore"), ErrorCodes.SHOP_NO_SPACE)
	assert_eq(_plan(save_data, "bone_dust").code, ErrorCodes.SHOP_NO_SPACE)


func test_an_unknown_offer_is_refused() -> void:
	var outcome := ShopPurchase.plan_purchase(_save(1000), ShopOfferDef.new(), _content)

	assert_eq(outcome.code, ErrorCodes.SHOP_UNKNOWN_OFFER)
