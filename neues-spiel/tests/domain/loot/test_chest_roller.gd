extends GutTest

# PRD_Beute_Fortschrittskette 8.1 und 8.2: Ob ein Elite eine Truhe hinterlässt (Chance, höchstens 3
# je Lauf), welche Stufe sie hat (Gewichte 70/25/5, je Stufe über 1 wandert 1 Gewicht von Bronze zu
# Gold, Gold sicher nach 25 Truhen ohne Gold) und was darin ist (alle Tabellen ihrer Stufe, gleiche
# Items zusammengefasst). Alles wird beim Erscheinen gewürfelt. Die Truhe des Schatz-Goblins ist
# Silber oder mit 15 % Gold und zählt für den Pech-Ausgleich mit.

var _config: ChestConfig
var _pity: PityState


func before_each() -> void:
	_config = ChestConfig.new()
	_pity = PityState.create(LootFixture.rules([LootFixture.rule("chest_gold", 25)]))


func test_the_weights_shift_from_bronze_to_gold_with_the_tier() -> void:
	assert_eq(ChestRoller.get_tier_weights(_config, 1), PackedFloat64Array([70.0, 25.0, 5.0]))
	assert_eq(ChestRoller.get_tier_weights(_config, 4), PackedFloat64Array([67.0, 25.0, 8.0]))


func test_bronze_never_goes_below_zero() -> void:
	assert_eq(ChestRoller.get_tier_weights(_config, 200), PackedFloat64Array([0.0, 25.0, 75.0]))


func test_the_tiers_follow_their_weights() -> void:
	var rng := LootFixture.seeded(7)
	var never_due := PityState.create(LootFixture.rules([LootFixture.rule("chest_gold", 1000000)]))
	var counts: Array[int] = [0, 0, 0]
	for attempt in 20000:
		counts[ChestRoller.roll_elite_tier(_config, 1, never_due, rng)] += 1

	assert_almost_eq(counts[ChestTier.Tier.BRONZE] / 20000.0, 0.70, 0.015)
	assert_almost_eq(counts[ChestTier.Tier.SILVER] / 20000.0, 0.25, 0.015)
	assert_almost_eq(counts[ChestTier.Tier.GOLD] / 20000.0, 0.05, 0.01)


func test_after_25_chests_without_gold_the_next_is_gold() -> void:
	_config.weight_gold = 0.0
	var rng := LootFixture.seeded(1)
	for attempt in 25:
		assert_ne(ChestRoller.roll_elite_tier(_config, 1, _pity, rng), ChestTier.Tier.GOLD)

	assert_eq(ChestRoller.roll_elite_tier(_config, 1, _pity, rng), ChestTier.Tier.GOLD)
	assert_eq(_pity.get_misses("chest_gold"), 0, "Gold setzt zurück")


func test_an_elite_drops_a_chest_with_its_chance_and_at_most_three_per_run() -> void:
	_config.elite_chest_chance = 1.0
	var rng := LootFixture.seeded(3)

	assert_true(ChestRoller.rolls_elite_chest(_config, 0, rng))
	assert_true(ChestRoller.rolls_elite_chest(_config, 2, rng))
	assert_false(ChestRoller.rolls_elite_chest(_config, 3, rng))


func test_the_chance_holds_over_many_elites() -> void:
	var rng := LootFixture.seeded(11)
	var drops := 0
	for elite in 20000:
		if ChestRoller.rolls_elite_chest(_config, 0, rng):
			drops += 1

	assert_almost_eq(drops / 20000.0, 0.04, 0.005)


func test_switched_off_no_elite_drops_a_chest() -> void:
	_config.enabled = false
	_config.elite_chest_chance = 1.0

	assert_false(ChestRoller.rolls_elite_chest(_config, 0, LootFixture.seeded(1)))


func test_the_goblin_chest_is_silver_or_gold_and_counts_for_the_pity() -> void:
	_config.goblin_gold_chance = 0.0
	var rng := LootFixture.seeded(5)

	assert_eq(ChestRoller.roll_goblin_tier(_config, _pity, rng), ChestTier.Tier.SILVER)
	assert_eq(_pity.get_misses("chest_gold"), 1)
	_config.goblin_gold_chance = 1.0
	assert_eq(ChestRoller.roll_goblin_tier(_config, _pity, rng), ChestTier.Tier.GOLD)
	assert_eq(_pity.get_misses("chest_gold"), 0)


func test_the_contents_roll_every_table_of_the_tier_and_merge_items() -> void:
	var tables: Array[LootTableDef] = [
		LootFixture.table([LootFixture.entry("ingot_copper", 100.0, 3, 3)]),
		LootFixture.table([LootFixture.entry("ingot_copper", 100.0, 2, 2)]),
		LootFixture.table([LootFixture.entry("glow_coal", 100.0, 1, 1)]),
	]

	var contents := ChestRoller.roll_contents(tables, 1, 1.0, _pity, LootFixture.seeded(2))

	var quantities: Dictionary[String, int] = {}
	for rolled_drop in contents:
		quantities[rolled_drop.item_id] = rolled_drop.quantity
	assert_eq(quantities, {"ingot_copper": 5, "glow_coal": 1} as Dictionary[String, int])


func test_a_fixed_seed_gives_the_same_chest() -> void:
	var tables: Array[LootTableDef] = [
		LootFixture.table([LootFixture.entry("ingot_copper", 100.0, 3, 6)])
	]
	var first := ChestRoller.roll_contents(tables, 1, 1.0, _pity, LootFixture.seeded(9))
	var second := ChestRoller.roll_contents(tables, 1, 1.0, _pity, LootFixture.seeded(9))

	assert_eq(first[0].quantity, second[0].quantity)
