extends GutTest

# Portiert aus bossLoot.test.ts (TheIdle), "rollBossLootOffer", 8 Tests, in der Reihenfolge der
# Referenz. Die Ablehnungsfälle von "validateBossLootTables" und die Tests zum restlichen Spiel
# stehen bei der Config (test_boss_loot_table.gd, test_game_content_boss_loot_references.gd).
#
# Unterschiede zur Referenz: Die Zufallsquelle ist ein `RandomNumberGenerator` mit festem Seed statt
# `randomSequence(...)`/`Math.random`. Eine Zufallszahl lässt sich dort nicht vorgeben, deshalb:
# - Die Grenzfälle ("0.10 liegt schon in b") prüft `pick_weighted_index` mit der Zahl direkt.
# - Die Zugfolgen ("0.05, dann 0.99") nutzen Seeds, deren erste Würfe (vorher mit einem
#   Einmal-Skript abgelesen) in die gewünschten Gewichtsbereiche fallen. Das erwartete Ergebnis ist
#   von Hand aus den Gewichten gerechnet:
#     Tabelle a(10) / b(30) / c(60), Summe 100.
#     Seed 13: 0,062 -> a (6,2 < 10); dann b(30)/c(60), Summe 90: 0,358 * 90 = 32,2 -> c.
#     Seed 54: 0,174 -> b (10 <= 17,4 < 40); dann a(10)/c(60), Summe 70: 0,107 * 70 = 7,5 -> a.
#     Seed  9: 0,896 -> c (ab 40); dann a(10)/b(30), Summe 40: 0,085 * 40 = 3,4 -> a.
#     Seed  2: 0,703 -> c; dann a(10)/b(30), Summe 40: 0,519 * 40 = 20,8 -> b.

var _table: BossLootTable


func before_each() -> void:
	_table = BossLootFixture.table(
		(
			[
				BossLootFixture.drop("a", 10.0),
				BossLootFixture.drop("b", 30.0),
				BossLootFixture.drop("c", 60.0)
			]
			as Array[BossLootDrop]
		)
	)


func _roll(loot_table: BossLootTable, seed_value: int) -> Array[String]:
	return BossLoot.roll_boss_loot_offer(loot_table, BossLootFixture.seeded_rng(seed_value))


func test_it_draws_by_weight_a_small_roll_hits_the_first_item_a_large_one_the_last() -> void:
	# Seed 13: erster Wurf 0,062 -> a, danach (b/c) 0,358 -> c.
	assert_eq(_roll(_table, 13), ["a", "c"] as Array[String])


func test_it_hits_the_weight_boundaries_exactly() -> void:
	var drops := _table.drops
	assert_eq(BossLoot.pick_weighted_index(drops, 0.0), 0)
	assert_eq(BossLoot.pick_weighted_index(drops, 0.05), 0)
	assert_eq(BossLoot.pick_weighted_index(drops, 0.1), 1, "0,10 liegt schon in b")
	assert_eq(BossLoot.pick_weighted_index(drops, 0.39), 1)
	assert_eq(BossLoot.pick_weighted_index(drops, 0.4), 2, "0,40 liegt schon in c")
	assert_eq(BossLoot.pick_weighted_index(drops, 0.99), 2)
	# Die Referenz prüft die Folge "0,10 dann 0" und "0,40 dann 0": das erste Item wird nicht mehr
	# angeboten, der zweite Wurf trifft dann a. Mit festem Seed:
	assert_eq(_roll(_table, 54), ["b", "a"] as Array[String])
	assert_eq(_roll(_table, 9), ["c", "a"] as Array[String])


func test_it_never_offers_the_same_item_twice() -> void:
	var rng := BossLootFixture.seeded_rng(1)

	for attempt in 200:
		var offered_item_ids := BossLoot.roll_boss_loot_offer(_table, rng)

		var distinct_ids: Dictionary[String, bool] = {}
		for offered_item_id in offered_item_ids:
			distinct_ids[offered_item_id] = true
		assert_eq(distinct_ids.size(), offered_item_ids.size(), "Versuch %d" % attempt)


func test_it_offers_exactly_offered_item_count_items() -> void:
	var rng := BossLootFixture.seeded_rng(1)

	assert_eq(BossLoot.roll_boss_loot_offer(_table, rng).size(), 2)
	assert_eq(BossLoot.roll_boss_loot_offer(BossLootFixture.table(_table.drops, 3), rng).size(), 3)


