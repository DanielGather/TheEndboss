extends GutTest

# Neu (PRD Stäbe/Runen/Passivbaum 4.1 und 4.2, Etappe 1): Runenplätze je Stab und Qualität, nur ein
# Stab im aktiven Raster (STAFF_ALREADY_ACTIVE), der letzte Stab bleibt (STAFF_LAST_ONE).
# Erwartet aus der Config: Lehrlingsstab 1 Platz, Eisenstäbe 2, Knochenzepter 3; Meisterwerk und
# Kunstwerk +1; höchstens 4.

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


func _staff(item_id: String) -> StaffItemDef:
	return _content.get_item(item_id) as StaffItemDef


func _holdings(active_ids: Array, storage_ids: Array) -> ItemHoldings:
	var active: Array[GridItemEntry] = []
	for index in active_ids.size():
		active.append(GridItemEntry.create("active-%d" % index, active_ids[index], index, 0, 0))
	var storage: Array[GridItemEntry] = []
	for index in storage_ids.size():
		storage.append(GridItemEntry.create("stored-%d" % index, storage_ids[index], index, 0, 0))
	return ItemHoldings.create(active, storage)


func test_support_slots_follow_staff_and_quality() -> void:
	var config := _content.staff_config

	assert_eq(StaffRules.support_slot_count_for(_staff("novice_staff"), 0, config), 1)
	assert_eq(
		StaffRules.support_slot_count_for(
			_staff("iron_staff_volley"), ItemQuality.Tier.FINE, config
		),
		2
	)
	assert_eq(
		StaffRules.support_slot_count_for(
			_staff("iron_staff_volley"), ItemQuality.Tier.MASTERWORK, config
		),
		3
	)
	assert_eq(
		StaffRules.support_slot_count_for(
			_staff("deathknight_staff"), ItemQuality.Tier.ARTWORK, config
		),
		4
	)


func test_support_slots_never_exceed_the_cap() -> void:
	var big_staff := _staff("deathknight_staff").duplicate() as StaffItemDef
	big_staff.support_slot_count = 4

	assert_eq(
		StaffRules.support_slot_count_for(
			big_staff, ItemQuality.Tier.MASTERWORK, _content.staff_config
		),
		4
	)


func test_a_second_staff_is_refused_in_the_active_grid() -> void:
	var holdings := _holdings(["novice_staff"], ["copper_staff"])

	var outcome := InventoryGrid.plan_grid_move(
		holdings,
		GridMove.create("stored-0", GridLayouts.GridName.ACTIVE, GridPlacement.create(3, 0, 0)),
		_content
	)

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.STAFF_ALREADY_ACTIVE)
	assert_eq(outcome.message, "Im aktiven Raster liegt schon ein Stab.")


func test_the_active_staff_may_move_within_the_active_grid() -> void:
	var holdings := _holdings(["novice_staff"], [])

	var outcome := InventoryGrid.plan_grid_move(
		holdings,
		GridMove.create("active-0", GridLayouts.GridName.ACTIVE, GridPlacement.create(4, 1, 0)),
		_content
	)

	assert_true(outcome.is_ok, outcome.message)


func test_a_first_staff_and_other_gear_may_enter_the_active_grid() -> void:
	var holdings := _holdings(["iron_hat"], ["copper_staff", "copper_gloves"])

	for instance_id: String in ["stored-0", "stored-1"]:
		var outcome := InventoryGrid.plan_grid_move(
			holdings,
			GridMove.create(
				instance_id, GridLayouts.GridName.ACTIVE, GridPlacement.create(4, 0, 0)
			),
			_content
		)
		assert_true(outcome.is_ok, instance_id + ": " + outcome.message)


func test_any_number_of_staffs_may_lie_in_the_storage() -> void:
	var holdings := _holdings(["novice_staff"], ["copper_staff", "warlock_staff"])

	var outcome := InventoryGrid.plan_grid_move(
		holdings,
		GridMove.create("active-0", GridLayouts.GridName.STORAGE, GridPlacement.create(6, 0, 0)),
		_content
	)

	assert_true(outcome.is_ok, outcome.message)


