extends SaveReaderTestCase

# Neu (PRD Stäbe/Runen/Passivbaum 6, Etappe 2): Jeder Spielstand hat einen Stab mit eingesetzter
# Fertigkeits-Rune (`StaffStarter`), ein neuer wie einer der Version 26; die Migration 26 → 27
# leert dazu die vergebenen Knoten des Passivbaums (die Punkte bleiben, sie kommen aus den Kills).


func _real_content() -> GameContent:
	return load(SaveFixture.GAME_CONTENT_PATH) as GameContent


func _staff_entries(save_data: SaveData, content: GameContent) -> Array[GridItemEntry]:
	var staffs: Array[GridItemEntry] = []
	for grid_entry in save_data.get_all_grid_entries():
		if content.get_item(grid_entry.item_id) is StaffItemDef:
			staffs.append(grid_entry)
	return staffs


func test_a_new_character_starts_with_the_novice_staff_and_its_skill_rune() -> void:
	var content := _real_content()

	var save_data := SaveData.create_new(content)

	assert_eq(save_data.active_grid.size(), 1)
	var staff := save_data.active_grid[0]
	assert_eq(staff.item_id, "novice_staff")
	var rune_set := save_data.meta_progression.staff_runes.get_set(staff.instance_id)
	assert_eq(rune_set.skill_rune_id, &"fireball")
	assert_true(rune_set.supports.is_empty())
	assert_true(
		(
			InventoryGrid
			. validate_grid_layout(
				save_data.active_grid,
				content.inventory_grid_config.active_grid_size,
				content.get_item_shapes_by_item_id()
			)
			. is_ok
		)
	)


func test_the_starter_is_given_only_once() -> void:
	var content := _real_content()
	var save_data := SaveData.create_new(content)

	var again := StaffStarter.ensure(save_data, content)

	assert_same(again, save_data)


func test_a_player_who_owns_a_staff_gets_no_second_one() -> void:
	var content := _real_content()
	var storage: Array[GridItemEntry] = [GridItemEntry.create("staff-x", "copper_staff", 0, 0, 0)]
	var save_data := SaveData.create_new(content).with_holdings(ItemHoldings.create([], storage))

	var ensured := StaffStarter.ensure(save_data, content)

	assert_eq(_staff_entries(ensured, content).size(), 1)


func test_the_starter_goes_to_the_storage_when_the_active_grid_is_full() -> void:
	var content := _real_content()
	var active: Array[GridItemEntry] = []
	var grid_size := content.inventory_grid_config.active_grid_size
	for row in grid_size.y:
		for column in grid_size.x:
			active.append(
				GridItemEntry.create("ring-%d-%d" % [column, row], "warlock_ring", column, row, 0)
			)
	var save_data := SaveData.create_new(content).with_holdings(ItemHoldings.create(active, []))

	var ensured := StaffStarter.ensure(save_data, content)

	assert_eq(ensured.active_grid.size(), active.size())
	assert_eq(ensured.storage_grid.size(), 1)
	assert_eq(ensured.storage_grid[0].item_id, "novice_staff")
	assert_eq(
		(
			ensured
			. meta_progression
			. staff_runes
			. get_set(ensured.storage_grid[0].instance_id)
			. skill_rune_id
		),
		&"fireball"
	)


func _version_26_document() -> Dictionary:
	var document := SaveFixture.rich_document()
	document["schema_version"] = 26
	var meta: Dictionary = document["meta_progression"]
	meta.erase("staff_runes")
	meta["passive_nodes"] = ["way:start:glut:0", "way:start:glut:1"]
	return document


func test_a_version_26_document_loads_with_staff_rune_and_free_passive_points() -> void:
	var content := _real_content()
	var before := assert_loaded(read_document(SaveFixture.rich_document(), content))

	var save_data := assert_loaded(read_document(_version_26_document(), content))

	assert_eq(save_data.meta_progression.passive_node_ids, PackedStringArray())
	assert_eq(
		save_data.meta_progression.total_kill_count,
		before.meta_progression.total_kill_count,
		"die Kills und damit die Punkte bleiben"
	)
	var staffs := _staff_entries(save_data, content)
	assert_eq(staffs.size(), 1)
	assert_eq(staffs[0].item_id, "novice_staff")
	assert_eq(save_data.holdings.find_container_id(staffs[0].instance_id), ContainerIds.ACTIVE)
	assert_eq(
		save_data.meta_progression.staff_runes.get_set(staffs[0].instance_id).skill_rune_id,
		&"fireball"
	)
	assert_eq(save_data.to_dict()["schema_version"], 27)
	assert_eq(SaveData.SCHEMA_VERSION, 27)


func test_a_migrated_document_keeps_everything_else() -> void:
	var content := _real_content()
	var before := assert_loaded(read_document(SaveFixture.rich_document(), content))

	var save_data := assert_loaded(read_document(_version_26_document(), content))

	assert_eq(save_data.get_all_grid_entries().size(), before.get_all_grid_entries().size())
	assert_eq(save_data.item_upgrades, before.item_upgrades)
	assert_eq(save_data.boss_records.keys(), before.boss_records.keys())
