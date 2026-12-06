extends GutTest

# Neu, ohne TS-Vorlage (alle Tests von 4b sind neu): In TheIdle ist der Spielstand das Interface
# `CharacterSaveData` (Schema v5, characterSave.ts). Hier ist `SaveData` eine typisierte Klasse mit
# Schema-Version 1; `to_dict` ist die eine Richtung der Dictionary-Grenze (`from_dict` die andere,
# siehe test_save_data_structure.gd und test_save_data_roundtrip.gd).
#
# Nicht im Spielstand gegenüber Schema v5: `talents`, `activeAction`, `yieldProgress`,
# `accountResourceTotals`, `currentHp`, `baseStats`, `revision`. Neu: `boss_records` (Beschluss 9)
# und `boss_loot_claim_count` (Beschluss 27).

var _game_content: GameContent


func before_all() -> void:
	_game_content = SaveFixture.load_content()


func test_the_schema_version_is_at_least_34() -> void:
	assert_gte(SaveData.SCHEMA_VERSION, 34)


func test_a_new_character_starts_with_level_1_skills_and_empty_counters() -> void:
	var save_data := SaveData.create_new(_game_content)

	for skill_type: Skills.SkillType in Skills.SkillType.values():
		assert_eq(save_data.skills.get_progress(skill_type).level, 1)
		assert_eq(save_data.skills.get_progress(skill_type).xp, 0)
	assert_eq(SaveFixture.material_quantities(save_data.holdings, _game_content), {})
	assert_eq(save_data.holdings.next_stack_number, 0)
	assert_eq(save_data.active_grid.size(), 0)
	assert_eq(save_data.account_stats.equipment_crafted_count, 0)
	assert_eq(save_data.account_stats.total_damage_dealt, 0.0)
	assert_eq(save_data.account_stats.dungeon_kill_count, 0)
	assert_eq(save_data.item_upgrades, {})
	assert_eq(save_data.boss_records.size(), 0)
	assert_eq(save_data.boss_loot_claim_count, 0)


func test_a_new_character_gets_the_starter_items_in_the_storage() -> void:
	# starter_storage_item_ids = [iron_hat, copper_gloves, copper_boots]: zwei 2 x 2-Teile und ein L
	# aus drei Zellen, nebeneinander ab der ersten freien Stelle
	# (InventoryGrid.build_starter_storage_grid).
	var save_data := SaveData.create_new(_game_content)

	assert_eq(
		GridFixture.describe(save_data.storage_grid),
		[
			"starter-0-iron_hat:iron_hat@0,0/0",
			"starter-1-copper_gloves:copper_gloves@2,0/0",
			"starter-2-copper_boots:copper_boots@4,0/0"
		]
	)


func test_a_new_character_gets_the_starter_bags_behind_the_starter_items() -> void:
	var content := SaveFixture.load_content()
	content.inventory_grid_config.starter_bag_item_ids = (
		["bag_ore", "bag_jewelry_box"] as Array[String]
	)

	var save_data := SaveData.create_new(content)

	var bag_ids: Array[String] = []
	for storage_entry in save_data.storage_grid:
		if content.get_item(storage_entry.item_id) is BagItemDef:
			bag_ids.append(storage_entry.instance_id)
	assert_eq(bag_ids, ["starter-bag-0-bag_ore", "starter-bag-1-bag_jewelry_box"] as Array[String])


func test_create_keeps_every_part_it_was_given() -> void:
	var skills := SkillSet.create_initial()
	var holdings := ItemHoldings.create_empty()
	var stats := AccountStats.create_empty()
	var upgrades: Dictionary[String, int] = {}
	var records: Dictionary[String, BossRecord] = {}

	var save_data := SaveData.create(skills, holdings, stats, upgrades, records, 4)

	assert_same(save_data.skills, skills)
	assert_same(save_data.holdings, holdings)
	assert_same(save_data.active_grid, holdings.active_grid)
	assert_same(save_data.storage_grid, holdings.storage_grid)
	assert_same(save_data.account_stats, stats)
	assert_same(save_data.item_upgrades, upgrades)
	assert_same(save_data.boss_records, records)
	assert_eq(save_data.boss_loot_claim_count, 4)


