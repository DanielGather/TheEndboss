extends GutTest

# PRD_Beute_Fortschrittskette 4.2 und 10: Ein Ergebnis ist selten (`is_rare`), wenn es aus einem
# unabhängigen Eintrag mit einer Chance unter der Schwelle (`LootFeedbackConfig.rare_threshold`)
# oder mit Pech-Ausgleich stammt. Sichere Einträge und die Auswahl sind nie selten. Ohne Schwelle
# (0) zählt nur der Pech-Ausgleich. Kommt dasselbe Item auch selten, ist das Ergebnis selten.


func _roll(table: LootTableDef, threshold_percent: float = 0.0) -> Array[RolledItemDrop]:
	var pity := PityState.create(LootFixture.rules([LootFixture.rule("key", 0)]))
	return LootRoller.roll(table, 1, 1.0, pity, LootFixture.seeded(3), threshold_percent)


func _rare_ids(rolled: Array[RolledItemDrop]) -> Array[String]:
	var ids: Array[String] = []
	for rolled_drop in rolled:
		if rolled_drop.is_rare:
			ids.append(rolled_drop.item_id)
	return ids


func test_an_independent_entry_below_the_threshold_is_rare() -> void:
	var table := LootFixture.table([], [LootFixture.entry("raw_ore_iron", 100.0)])

	assert_eq(_rare_ids(_roll(table, 100.5)), ["raw_ore_iron"] as Array[String])
	assert_eq(_rare_ids(_roll(table, 100.0)), [] as Array[String], "nicht darunter")


func test_an_entry_with_pity_is_always_rare() -> void:
	var iron := LootFixture.entry("raw_ore_iron", 100.0)
	iron.pity_key = "key"

	assert_eq(_rare_ids(_roll(LootFixture.table([], [iron]))), ["raw_ore_iron"] as Array[String])


func test_guaranteed_and_weighted_entries_are_never_rare() -> void:
	var table := LootFixture.table(
		[LootFixture.entry("ingot_copper", 0.0)],
		[],
		[LootFixture.weighted_entry("glow_coal", 1.0)],
		1
	)

	assert_eq(_rare_ids(_roll(table, 100.0)), [] as Array[String])


func test_the_same_item_from_a_rare_entry_makes_the_result_rare() -> void:
	var table := LootFixture.table(
		[LootFixture.entry("raw_ore_iron", 0.0, 2, 2)], [LootFixture.entry("raw_ore_iron", 100.0)]
	)

	var rolled := _roll(table, 100.5)

	assert_eq(rolled.size(), 1)
	assert_eq([rolled[0].quantity, rolled[0].is_rare], [3, true])


func test_the_contents_of_a_chest_keep_the_rarity() -> void:
	var tables: Array[LootTableDef] = [
		LootFixture.table([LootFixture.entry("ingot_copper", 0.0)]),
		LootFixture.table([], [LootFixture.entry("raw_ore_iron", 100.0)]),
	]
	var pity := PityState.create(LootFixture.rules([]))

	var contents := ChestRoller.roll_contents(tables, 1, 1.0, pity, LootFixture.seeded(1), 100.5)

	assert_eq(_rare_ids(contents), ["raw_ore_iron"] as Array[String])
