extends GutTest

# PRD_Beute_Fortschrittskette 4.1 und 6: Die zusätzliche Beute eines Dungeons (`DungeonDef.loot`)
# und der Eisen-Teaser der Krypta (Elite-Zusatz: 1 Eisenerz zu 3 %, ab Stufe 3, Pech-Ausgleich
# `crypt_iron_elite`).

const CRYPT_PATH: String = "res://src/config/dungeon/dungeons/crypt.tres"


func test_every_dungeon_loot_file_is_valid() -> void:
	var files := ResourceScan.load_all_of_class("res://src/config", DungeonLootConfig)
	assert_gt(files.size(), 0)
	for loaded: Resource in files:
		assert_eq(
			(loaded as DungeonLootConfig).validate(), [] as Array[String], loaded.resource_path
		)


func test_every_loot_table_file_is_valid() -> void:
	var files := ResourceScan.load_all_of_class("res://src/config", LootTableDef)
	assert_gte(files.size(), 4, "Elite-Zusatz der Krypta und drei Boss-Materialien")
	for loaded: Resource in files:
		assert_eq((loaded as LootTableDef).validate(), [] as Array[String], loaded.resource_path)


func test_the_crypt_elites_drop_iron_ore_as_a_teaser() -> void:
	var crypt := load(CRYPT_PATH) as DungeonDef
	var table := crypt.loot.elite_bonus_table

	assert_eq(table.guaranteed.size(), 0)
	assert_eq(table.weighted.size(), 3, "die Essenzen (Item-Umbau Teil 2, test_essence_loot.gd)")
	assert_eq(table.independent.size(), 1)
	var iron := table.independent[0]
	assert_eq(iron.item_id, "raw_ore_iron")
	assert_eq(iron.drop_chance_percent, 3.0)
	assert_eq([iron.quantity_min, iron.quantity_max], [10, 10], "× 10: ein Barren kostet 10 Erz")
	assert_eq(iron.min_tier, 3)
	assert_eq(iron.max_tier, 0)
	assert_eq(iron.pity_key, "crypt_iron_elite")


func test_an_empty_config_is_valid() -> void:
	assert_eq(DungeonLootConfig.new().validate(), [] as Array[String])


func test_problems_of_the_elite_table_carry_its_name_up_to_the_dungeon() -> void:
	var loot := DungeonLootConfig.new()
	loot.elite_bonus_table = LootFixture.table([], [LootFixture.entry("")])
	var dungeon := DungeonConfigFixture.build_dungeon()
	dungeon.loot = loot

	assert_has(dungeon.validate(), "loot: elite_bonus_table: independent[0]: item_id fehlt.")


func test_the_dungeon_content_needs_pity_rules() -> void:
	var content := DungeonContentFixture.build_content()
	content.pity_rules = null

	assert_has(content.validate(), "pity_rules fehlt.")
