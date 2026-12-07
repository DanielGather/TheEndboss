extends GutTest

# PRD_Beute_Fortschrittskette 4.1: Eine Beute-Tabelle hat drei Gruppen (garantiert, unabhängig,
# Auswahl mit `pick_count` Zügen) und prüft ihre Einträge mit Gruppe und Index.


func test_an_empty_table_is_valid() -> void:
	assert_eq(LootTableDef.new().validate(), [] as Array[String])


func test_problems_of_an_entry_carry_its_group_and_index() -> void:
	var loot_table := LootFixture.table(
		[LootFixture.entry("ingot")], [LootFixture.entry("ore"), LootFixture.entry("")]
	)

	assert_eq(loot_table.validate(), ["independent[1]: item_id fehlt."] as Array[String])


func test_a_missing_entry_is_a_problem() -> void:
	var loot_table := LootFixture.table([], [], [null] as Array[LootEntryDef], 1)

	assert_eq(loot_table.validate(), ["weighted[0]: fehlt."] as Array[String])


func test_a_negative_pick_count_is_a_problem() -> void:
	var loot_table := LootFixture.table([], [], [LootFixture.weighted_entry("bone", 1.0)], -1)

	assert_eq(
		loot_table.validate(), ["pick_count muss mindestens 0 sein (ist -1)."] as Array[String]
	)


func test_a_pity_key_works_only_for_independent_entries() -> void:
	var guaranteed := LootFixture.entry("ingot")
	guaranteed.pity_key = "chest_gold"
	var independent := LootFixture.entry("ore", 3.0)
	independent.pity_key = "crypt_iron_elite"
	var weighted := LootFixture.weighted_entry("bone", 1.0)
	weighted.pity_key = "chest_gold"

	var problems := LootFixture.table([guaranteed], [independent], [weighted], 1).validate()

	assert_eq(
		problems,
		(
			[
				"guaranteed[0]: pity_key wirkt nur bei unabhängigen Einträgen.",
				"weighted[0]: pity_key wirkt nur bei unabhängigen Einträgen.",
			]
			as Array[String]
		)
	)


# Item-Umbau Teil 2, Etappe 1: Die Auswahl zieht nur mit `weighted_chance_percent` (Elite-Essenz
# 10 %); 100 heißt wie bisher immer.


func test_the_weighted_group_draws_always_by_default() -> void:
	assert_eq(LootTableDef.new().weighted_chance_percent, 100.0)


func test_a_weighted_chance_outside_0_to_100_is_a_problem() -> void:
	for chance: float in [-1.0, 100.5]:
		var loot_table := LootFixture.table([], [], [LootFixture.weighted_entry("bone", 1.0)], 1)
		loot_table.weighted_chance_percent = chance

		assert_string_contains(" ".join(loot_table.validate()), "weighted_chance_percent")
