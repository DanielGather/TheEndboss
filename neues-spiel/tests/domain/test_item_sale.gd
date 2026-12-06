extends GutTest

# Neu, ohne TS-Vorlage (PRD Gold 3.2, Etappe 3): `ItemSale`. Erwartet aus der echten Config:
# Kupferhut (ohne Rezept, Beute-Wert 10 Gold) Normal 10, Meisterwerk × 3 = 30 Gold. Lager: hat-1,
# hat-2; aktives Raster: hat-a; Fach einer Schmiede: hat-f.

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


func _save(qualities: Dictionary[String, int] = {}) -> SaveData:
	var storage: Array[GridItemEntry] = [
		GridItemEntry.create("hat-1", "iron_hat", 0, 0, 0),
		GridItemEntry.create("hat-2", "iron_hat", 2, 0, 0),
		GridItemEntry.create("bag", "bag_ore", 4, 0, 0),
	]
	var active: Array[GridItemEntry] = [GridItemEntry.create("hat-a", "iron_hat", 0, 0, 0)]
	var in_forge: Array[GridItemEntry] = [GridItemEntry.create("hat-f", "iron_hat", 0, 0, 0)]
	var in_bag: Array[GridItemEntry] = [GridItemEntry.create("hat-b", "iron_hat", 0, 0, 0)]
	var holdings := (
		ItemHoldings
		. create(active, storage)
		. with_bag_entries("forge/output", in_forge)
		. with_bag_entries("bag", in_bag)
	)
	return SaveData.create_new(_content).with_holdings(holdings).with_quality_data(
		qualities, {} as Dictionary[String, String], {} as Dictionary[Skills.SkillType, int]
	)


func _plan(save_data: SaveData, raw_ids: Array) -> Outcome:
	var ids: Array[String] = []
	ids.assign(raw_ids)
	return ItemSale.plan_sale(save_data, ids, _content)


func test_pieces_of_storage_and_bags_sell_for_their_value() -> void:
	var qualities: Dictionary[String, int] = {"hat-2": ItemQuality.Tier.MASTERWORK}

	var plan := _plan(_save(qualities), ["hat-1", "hat-2", "hat-b", "hat-1"]) as SalePlan

	assert_eq(plan.instance_ids, ["hat-1", "hat-2", "hat-b"] as Array[String])
	assert_eq(plan.gold_amount, 10 + 30 + 10)


func test_what_cannot_be_sold_is_refused() -> void:
	var save_data := _save()

	assert_eq(_plan(save_data, []).code, ErrorCodes.SALE_NOTHING_SELECTED)
	for not_sellable: String in ["nope", "bag", "hat-a", "hat-f"]:
		assert_eq(
			_plan(save_data, ["hat-1", not_sellable]).code,
			ErrorCodes.SALE_NOT_SELLABLE,
			not_sellable
		)


func test_a_piece_with_a_minted_relic_is_refused() -> void:
	var minted: Array[MintedRelic] = [MintedRelic.create("glutsplitter", PackedFloat32Array([0.4]))]
	var save_data := _save()
	var relics := RelicHoldings.create_empty().with_sockets("hat-1", minted)

	var outcome := _plan(
		save_data.with_meta_progression(save_data.meta_progression.with_relics(relics)), ["hat-1"]
	)

	assert_eq(outcome.code, ErrorCodes.SALE_HAS_RELIC)


func test_selling_takes_the_piece_with_all_its_data_and_gives_gold() -> void:
	var qualities: Dictionary[String, int] = {
		"hat-1": ItemQuality.Tier.GOOD, "hat-2": ItemQuality.Tier.GOOD
	}
	var upgrades: Dictionary[String, int] = {"hat-1": 2}
	var refinements: Dictionary[String, ItemRefinement] = {
		"hat-1": ItemRefinement.create({} as Dictionary[Stats.StatKey, float], 1)
	}
	var save_data := _save(qualities).with_item_upgrades(upgrades)
	save_data = save_data.with_meta_progression(
		save_data.meta_progression.with_item_refinements(refinements).with_economy(
			EconomyState.create(100)
		)
	)
	var plan := _plan(save_data, ["hat-1"]) as SalePlan

	var sold := ItemSale.apply_sale(save_data, plan)

	# 10 × 1,25 = 12,5, abgerundet 12
	assert_eq(sold.meta_progression.economy.gold_amount, 112)
	assert_false(sold.holdings.has_instance("hat-1"))
	assert_true(sold.holdings.has_instance("hat-2"))
	assert_false(sold.item_upgrades.has("hat-1"))
	assert_eq(sold.item_qualities.keys(), ["hat-2"])
	assert_null(sold.meta_progression.get_refinement("hat-1"))
	assert_true(save_data.holdings.has_instance("hat-1"), "der alte Stand bleibt")
