extends GutTest

# PRD_Beute_Fortschrittskette 4.2, 5 und 16: `min_tier`/`max_tier`, Mengen-Faktor und
# Pech-Ausgleich beim Würfeln einer Tabelle. Entscheidung von Daniel (20.11.2026): Die Stufe erhöht
# in den neuen Tabellen keine Chance (anders als der Zuschlag bei den Gegner-Drops), die Menge
# wächst nur mit `loot_multiplier` der Modifikatoren, wie bei `EnemyDrops`.

const ROLLS: int = 4000
const IRON_KEY: String = "crypt_iron_elite"

var _pity: PityState


func before_each() -> void:
	_pity = PityState.create(LootFixture.rules([LootFixture.rule(IRON_KEY, 3)]))


func _iron_entry(chance_percent: float) -> LootEntryDef:
	var iron := LootFixture.entry("iron", chance_percent)
	iron.pity_key = IRON_KEY
	return iron


func test_entries_outside_their_tiers_drop_nothing_and_use_no_roll() -> void:
	var from_three := LootFixture.entry("iron", 100.0)
	from_three.min_tier = 3
	var up_to_two := LootFixture.entry("ember", 0.0)
	up_to_two.max_tier = 2
	var loot_table := LootFixture.table([up_to_two], [from_three])
	var rng := LootFixture.seeded(1)
	var twin := LootFixture.seeded(1)
	twin.randf()  # nur die Menge des garantierten Eintrags (Stufe 1)

	var on_tier_one := LootRoller.roll(loot_table, 1, 1.0, _pity, rng)

	assert_eq(LootFixture.item_ids_of(on_tier_one), ["ember"] as Array[String])
	assert_eq(rng.randf(), twin.randf(), "Eisen ab Stufe 3 würfelt auf Stufe 1 nicht")
	var on_tier_three := LootRoller.roll(loot_table, 3, 1.0, _pity, LootFixture.seeded(2))
	assert_eq(LootFixture.item_ids_of(on_tier_three), ["iron"] as Array[String])


func test_a_max_tier_of_0_has_no_limit() -> void:
	var entry := LootFixture.entry("iron", 100.0)
	entry.max_tier = 0

	var drops := LootRoller.roll(
		LootFixture.table([], [entry]), 99, 1.0, _pity, LootFixture.seeded(3)
	)

	assert_eq(LootFixture.item_ids_of(drops), ["iron"] as Array[String])


func test_the_tier_raises_no_chance() -> void:
	# Eisen-Teaser (PRD 6): 3 % bleiben auf Stufe 10 drei Prozent (mit dem Zuschlag der Gegner-Drops
	# wären es 93 %).
	var loot_table := LootFixture.table([], [LootFixture.entry("iron", 3.0)])
	var rng := LootFixture.seeded(4)
	var hits := 0
	for attempt in ROLLS:
		hits += LootRoller.roll(loot_table, 10, 1.0, LootFixture.no_pity(), rng).size()
	assert_between(float(hits) / ROLLS, 0.02, 0.04)


func test_a_loot_multiplier_of_1_keeps_the_quantity_and_uses_no_extra_roll() -> void:
	var rng := LootFixture.seeded(5)
	var twin := LootFixture.seeded(5)
	var loot_table := LootFixture.table([LootFixture.entry("ingot", 0.0, 4, 4)])

	var drops := LootRoller.roll(loot_table, 1, 1.0, _pity, rng)

	assert_eq(drops[0].quantity, 4)
	twin.randf()
	assert_eq(rng.randf(), twin.randf(), "nur die Menge")


func test_a_whole_loot_multiplier_multiplies_without_an_extra_roll() -> void:
	var rng := LootFixture.seeded(6)
	var twin := LootFixture.seeded(6)
	var loot_table := LootFixture.table([LootFixture.entry("ingot", 0.0, 3, 3)])

	var drops := LootRoller.roll(loot_table, 1, 2.0, _pity, rng)

	assert_eq(drops[0].quantity, 6)
	twin.randf()
	assert_eq(rng.randf(), twin.randf(), "kein Wurf für einen Rest")


func test_a_fractional_loot_multiplier_rounds_by_chance() -> void:
	# 1 x 1,5: in der Hälfte der Fälle 2, sonst 1 (wie `EnemyDrops.scale_quantity`).
	var loot_table := LootFixture.table([LootFixture.entry("ingot", 0.0, 1, 1)])
	var rng := LootFixture.seeded(7)
	var total := 0
	for attempt in ROLLS:
		var quantity := LootRoller.roll(loot_table, 1, 1.5, _pity, rng)[0].quantity
		assert_between(quantity, 1, 2)
		total += quantity
	assert_between(float(total) / ROLLS, 1.45, 1.55)


func test_the_pity_guarantees_the_entry_after_its_misses() -> void:
	var loot_table := LootFixture.table([], [_iron_entry(0.0)])
	for miss in 3:
		assert_eq(LootRoller.roll(loot_table, 1, 1.0, _pity, LootFixture.seeded(miss)).size(), 0)
	assert_eq(_pity.get_misses(IRON_KEY), 3)

	var guaranteed := LootRoller.roll(loot_table, 1, 1.0, _pity, LootFixture.seeded(8))

	assert_eq(LootFixture.item_ids_of(guaranteed), ["iron"] as Array[String], "der 4. Versuch")
	assert_eq(_pity.get_misses(IRON_KEY), 0, "der Treffer setzt zurück")
	assert_eq(LootRoller.roll(loot_table, 1, 1.0, _pity, LootFixture.seeded(9)).size(), 0)


func test_a_hit_by_chance_resets_the_pity() -> void:
	LootRoller.roll(
		LootFixture.table([], [_iron_entry(0.0)]), 1, 1.0, _pity, LootFixture.seeded(10)
	)
	LootRoller.roll(
		LootFixture.table([], [_iron_entry(0.0)]), 1, 1.0, _pity, LootFixture.seeded(11)
	)
	assert_eq(_pity.get_misses(IRON_KEY), 2)

	LootRoller.roll(
		LootFixture.table([], [_iron_entry(100.0)]), 1, 1.0, _pity, LootFixture.seeded(12)
	)

	assert_eq(_pity.get_misses(IRON_KEY), 0)


func test_an_entry_outside_its_tiers_does_not_count_for_the_pity() -> void:
	var iron := _iron_entry(0.0)
	iron.min_tier = 3

	LootRoller.roll(LootFixture.table([], [iron]), 2, 1.0, _pity, LootFixture.seeded(13))

	assert_eq(_pity.get_misses(IRON_KEY), 0, "unter Stufe 3 kein Versuch")
