extends GutTest

# Portiert aus bossLoot.test.ts (TheIdle) die Fälle von "validateBossLootTables" und aus "Boss-Loot-
# Items im restlichen Spiel", die mehrere Tabellen oder die Item-Liste brauchen und deshalb bei
# `GameContent` stehen (Regel 4: die Tabelle selbst prüft sich in test_boss_loot_table.gd):
# - "accepts the real config as shipped"
# - "rejects a duplicate bossId"
# - "rejects a drop id used twice" (über Tabellen hinweg; innerhalb einer Tabelle bei der Tabelle)
# - "jedes Boss-Item steht in ITEM_DEFS und hat Stat-Werte": jedes Beuteteil ist ein Item aus
#   `GameContent.items` und eine Ausrüstung; `stats` ist ihr Pflichtfeld (Beschluss 3).
# Die Fälle ohne Tests der Referenz stehen am Ende.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"


func _assert_single_problem(problems: Array[String], expected_text: String) -> void:
	assert_eq(problems.size(), 1, "Probleme: %s" % [problems])
	if problems.size() == 1:
		assert_string_contains(problems[0], expected_text)


## Eine gültige Tabelle für den Fixture-Inhalt: gear_head ist die einzige Ausrüstung.
func _table(boss_id: String, item_id: String = "gear_head") -> BossLootTable:
	var drop := BossLootDrop.new()
	drop.item_id = item_id
	drop.drop_chance = 1.0
	var loot_table := BossLootTable.new()
	loot_table.boss_id = boss_id
	loot_table.offered_item_count = 1
	loot_table.drops = [drop] as Array[BossLootDrop]
	return loot_table


## Der Fixture-Inhalt mit diesen Tabellen und einem Boss je Tabelle (eine Tabelle eines unbekannten
## Boss lehnt `GameContent` ab, siehe test_boss_encounters.gd).
func _content_with(loot_tables: Array[BossLootTable]) -> GameContent:
	var content := ContentFixture.build_content()
	content.boss_loot_tables = loot_tables
	var seen_boss_ids: Dictionary[String, bool] = {}
	for loot_table in loot_tables:
		if loot_table == null or seen_boss_ids.has(loot_table.boss_id):
			continue
		seen_boss_ids[loot_table.boss_id] = true
		var encounter := BossEncounterConfig.new()
		encounter.boss_id = loot_table.boss_id
		content.boss_encounters.append(encounter)
	return content


# bossLoot.test.ts


func test_the_real_config_is_accepted_as_shipped() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent
	assert_not_null(content)
	if content == null:
		return

	assert_eq(content.boss_loot_tables.size(), 2, "Warlock und Deathknight")
	assert_eq(content.validate(), [] as Array[String])


func test_a_duplicate_boss_id_is_rejected() -> void:
	var content := _content_with([_table("test_boss"), _table("test_boss")] as Array[BossLootTable])

	var problems := content.validate()

	assert_gt(problems.size(), 0)
	assert_string_contains(problems[0], "test_boss")
	assert_string_contains(problems[0], "doppelte boss_id")


func test_a_drop_item_used_by_two_tables_is_rejected() -> void:
	var content := _content_with([_table("first"), _table("second")] as Array[BossLootTable])

	_assert_single_problem(content.validate(), "gear_head")


func test_every_real_drop_is_equipment_of_the_item_list_with_stats() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent
	assert_not_null(content)
	if content == null:
		return

	var drop_count := 0
	for loot_table in content.boss_loot_tables:
		for drop in loot_table.drops:
			drop_count += 1
			var drop_item := content.get_item(drop.item_id)
			assert_true(drop_item is GridEquipmentItemDef, "%s: Ausrüstung" % drop.item_id)
			if drop_item is GridEquipmentItemDef:
				assert_not_null(
					(drop_item as GridEquipmentItemDef).stats, "%s: Stats" % drop.item_id
				)
	assert_gt(drop_count, 0)


# Zusätze: Fälle ohne TS-Vorlage


func test_a_drop_with_an_unknown_item_is_rejected() -> void:
	var content := _content_with([_table("test_boss", "does_not_exist")] as Array[BossLootTable])

	var problems := content.validate()

	_assert_single_problem(problems, "kein Ausrüstungs-Item")
	assert_string_contains(problems[0], "does_not_exist")
	assert_string_contains(problems[0], "test_boss")


func test_a_drop_with_a_resource_item_is_rejected() -> void:
	var content := _content_with([_table("test_boss", "ingot_copper")] as Array[BossLootTable])

	var problems := content.validate()

	_assert_single_problem(problems, "kein Ausrüstungs-Item")
	assert_string_contains(problems[0], "ingot_copper")


func test_the_problems_of_a_table_are_prefixed_with_its_boss_id() -> void:
	var loot_table := _table("test_boss")
	loot_table.offered_item_count = 3
	var content := _content_with([loot_table] as Array[BossLootTable])

	var problems := content.validate()

	_assert_single_problem(problems, "test_boss")
	assert_string_contains(problems[0], "bietet 3 Items an")


func test_an_empty_slot_in_the_table_list_is_reported() -> void:
	var content := _content_with([null] as Array[BossLootTable])

	_assert_single_problem(content.validate(), "boss_loot_tables[0]")


func test_a_table_is_found_by_its_boss_id_and_an_unknown_id_gives_null() -> void:
	var warlock_table := _table("warlock")
	var content := _content_with(
		[warlock_table, _table("other", "gear_head")] as Array[BossLootTable]
	)

	assert_same(content.get_boss_loot_table("warlock"), warlock_table)
	assert_null(content.get_boss_loot_table("no_such_boss"))


func test_content_without_any_boss_is_valid() -> void:
	var content := _content_with([] as Array[BossLootTable])

	assert_eq(content.validate(), [] as Array[String])
