extends GutTest

# Portiert aus bossLoot.test.ts (TheIdle) die Ablehnungsfälle von "validateBossLootTables", die nur
# eine Tabelle betreffen (Regel 4/8: jede Resource prüft sich selbst):
# - "rejects a drop id used twice" (innerhalb einer Tabelle; über Tabellen hinweg bei `GameContent`)
# - "rejects a negative dropChance"
# - "rejects a dropChance that is not a number"
# - "rejects an offeredItemCount below 1"
# - "rejects a table that cannot fill its offer"
# Was die Item-Liste oder mehrere Tabellen braucht ("rejects a duplicate bossId", "jedes Boss-Item
# steht in ITEM_DEFS und hat Stat-Werte") und "accepts the real config as shipped" stehen bei
# `GameContent`, siehe test_game_content_boss_loot_references.gd.
# Nicht portiert: "rejects a legacy id used by two items" und "rejects a legacy id that is also a
# current item id" (`legacyIds` entfallen, Regel 11: keine alten Spielstände).
# Dazu aus dem Block "Boss-Loot-Items im restlichen Spiel": "jede Beutetabelle hat einen Pool von 6
# bis 12 Items". Zusätze: die Werte gegen warlock.loot.ts, leere Pflichtfelder, Hilfsfunktionen.

const CONFIG_DIRECTORY: String = "res://src/config"
const WARLOCK_LOOT_PATH: String = "res://src/config/boss_loot/warlock_loot.tres"

# Erwartung aus WARLOCK_LOOT (boss-loot/warlock.loot.ts) in der Reihenfolge der Referenz.
const EXPECTED_WARLOCK_DROP_CHANCES: Array[Array] = [
	["warlock_helm", 11.0],
	["warlock_chestplate", 7.0],
	["warlock_trousers", 15.0],
	["warlock_gloves", 17.0],
	["warlock_claws", 8.0],
	["warlock_boots", 20.0],
	["warlock_treads", 16.0],
	["warlock_pauldrons", 4.0],
	["warlock_necklace", 1.0],
	["warlock_ring", 1.0],
	# Neu (PRD Stäbe/Runen/Passivbaum 4.3): der Stab des Hexers, Gewicht 6.
	["warlock_staff", 6.0],
]


func _drop(item_id: String, drop_chance: float) -> BossLootDrop:
	var drop := BossLootDrop.new()
	drop.item_id = item_id
	drop.drop_chance = drop_chance
	return drop


func _table(drops: Array[BossLootDrop], offered_item_count: int = 2) -> BossLootTable:
	var loot_table := BossLootTable.new()
	loot_table.boss_id = "test_boss"
	loot_table.offered_item_count = offered_item_count
	loot_table.drops = drops
	return loot_table


func _assert_single_problem(problems: Array[String], expected_text: String) -> void:
	assert_eq(problems.size(), 1, "Probleme: %s" % [problems])
	if problems.size() == 1:
		assert_string_contains(problems[0], expected_text)


# Die echte Config


func test_all_boss_loot_files_are_valid() -> void:
	var loot_tables := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, BossLootTable)

	assert_gt(
		loot_tables.size(), 0, "Keine BossLootTable-.tres unter %s gefunden" % CONFIG_DIRECTORY
	)
	for loot_table in loot_tables:
		assert_eq(
			(loot_table as BossLootTable).validate(), [] as Array[String], loot_table.resource_path
		)


func test_each_loot_table_offers_from_a_pool_of_6_to_12_items() -> void:
	# Referenz: "jede Beutetabelle hat einen Pool von 6 bis 12 Items".
	for loot_table in ResourceScan.load_all_of_class(CONFIG_DIRECTORY, BossLootTable):
		var drop_count := (loot_table as BossLootTable).drops.size()
		assert_gte(drop_count, 6, loot_table.resource_path)
		assert_lte(drop_count, 12, loot_table.resource_path)


