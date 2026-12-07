extends GutTest

# PRD_Beute_Fortschrittskette 4.2 und 16 ("LootRoller"): garantiert, unabhängig, Auswahl,
# Zusammenfassen, fester Seed, `pick_count` größer als die Gruppe. Erwartete Werte von Hand: 0 %
# fällt nie, 100 % immer, Mengen bleiben in ihren Grenzen; Verteilungen laufen mit einem Seed über
# viele Würfe und liegen im Toleranzband. Stufen, Mengen-Faktor und Pech-Ausgleich:
# `test_loot_roller_tiers_and_pity.gd`.

const ROLLS: int = 4000


func _roll(loot_table: LootTableDef, rng: RandomNumberGenerator) -> Array[RolledItemDrop]:
	return LootRoller.roll(loot_table, 1, 1.0, LootFixture.no_pity(), rng)


func test_an_empty_table_gives_nothing_and_uses_no_roll() -> void:
	var rng := LootFixture.seeded(1)
	var twin := LootFixture.seeded(1)

	var drops := _roll(LootFixture.table(), rng)

	assert_eq(drops.size(), 0)
	assert_eq(rng.randf(), twin.randf(), "kein Wurf verbraucht")


func test_a_guaranteed_entry_always_drops_within_its_quantity_range() -> void:
	var loot_table := LootFixture.table([LootFixture.entry("ingot", 0.0, 3, 6)])
	var rng := LootFixture.seeded(2)
	var seen: Dictionary[int, bool] = {}
	for attempt in 300:
		var quantity := LootFixture.quantity_of(_roll(loot_table, rng), "ingot")
		assert_between(quantity, 3, 6, "Wurf %d" % attempt)
		seen[quantity] = true
	assert_eq(seen.size(), 4, "3, 4, 5 und 6 kommen alle vor")


func test_an_independent_entry_with_100_percent_always_drops_and_with_0_never() -> void:
	var loot_table := LootFixture.table(
		[], [LootFixture.entry("ore", 100.0), LootFixture.entry("ember", 0.0)]
	)
	var rng := LootFixture.seeded(3)
	for attempt in 200:
		var drops := _roll(loot_table, rng)
		assert_eq(LootFixture.item_ids_of(drops), ["ore"] as Array[String], "Wurf %d" % attempt)


func test_an_independent_entry_drops_about_as_often_as_its_chance() -> void:
	var loot_table := LootFixture.table([], [LootFixture.entry("ore", 25.0)])
	var rng := LootFixture.seeded(4)
	var hits := 0
	for attempt in ROLLS:
		hits += 1 if not _roll(loot_table, rng).is_empty() else 0
	assert_between(float(hits) / ROLLS, 0.22, 0.28)


func test_an_independent_entry_always_uses_two_rolls() -> void:
	for chance: float in [0.0, 100.0]:
		var rng := LootFixture.seeded(5)
		var twin := LootFixture.seeded(5)
		_roll(LootFixture.table([], [LootFixture.entry("ore", chance)]), rng)
		twin.randf()
		twin.randf()
		assert_eq(rng.randf(), twin.randf(), "Chance %s: Chance und Menge" % chance)


func test_a_guaranteed_entry_uses_one_roll() -> void:
	var rng := LootFixture.seeded(6)
	var twin := LootFixture.seeded(6)
	_roll(LootFixture.table([LootFixture.entry("ingot", 0.0, 1, 3)]), rng)
	twin.randf()
	assert_eq(rng.randf(), twin.randf(), "nur die Menge")


func test_the_weighted_group_picks_pick_count_different_entries() -> void:
	var weighted: Array[LootEntryDef] = [
		LootFixture.weighted_entry("ember", 1.0),
		LootFixture.weighted_entry("essence", 1.0),
		LootFixture.weighted_entry("bone", 1.0),
	]
	var rng := LootFixture.seeded(7)
	for attempt in 200:
		var drops := _roll(LootFixture.table([], [], weighted, 2), rng)
		assert_eq(drops.size(), 2, "Wurf %d" % attempt)
		assert_ne(drops[0].item_id, drops[1].item_id, "ohne Zurücklegen")


func test_a_pick_count_larger_than_the_group_picks_every_entry() -> void:
	var weighted: Array[LootEntryDef] = [
		LootFixture.weighted_entry("ember", 1.0), LootFixture.weighted_entry("bone", 3.0)
	]

	var drops := _roll(LootFixture.table([], [], weighted, 5), LootFixture.seeded(8))

	assert_eq(drops.size(), 2)
	assert_true(LootFixture.item_ids_of(drops).has("ember"))
	assert_true(LootFixture.item_ids_of(drops).has("bone"))


