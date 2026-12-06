extends GutTest

# Neu, ohne TS-Vorlage (PRD Gold 3.4, Etappe 5): Taschen und Lager vergrößern. Erwartet aus dem PRD:
# Tasche 200 / 600 / 1800 (Essenz-Tasche und Schatulle die Hälfte), Lager 300 / 700 / 1500 / 3000 /
# 50000 (12 × 13, 12 × 14, 12 × 15, 13 × 16, 15 × 20; Daniel, 24.11.2026), Tasche je Stufe +1 Zeile;
# Erzbeutel innen 5 × 4, Lager 12 × 12.

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


func _save(gold: int) -> SaveData:
	var storage: Array[GridItemEntry] = [
		GridItemEntry.create("ore", "bag_ore", 0, 0, 0),
		GridItemEntry.create("box", "bag_jewelry_box", 4, 0, 0),
	]
	var save_data := SaveData.create_new(_content).with_storage_grid(storage)
	return save_data.with_meta_progression(
		save_data.meta_progression.with_economy(EconomyState.create(gold))
	)


func _upgrade(save_data: SaveData, container_id: String) -> SaveData:
	var plan := SpaceUpgrade.plan_upgrade(save_data, container_id, _content)
	assert_true(plan.is_ok, plan.message)
	return SpaceUpgrade.apply_upgrade(save_data, plan as SpaceUpgradePlan, _content)


func _code(save_data: SaveData, container_id: String) -> String:
	return SpaceUpgrade.plan_upgrade(save_data, container_id, _content).code


func _size(save_data: SaveData, container_id: String) -> Vector2i:
	return save_data.holdings.get_container_def(container_id, _content).size


func test_a_bag_grows_one_row_per_level_up_to_three() -> void:
	var save_data := _save(2700)
	var shared_size := (_content.get_item("bag_ore") as BagItemDef).container_def.size

	for expected: Array in [[2500, 5], [1900, 6], [100, 7]]:
		save_data = _upgrade(save_data, "ore")
		assert_eq(save_data.meta_progression.economy.gold_amount, expected[0])
		assert_eq(_size(save_data, "ore"), Vector2i(5, expected[1]))

	assert_eq(_code(save_data, "ore"), ErrorCodes.SPACE_UPGRADE_MAX_LEVEL)
	assert_eq((_content.get_item("bag_ore") as BagItemDef).container_def.size, shared_size)


func test_the_jewelry_box_costs_half() -> void:
	assert_eq(_code(_save(99), "box"), ErrorCodes.SHOP_NOT_ENOUGH_GOLD)
	assert_eq(_upgrade(_save(100), "box").meta_progression.economy.gold_amount, 0)


func test_the_storage_grows_in_five_levels() -> void:
	var save_data := _save(55500)
	for expected: Vector2i in [
		Vector2i(12, 13), Vector2i(12, 14), Vector2i(12, 15), Vector2i(13, 16), Vector2i(15, 20)
	]:
		save_data = _upgrade(save_data, ContainerIds.STORAGE)
		assert_eq(_size(save_data, ContainerIds.STORAGE), expected)
	assert_eq(save_data.meta_progression.economy.gold_amount, 0)
	assert_eq(_code(save_data, ContainerIds.STORAGE), ErrorCodes.SPACE_UPGRADE_MAX_LEVEL)


func test_the_new_columns_take_items_and_survive_saving_and_loading() -> void:
	var save_data := _save(55500)
	for level in 5:
		save_data = _upgrade(save_data, ContainerIds.STORAGE)
	var move := GridMove.create(
		"box", GridLayouts.GridName.STORAGE, GridPlacement.create(13, 19, 0)
	)
	var plan := InventoryGrid.plan_grid_move(save_data.holdings, move, _content)
	assert_true(plan.is_ok, plan.message)
	save_data = save_data.with_holdings((plan as GridMovePlan).resulting_holdings)

	var loaded := SaveData.from_dict(SaveFixture.through_json(save_data.to_dict()), _content)

	assert_true(loaded.is_ok, loaded.message)
	var box := (loaded as LoadedSave).save_data.holdings.find_entry("box")
	assert_eq(box.get_position(), Vector2i(13, 19))


func test_only_storage_and_own_bags_can_grow() -> void:
	for unknown_id: String in [ContainerIds.ACTIVE, "nope"]:
		assert_eq(_code(_save(5000), unknown_id), ErrorCodes.SPACE_UPGRADE_UNKNOWN, unknown_id)


func test_the_new_rows_take_items_and_survive_saving_and_loading() -> void:
	var save_data := _upgrade(_upgrade(_save(1000), "ore"), ContainerIds.STORAGE)
	var move := GridMove.create("box", GridLayouts.GridName.STORAGE, GridPlacement.create(0, 12, 0))
	var plan := InventoryGrid.plan_grid_move(save_data.holdings, move, _content)
	assert_true(plan.is_ok, plan.message)
	save_data = save_data.with_holdings((plan as GridMovePlan).resulting_holdings)
	var in_bag: Array[GridItemEntry] = [
		GridItemEntry.create("s", "raw_ore_copper", 4, 4, 0, false, 3)
	]
	save_data = save_data.with_holdings(save_data.holdings.with_bag_entries("ore", in_bag))

	var document: Variant = SaveFixture.through_json(save_data.to_dict())
	var loaded := SaveData.from_dict(document, _content)

	assert_true(loaded.is_ok, loaded.message)
	var holdings := (loaded as LoadedSave).save_data.holdings
	assert_eq(holdings.find_entry("box").row, 12)
	assert_eq(holdings.find_container_id("s"), "ore")
	assert_eq(holdings.find_entry("s").row, 4)


func test_material_fills_the_new_row_of_a_bag() -> void:
	var save_data := _upgrade(_save(200), "ore")
	var stack_max := (_content.get_item("raw_ore_copper") as StackableItemDef).stack_max

	var insertion := save_data.holdings.with_material_added(
		"raw_ore_copper", stack_max * 25, _content
	)

	assert_eq(insertion.leftover_count, 0)
	assert_eq(insertion.holdings.get_bag_entries("ore").size(), 25)


func test_levels_beyond_the_config_count_like_the_last_one() -> void:
	var save_data := _save(0)
	var levels: Dictionary[String, int] = {"ore": 9}
	save_data = (
		save_data
		. with_meta_progression(
			save_data.meta_progression.with_economy(EconomyState.create(0, levels, 9))
		)
		. with_growth(_content)
	)
	assert_eq(_size(save_data, "ore"), Vector2i(5, 7))
	assert_eq(_size(save_data, ContainerIds.STORAGE), Vector2i(15, 20))


func test_without_the_growth_items_in_the_lost_row_move_to_a_free_place() -> void:
	var entry := GridItemEntry.create("hat", "gear_head", 0, 11, 0)
	var layouts := GridLayouts.create([] as Array[GridItemEntry], [entry] as Array[GridItemEntry])

	var growth := ContainerGrowth.create(0, Vector2i(0, 1))
	var kept := InventoryGrid.repair_grid_layouts(layouts, _content, growth)
	var moved := InventoryGrid.repair_grid_layouts(layouts, _content)

	assert_same(kept, layouts)
	assert_eq(moved.storage_grid[0].get_position(), Vector2i.ZERO)