func test_the_warlock_table_has_the_values_of_the_reference_project() -> void:
	var loot_table := load(WARLOCK_LOOT_PATH) as BossLootTable
	assert_not_null(loot_table, "%s lässt sich nicht als BossLootTable laden" % WARLOCK_LOOT_PATH)
	if loot_table == null:
		return

	assert_eq(loot_table.boss_id, "warlock")
	assert_eq(loot_table.offered_item_count, 2)
	assert_eq(loot_table.drops.size(), EXPECTED_WARLOCK_DROP_CHANCES.size())
	for drop_index in mini(loot_table.drops.size(), EXPECTED_WARLOCK_DROP_CHANCES.size()):
		var expected_drop := EXPECTED_WARLOCK_DROP_CHANCES[drop_index]
		assert_eq(loot_table.drops[drop_index].item_id, expected_drop[0], "Platz %d" % drop_index)
		assert_eq(loot_table.drops[drop_index].drop_chance, expected_drop[1], expected_drop[0])


# bossLoot.test.ts: validateBossLootTables


func test_a_drop_id_used_twice_is_rejected() -> void:
	var loot_table := _table([_drop("a", 1.0), _drop("a", 1.0)])

	_assert_single_problem(loot_table.validate(), '"a"')


func test_a_negative_drop_chance_is_rejected() -> void:
	var loot_table := _table([_drop("a", -1.0), _drop("b", 1.0)])

	var problems := loot_table.validate()

	assert_string_contains(problems[0], "drop_chance")
	assert_string_contains(problems[0], "a")


func test_a_drop_chance_that_is_not_a_number_is_rejected() -> void:
	var loot_table := _table([_drop("a", NAN), _drop("b", 1.0)])

	var problems := loot_table.validate()

	assert_string_contains(problems[0], "drop_chance")


func test_an_offered_item_count_below_1_is_rejected() -> void:
	var loot_table := _table([_drop("a", 1.0), _drop("b", 1.0)], 0)

	_assert_single_problem(loot_table.validate(), "offered_item_count")


func test_a_table_that_cannot_fill_its_offer_is_rejected() -> void:
	var loot_table := _table([_drop("a", 1.0), _drop("never", 0.0)])

	_assert_single_problem(loot_table.validate(), "nur 1")


# Zusätze: Fälle ohne TS-Vorlage


func test_a_valid_table_has_no_problems() -> void:
	var loot_table := _table([_drop("a", 10.0), _drop("b", 30.0), _drop("c", 60.0)])

	assert_eq(loot_table.validate(), [] as Array[String])


func test_a_drop_with_a_chance_of_0_is_valid_it_just_never_drops() -> void:
	var loot_table := _table([_drop("a", 1.0), _drop("b", 1.0), _drop("never", 0.0)])

	assert_eq(loot_table.validate(), [] as Array[String])


func test_a_blank_boss_id_is_rejected() -> void:
	var loot_table := _table([_drop("a", 1.0), _drop("b", 1.0)])
	loot_table.boss_id = ""

	_assert_single_problem(loot_table.validate(), "boss_id")


func test_a_drop_without_an_item_id_is_rejected() -> void:
	var loot_table := _table([_drop("", 1.0), _drop("b", 1.0)])

	_assert_single_problem(loot_table.validate(), "item_id")


func test_an_empty_slot_in_the_drop_list_is_reported() -> void:
	var loot_table := _table([_drop("a", 1.0), _drop("b", 1.0)])
	loot_table.drops.append(null)

	_assert_single_problem(loot_table.validate(), "drops[2]")


func test_the_default_table_is_incomplete_and_names_what_is_missing() -> void:
	var problems := BossLootTable.new().validate()

	assert_gt(problems.size(), 0)
	assert_string_contains(problems[0], "boss_id")


func test_the_droppable_drops_leave_out_the_ones_with_a_chance_of_0() -> void:
	var loot_table := _table([_drop("a", 1.0), _drop("never", 0.0), _drop("b", 2.5)])

	var droppable_ids: Array[String] = []
	for droppable_drop in loot_table.get_droppable_drops():
		droppable_ids.append(droppable_drop.item_id)

	assert_eq(droppable_ids, ["a", "b"] as Array[String])


func test_a_table_knows_which_items_it_contains_even_with_a_chance_of_0() -> void:
	var loot_table := _table([_drop("a", 1.0), _drop("never", 0.0)])

	assert_true(loot_table.has_drop("a"))
	assert_true(loot_table.has_drop("never"))
	assert_false(loot_table.has_drop("other"))