func test_an_entry_with_weight_0_is_never_picked() -> void:
	var weighted: Array[LootEntryDef] = [
		LootFixture.weighted_entry("ember", 0.0), LootFixture.weighted_entry("bone", 1.0)
	]
	var rng := LootFixture.seeded(9)
	for attempt in 100:
		var drops := _roll(LootFixture.table([], [], weighted, 2), rng)
		assert_eq(LootFixture.item_ids_of(drops), ["bone"] as Array[String], "Wurf %d" % attempt)


func test_the_weights_set_how_often_an_entry_is_picked() -> void:
	# Goblin-Truhe (PRD 7.4): Silber 85, Gold 15 -> Gold in etwa 15 % der Züge.
	var weighted: Array[LootEntryDef] = [
		LootFixture.weighted_entry("chest_silver", 85.0),
		LootFixture.weighted_entry("chest_gold", 15.0),
	]
	var loot_table := LootFixture.table([], [], weighted, 1)
	var rng := LootFixture.seeded(10)
	var gold := 0
	for attempt in ROLLS:
		gold += LootFixture.quantity_of(_roll(loot_table, rng), "chest_gold")
	assert_between(float(gold) / ROLLS, 0.13, 0.17)


func test_the_same_item_from_several_groups_is_merged_in_order_of_first_appearance() -> void:
	var loot_table := LootFixture.table(
		[LootFixture.entry("ember", 0.0, 1, 1), LootFixture.entry("ore", 0.0, 2, 2)],
		[LootFixture.entry("ore", 100.0, 3, 3)],
		[LootFixture.weighted_entry("ember", 1.0)],
		1
	)

	var drops := _roll(loot_table, LootFixture.seeded(11))

	assert_eq(LootFixture.item_ids_of(drops), ["ember", "ore"] as Array[String])
	assert_eq(drops[0].quantity, 2, "Glut: 1 garantiert + 1 aus der Auswahl")
	assert_eq(drops[1].quantity, 5, "Erz: 2 garantiert + 3 unabhängig")


func test_the_same_seed_gives_the_same_loot() -> void:
	var loot_table := LootFixture.table(
		[LootFixture.entry("ingot", 0.0, 3, 6)],
		[LootFixture.entry("ore", 50.0, 1, 4)],
		[LootFixture.weighted_entry("ember", 1.0), LootFixture.weighted_entry("bone", 1.0)],
		1
	)
	for seed_value in 20:
		var first := _roll(loot_table, LootFixture.seeded(seed_value))
		var second := _roll(loot_table, LootFixture.seeded(seed_value))
		assert_eq(LootFixture.item_ids_of(first), LootFixture.item_ids_of(second))
		for index in first.size():
			assert_eq(first[index].quantity, second[index].quantity, "Seed %d" % seed_value)


func test_pick_weighted_index_maps_the_roll_to_the_weight_ranges() -> void:
	# Gewichte 1 und 3: Bereich 0 bis 0,25 ist der erste, ab 0,25 der zweite; 1,0 der letzte.
	var weights := PackedFloat64Array([1.0, 3.0])
	assert_eq(LootRoller.pick_weighted_index(weights, 0.0), 0)
	assert_eq(LootRoller.pick_weighted_index(weights, 0.24), 0)
	assert_eq(LootRoller.pick_weighted_index(weights, 0.25), 1)
	assert_eq(LootRoller.pick_weighted_index(weights, 0.99), 1)
	assert_eq(LootRoller.pick_weighted_index(weights, 1.0), 1)


# Item-Umbau Teil 2, Etappe 1: `weighted_chance_percent` (Elite-Essenz: 10 %, dann eine von zwei).


func _weighted_table(chance_percent: float) -> LootTableDef:
	var loot_table := LootFixture.table(
		[], [], [LootFixture.weighted_entry("a", 1.0), LootFixture.weighted_entry("b", 1.0)], 1
	)
	loot_table.weighted_chance_percent = chance_percent
	return loot_table


func test_a_weighted_chance_of_100_uses_no_extra_roll() -> void:
	var rng := LootFixture.seeded(41)
	var twin := LootFixture.seeded(41)

	_roll(_weighted_table(100.0), rng)
	twin.randf()
	twin.randf()

	assert_eq(rng.randf(), twin.randf(), "Zug und Menge, kein Wurf für die Chance")


func test_a_weighted_chance_of_0_never_draws_and_uses_one_roll() -> void:
	var rng := LootFixture.seeded(42)
	var twin := LootFixture.seeded(42)

	assert_eq(_roll(_weighted_table(0.0), rng).size(), 0)
	twin.randf()
	assert_eq(rng.randf(), twin.randf(), "genau ein Wurf für die Chance")


func test_a_weighted_chance_of_10_draws_about_every_tenth_time() -> void:
	var loot_table := _weighted_table(10.0)
	var rng := LootFixture.seeded(43)
	var hits := 0
	for attempt in ROLLS:
		hits += _roll(loot_table, rng).size()
	assert_between(float(hits) / ROLLS, 0.085, 0.115)