func test_a_quick_move_does_not_bring_a_second_staff_into_the_active_grid() -> void:
	var holdings := _holdings(["novice_staff"], ["copper_staff"])

	var insert := InventoryTransfer.plan_insert_into_container(
		holdings, "stored-0", ContainerIds.ACTIVE, _content
	)
	var quick := InventoryTransfer.plan_quick_move(
		holdings, "stored-0", [] as Array[String], _content
	)

	assert_eq(insert.code, ErrorCodes.STAFF_ALREADY_ACTIVE)
	assert_eq(quick.code, ErrorCodes.STAFF_ALREADY_ACTIVE)


func test_the_last_staff_cannot_be_destroyed() -> void:
	var no_upgrades: Dictionary[String, int] = {}
	var one_staff := ItemUpgradeState.create(_holdings(["novice_staff"], []), no_upgrades)
	var two_staffs := ItemUpgradeState.create(
		_holdings(["novice_staff"], ["copper_staff"]), no_upgrades
	)

	var refused := ItemDestruction.plan_item_destruction(one_staff, "active-0", _content)

	assert_eq(refused.code, ErrorCodes.STAFF_LAST_ONE)
	assert_true(ItemDestruction.plan_item_destruction(two_staffs, "stored-0", _content).is_ok)


func test_the_last_staff_cannot_be_sold() -> void:
	var one_staff := SaveData.create_new(_content).with_holdings(_holdings([], ["copper_staff"]))
	var two_staffs := SaveData.create_new(_content).with_holdings(
		_holdings([], ["copper_staff", "novice_staff"])
	)

	assert_eq(
		ItemSale.plan_sale(one_staff, ["stored-0"] as Array[String], _content).code,
		ErrorCodes.STAFF_LAST_ONE
	)
	assert_true(ItemSale.plan_sale(two_staffs, ["stored-0"] as Array[String], _content).is_ok)
	assert_eq(
		ItemSale.plan_sale(two_staffs, ["stored-0", "stored-1"] as Array[String], _content).code,
		ErrorCodes.STAFF_LAST_ONE,
		"beide zugleich: es bliebe keiner"
	)


func test_the_last_staff_cannot_be_salvaged() -> void:
	var one_staff := _crafting_state(_holdings([], ["copper_staff"]))
	var two_staffs := _crafting_state(_holdings(["novice_staff"], ["copper_staff"]))

	assert_eq(
		ItemSalvage.plan_salvage(one_staff, ["stored-0"] as Array[String], _content).code,
		ErrorCodes.STAFF_LAST_ONE
	)
	assert_true(ItemSalvage.plan_salvage(two_staffs, ["stored-0"] as Array[String], _content).is_ok)


func test_bulk_salvage_never_offers_a_staff() -> void:
	var state := _crafting_state(_holdings([], ["copper_staff", "novice_staff", "iron_hat"]))
	var kinds: Array[ItemCategory.Kind] = [ItemCategory.Kind.GEAR, ItemCategory.Kind.JEWEL]
	var no_upgrades: Dictionary[String, int] = {}

	var candidates := ItemSalvage.find_bulk_candidates(
		state,
		no_upgrades,
		RelicHoldings.create_empty(),
		ItemQuality.Tier.ARTWORK,
		true,
		kinds,
		_content
	)

	assert_eq(candidates, ["stored-2"] as Array[String])


func _crafting_state(holdings: ItemHoldings) -> CraftingState:
	var save_data := SaveData.create_new(_content).with_holdings(holdings)
	return CraftingState.create(
		save_data.skills,
		save_data.holdings,
		save_data.account_stats,
		save_data.item_qualities,
		save_data.item_artwork_effects,
		save_data.quality_pity,
		save_data.meta_progression.frame_types
	)
