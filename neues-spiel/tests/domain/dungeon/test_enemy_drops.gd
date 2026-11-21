extends GutTest

# Portiert aus rollEnemyDrops.test.ts (TheIdle, features/dungeon/model/), 8 Tests. Die Referenz
# gibt `random: () => number` mit festen Zahlen vor ("fixedRandom"); ein `RandomNumberGenerator`
# lässt sich nicht auf bestimmte Werte setzen (genau 0,5 oder 0,999 wären nie zu erreichen).
# Deshalb ist der Kern `roll_from_rolls` rein: Er bekommt die Würfe als Liste, **zwei je Eintrag**
# (Dropchance-Wurf, Mengen-Wurf; die Referenz würfelt die Menge nur bei einem Treffer, hier wird der
# Mengen-Wurf immer mitgeführt, damit jeder Eintrag gleich viel verbraucht). `roll` würfelt sie mit
# dem Generator. Die acht Tests laufen gegen den Kern, die Zusätze gegen `roll` mit festem Seed.

var _ore: ItemDropDef
var _ingot: ItemDropDef


func before_each() -> void:
	_ore = _build_drop("raw_ore_copper", 50.0, 1, 3)
	_ingot = _build_drop("ingot_copper", 5.0, 1, 1)


func _build_drop(item_id: String, chance: float, minimum: int, maximum: int) -> ItemDropDef:
	var drop := ItemDropDef.new()
	drop.item_id = item_id
	drop.drop_chance_percent = chance
	drop.quantity_min = minimum
	drop.quantity_max = maximum
	return drop


func _roll(drops: Array[ItemDropDef], rolls: Array[float]) -> Array[RolledItemDrop]:
	return EnemyDrops.roll_from_rolls(drops, PackedFloat64Array(rolls))


func _item_ids_of(rolled_drops: Array[RolledItemDrop]) -> Array[String]:
	var item_ids: Array[String] = []
	for rolled_drop in rolled_drops:
		item_ids.append(rolled_drop.item_id)
	return item_ids


func test_drops_nothing_for_an_enemy_without_drops_and_does_not_roll() -> void:
	var no_drops: Array[ItemDropDef] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var twin := RandomNumberGenerator.new()
	twin.seed = 1

	var rolled := EnemyDrops.roll(no_drops, rng)

	assert_eq(rolled.size(), 0)
	assert_eq(rng.randf(), twin.randf(), "kein Wurf verbraucht")


func test_drops_an_entry_when_the_roll_is_below_its_chance() -> void:
	# 0,49 -> 49 % < 50 % -> fällt; Menge: 0,0 * 3 -> Minimum.
	var rolled := _roll([_ore], [0.49, 0.0])

	assert_eq(rolled.size(), 1)
	assert_eq(rolled[0].item_id, "raw_ore_copper")
	assert_eq(rolled[0].quantity, 1)


func test_does_not_drop_an_entry_when_the_roll_is_at_or_above_its_chance() -> void:
	assert_eq(_roll([_ore], [0.5, 0.0]).size(), 0)
	assert_eq(_roll([_ore], [0.99, 0.0]).size(), 0)


func test_picks_the_quantity_between_min_and_max_both_inclusive() -> void:
	var lowest := _roll([_ore], [0.0, 0.0])
	var middle := _roll([_ore], [0.0, 0.5])
	var highest := _roll([_ore], [0.0, 0.999])

	assert_eq(lowest[0].quantity, 1)
	assert_eq(middle[0].quantity, 2)
	assert_eq(highest[0].quantity, 3)


func test_rolls_every_entry_on_its_own_so_one_enemy_can_drop_several_items() -> void:
	# ORE fällt (0,1, Menge 0), INGOT fällt (0,04 -> 4 % < 5 %, Menge 0).
	var rolled := _roll([_ore, _ingot], [0.1, 0.0, 0.04, 0.0])

	assert_eq(_item_ids_of(rolled), ["raw_ore_copper", "ingot_copper"] as Array[String])
	assert_eq(rolled[0].quantity, 1)
	assert_eq(rolled[1].quantity, 1)