func test_to_dict_has_exactly_the_fields_of_the_schema() -> void:
	var document := SaveFixture.rich_save().to_dict()

	var keys := document.keys()
	keys.sort()
	assert_eq(
		keys,
		[
			"ability_mastery",
			"account_stats",
			"active_grid",
			"bag_contents",
			"boss_loot_claim_count",
			"boss_records",
			"dungeon_progress",
			"item_artwork_effects",
			"item_qualities",
			"item_upgrades",
			"meta_progression",
			"next_stack_number",
			"quality_pity",
			"schema_version",
			"skills",
			"storage_grid"
		]
	)
	assert_eq(document["schema_version"], SaveData.SCHEMA_VERSION)


func test_to_dict_writes_skills_and_account_stats() -> void:
	var document := SaveFixture.rich_save().to_dict()

	assert_eq(
		document["skills"],
		{
			"smelting": {"level": 3, "xp": 150},
			"smithing": {"level": 2, "xp": 70},
			"jewelcrafting": {"level": 1, "xp": 0}
		}
	)
	assert_eq(
		document["account_stats"],
		{
			"equipment_crafted_count": 2,
			"total_damage_dealt": 480.5,
			"dungeon_kill_count": 17,
			"dungeon_best_survival_ms": 125000,
			"dungeon_best_kills": 40,
			"play_time_ms": 3600000,
			"dungeon_run_count": 0,
			"treasure_goblins_seen": 0,
			"treasure_goblins_killed": 0,
			"treasure_goblins_escaped": 0,
		}
	)


func test_to_dict_writes_upgrades_boss_records_the_claim_counter_and_the_stack_counter() -> void:
	var document := SaveFixture.rich_save().to_dict()

	assert_eq(document["next_stack_number"], 2)
	assert_eq(document["item_upgrades"], {"crafted-0": 2, "boss-loot-0": 1})
	assert_eq(
		document["boss_records"],
		{
			"warlock":
			{
				"attempts": 5,
				"wins": 2,
				"best_time_ms": 90000,
				"best_time_at_unix": 1,
				"best_time_build": "0.1.0",
				"highest_cleared_tier": 0,
			}
		}
	)
	assert_eq(document["boss_loot_claim_count"], 1)


func test_to_dict_writes_both_grids_entry_by_entry() -> void:
	var document := SaveFixture.rich_save().to_dict()

	assert_eq(
		document["active_grid"],
		[
			{
				"instance_id": "crafted-0",
				"item_id": "iron_hat",
				"column": 0,
				"row": 0,
				"rotation_quarter_turns": 0,
				"mirrored": false,
				"count": 1
			}
		]
	)
	var storage_entries: Array = document["storage_grid"]
	assert_eq(storage_entries.size(), 5)
	assert_eq(storage_entries[2]["instance_id"], "boss-loot-0")
	assert_eq(storage_entries[2]["item_id"], "warlock_ring")
	assert_eq(storage_entries[2]["column"], 4)


func test_to_dict_writes_the_stack_count_and_the_contents_of_a_bag() -> void:
	var document := SaveFixture.rich_save().to_dict()

	var storage_entries: Array = document["storage_grid"]
	assert_eq(storage_entries[4]["instance_id"], "stack-0")
	assert_eq(storage_entries[4]["count"], 4)
	var bag_entries: Array = document["bag_contents"]["starter-bag-0-bag_ore"]
	assert_eq(bag_entries.size(), 1)
	assert_eq(bag_entries[0]["item_id"], "raw_ore_copper")
	assert_eq(bag_entries[0]["count"], 12)


func test_to_dict_writes_a_rotation() -> void:
	var save_data := SaveFixture.rich_save()
	save_data.active_grid[0] = SaveFixture.entry("crafted-0", "iron_hat", 1, 2, 3)

	var written: Dictionary = save_data.to_dict()["active_grid"][0]

	assert_eq(written["column"], 1)
	assert_eq(written["row"], 2)
	assert_eq(written["rotation_quarter_turns"], 3)


func test_to_dict_writes_a_mirrored_item_as_mirrored() -> void:
	var save_data := SaveFixture.rich_save()
	save_data.active_grid[0] = SaveFixture.entry("crafted-0", "iron_hat", 1, 2, 1, true)

	var written: Dictionary = save_data.to_dict()["active_grid"][0]

	assert_true(written["mirrored"])


func test_the_dictionary_is_a_copy_and_changing_it_does_not_change_the_save() -> void:
	var save_data := SaveFixture.rich_save()

	var document := save_data.to_dict()
	document["bag_contents"].clear()
	document["storage_grid"].clear()
	document["skills"]["smelting"]["level"] = 99

	assert_eq(save_data.holdings.count_of("raw_ore_copper"), 12)
	assert_eq(save_data.storage_grid.size(), 5)
	assert_eq(save_data.skills.smelting.level, 3)