func test_it_never_draws_an_item_with_a_drop_chance_of_0() -> void:
	var with_never_drop := BossLootFixture.table(
		(
			[
				BossLootFixture.drop("a", 1.0),
				BossLootFixture.drop("never", 0.0),
				BossLootFixture.drop("b", 1.0)
			]
			as Array[BossLootDrop]
		)
	)
	var rng := BossLootFixture.seeded_rng(1)

	for attempt in 200:
		assert_does_not_have(
			BossLoot.roll_boss_loot_offer(with_never_drop, rng), "never", "Versuch %d" % attempt
		)


func test_it_offers_all_possible_items_when_there_are_fewer_than_wanted() -> void:
	var too_few_drops := BossLootFixture.table(
		[BossLootFixture.drop("a", 1.0), BossLootFixture.drop("never", 0.0)] as Array[BossLootDrop]
	)

	assert_eq(_roll(too_few_drops, 1), ["a"] as Array[String])


func test_it_does_not_change_the_loot_table() -> void:
	_roll(_table, 1)

	assert_eq(_table.drops.size(), 3)
	assert_eq(_table.drops[0].item_id, "a")
	assert_eq(_table.drops[1].item_id, "b")
	assert_eq(_table.drops[2].item_id, "c")
	assert_eq(_table.drops[0].drop_chance, 10.0)
	assert_eq(_table.drops[1].drop_chance, 30.0)
	assert_eq(_table.drops[2].drop_chance, 60.0)
	assert_eq(_table.offered_item_count, 2)


func test_it_reflects_the_ratio_of_the_weights_over_many_draws() -> void:
	var single_pick := BossLootFixture.table(
		(
			[BossLootFixture.drop("rare", 10.0), BossLootFixture.drop("common", 90.0)]
			as Array[BossLootDrop]
		),
		1
	)
	var rng := BossLootFixture.seeded_rng(1)

	var rare_count := 0
	for draw in 5000:
		if BossLoot.roll_boss_loot_offer(single_pick, rng)[0] == "rare":
			rare_count += 1

	assert_gt(float(rare_count) / 5000.0, 0.07)
	assert_lt(float(rare_count) / 5000.0, 0.13)


# Zusätze: Fälle ohne TS-Vorlage


func test_the_same_seed_gives_the_same_offer() -> void:
	assert_eq(_roll(_table, 77), _roll(_table, 77))


func test_a_second_pick_after_a_large_first_roll_can_still_reach_the_lighter_items() -> void:
	# Seed 2: 0,703 -> c; danach a(10)/b(30), Summe 40: 0,519 * 40 = 20,8 -> b.
	assert_eq(_roll(_table, 2), ["c", "b"] as Array[String])


func test_the_top_edge_of_the_roll_falls_back_to_the_last_item() -> void:
	# randf() liefert auch 1,0; die Referenz fängt das mit "drops.length - 1" ab.
	assert_eq(BossLoot.pick_weighted_index(_table.drops, 1.0), 2)


func test_an_offer_uses_one_roll_per_picked_item() -> void:
	var rng := BossLootFixture.seeded_rng(5)
	var twin := BossLootFixture.seeded_rng(5)

	BossLoot.roll_boss_loot_offer(_table, rng)
	twin.randf()
	twin.randf()

	assert_eq(rng.randf(), twin.randf(), "genau zwei Würfe für zwei Items")


func test_the_real_warlock_table_offers_two_different_items_it_contains() -> void:
	var content := load("res://src/config/game_content.tres") as GameContent
	var warlock_table := content.get_boss_loot_table("warlock")
	var rng := BossLootFixture.seeded_rng(1)

	for attempt in 50:
		var offered_item_ids := BossLoot.roll_boss_loot_offer(warlock_table, rng)

		assert_eq(offered_item_ids.size(), 2)
		assert_ne(offered_item_ids[0], offered_item_ids[1])
		for offered_item_id in offered_item_ids:
			assert_true(warlock_table.has_drop(offered_item_id), offered_item_id)


func test_a_boss_tier_offers_more_items_but_never_more_than_there_are() -> void:
	# PRD Balancing-Leiter 7.3: Karten mehr je Stufe, ohne Zurücklegen.
	_table.offered_item_count = 1
	var rng := BossLootFixture.seeded_rng(13)

	assert_eq(BossLoot.roll_boss_loot_offer(_table, rng, 1).size(), 2)
	assert_eq(BossLoot.roll_boss_loot_offer(_table, rng, 5).size(), 3, "nur drei Items")