func test_can_drop_only_the_rarer_entry() -> void:
	var rolled := _roll([_ore, _ingot], [0.9, 0.0, 0.04, 0.0])

	assert_eq(_item_ids_of(rolled), ["ingot_copper"] as Array[String])
	assert_eq(rolled[0].quantity, 1)


func test_never_drops_an_entry_with_0_percent_and_always_drops_one_with_100_percent() -> void:
	var never := _build_drop("raw_ore_copper", 0.0, 1, 3)
	var always := _build_drop("raw_ore_copper", 100.0, 1, 3)

	assert_eq(_roll([never], [0.0, 0.0]).size(), 0)
	assert_eq(_roll([always], [0.999999, 0.0]).size(), 1)


func test_always_gives_the_fixed_quantity_when_min_and_max_are_equal() -> void:
	var fixed_amount := _build_drop("raw_ore_copper", 100.0, 2, 2)

	assert_eq(_roll([fixed_amount], [0.0, 0.999])[0].quantity, 2)


# --- Zusätze (nicht in der Referenz) ---


func test_a_roll_of_exactly_1_still_drops_at_100_percent_and_gives_the_maximum_quantity() -> void:
	# `randf()` liefert Werte in [0, 1] (`Math.random()` nie die 1): Der Rand darf weder den Drop
	# bei 100 % noch die Menge (max + 1) verderben.
	var always := _build_drop("raw_ore_copper", 100.0, 1, 3)

	var rolled := _roll([always], [1.0, 1.0])

	assert_eq(rolled.size(), 1)
	assert_eq(rolled[0].quantity, 3)


func test_a_roll_of_exactly_1_never_drops_below_100_percent() -> void:
	var almost_always := _build_drop("raw_ore_copper", 99.9, 1, 1)

	assert_eq(_roll([almost_always], [1.0, 0.0]).size(), 0)


func test_the_quantity_bins_follow_the_roll_in_equal_parts() -> void:
	# 3 Mengen (1 bis 3): [0, 1/3) -> 1, [1/3, 2/3) -> 2, [2/3, 1) -> 3.
	var always := _build_drop("raw_ore_copper", 100.0, 1, 3)

	assert_eq(_roll([always], [0.0, 0.3333])[0].quantity, 1)
	assert_eq(_roll([always], [0.0, 0.3334])[0].quantity, 2)
	assert_eq(_roll([always], [0.0, 0.6666])[0].quantity, 2)
	assert_eq(_roll([always], [0.0, 0.6667])[0].quantity, 3)


func test_the_order_of_the_drops_is_kept() -> void:
	var all_always: Array[ItemDropDef] = [
		_build_drop("c", 100.0, 1, 1), _build_drop("a", 100.0, 1, 1), _build_drop("b", 100.0, 1, 1)
	]

	var rolled := _roll(all_always, [0.0, 0.0, 0.0, 0.0, 0.0, 0.0])

	assert_eq(_item_ids_of(rolled), ["c", "a", "b"] as Array[String])


func test_roll_uses_two_rolls_per_entry_whether_or_not_it_drops() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var twin := RandomNumberGenerator.new()
	twin.seed = 21

	EnemyDrops.roll([_ore, _ingot] as Array[ItemDropDef], rng)
	for roll_index in 4:
		twin.randf()

	assert_eq(rng.randf(), twin.randf())


func test_roll_with_the_same_seed_gives_the_same_drops() -> void:
	var first_rng := RandomNumberGenerator.new()
	first_rng.seed = 8
	var second_rng := RandomNumberGenerator.new()
	second_rng.seed = 8
	var drops: Array[ItemDropDef] = [_ore, _ingot]

	var first := EnemyDrops.roll(drops, first_rng)
	var second := EnemyDrops.roll(drops, second_rng)

	assert_eq(first.size(), second.size())
	for drop_index in first.size():
		assert_eq(first[drop_index].item_id, second[drop_index].item_id)
		assert_eq(first[drop_index].quantity, second[drop_index].quantity)


func test_roll_drops_about_as_often_as_the_chance_says_with_quantities_spread_evenly() -> void:
	# ORE: 50 % Chance, Menge 1 bis 3. Bei 6000 Zügen erwartet: 3000 Drops, je 1000 je Menge.
	var rng := RandomNumberGenerator.new()
	rng.seed = 2024
	var drop_count := 0
	var quantity_counts: Dictionary[int, int] = {1: 0, 2: 0, 3: 0}

	for draw in 6000:
		for rolled_drop in EnemyDrops.roll([_ore] as Array[ItemDropDef], rng):
			drop_count += 1
			quantity_counts[rolled_drop.quantity] += 1

	assert_almost_eq(float(drop_count), 3000.0, 200.0)
	for quantity in quantity_counts:
		assert_almost_eq(float(quantity_counts[quantity]), 1000.0, 120.0, "Menge %d" % quantity)


func test_roll_rolls_the_chance_first_and_the_quantity_second_for_each_entry() -> void:
	var drops: Array[ItemDropDef] = [_ore, _ingot]
	var rng := RandomNumberGenerator.new()
	var twin := RandomNumberGenerator.new()

	for seed_value in range(1, 60):
		rng.seed = seed_value
		twin.seed = seed_value
		var twin_rolls := PackedFloat64Array()
		for drop in drops:
			var chance_roll := twin.randf()
			var quantity_roll := twin.randf()
			twin_rolls.append(chance_roll)
			twin_rolls.append(quantity_roll)

		var rolled := EnemyDrops.roll(drops, rng)
		var expected := EnemyDrops.roll_from_rolls(drops, twin_rolls)

		assert_eq(rolled.size(), expected.size(), "Seed %d" % seed_value)
		for drop_index in rolled.size():
			assert_eq(rolled[drop_index].item_id, expected[drop_index].item_id)
			assert_eq(rolled[drop_index].quantity, expected[drop_index].quantity)


# Neu (PRD Balancing-Leiter 6), geändert am 21.11.2026 (Wunsch von Daniel): Der Zuschlag der Stufe
# hebt jede Chance über 0 ein Stück auf dem Weg zu seiner Grenze (`DropChanceBoost`).


func test_the_tier_boost_raises_every_chance_toward_its_limit() -> void:
	var skeleton_drop := _build_drop("raw_ore_copper", 15.0, 1, 1)
	var drops: Array[ItemDropDef] = [skeleton_drop]
	var halfway := DropChanceBoost.create(0.5, 40.0)

	assert_eq(EnemyDrops.get_chance_percent(skeleton_drop, halfway), 27.5)
	var dropped := EnemyDrops.roll_from_rolls(drops, PackedFloat64Array([0.27, 0.0]), halfway)
	var missed := EnemyDrops.roll_from_rolls(drops, PackedFloat64Array([0.28, 0.0]), halfway)
	assert_eq(dropped.size(), 1)
	assert_eq(missed.size(), 0)
	assert_eq(EnemyDrops.get_chance_percent(skeleton_drop), 15.0, "ohne Zuschlag")


func test_the_tier_boost_leaves_chances_above_the_limit_and_zero_alone() -> void:
	var common := _build_drop("raw_ore_copper", 95.0, 1, 1)
	var switched_off := _build_drop("ingot_copper", 0.0, 1, 1)
	var full := DropChanceBoost.create(1.0, 40.0)

	assert_eq(EnemyDrops.get_chance_percent(common, full), 95.0)
	assert_eq(EnemyDrops.get_chance_percent(switched_off, full), 0.0)


func test_a_drop_without_tier_bonus_keeps_its_chance_on_every_tier() -> void:
	# Wunsch von Daniel (20.11.2026): Glutkohle droppt auf jeder Stufe mit 2 %.
	var coal := _build_drop("glow_coal", 2.0, 1, 1)
	coal.gets_tier_bonus = false
	var drops: Array[ItemDropDef] = [coal]

	var full := DropChanceBoost.create(1.0, 40.0)
	assert_eq(EnemyDrops.get_chance_percent(coal, full), 2.0)
	var missed := EnemyDrops.roll_from_rolls(drops, PackedFloat64Array([0.03, 0.0]), full)
	assert_eq(missed.size(), 0, "3 % liegt über 2 %, auch mit vollem Zuschlag")
	assert_true(ItemDropDef.new().gets_tier_bonus, "der Zuschlag gilt sonst wie bisher")
