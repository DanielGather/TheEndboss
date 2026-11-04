extends GutTest

# Neu (PRD Fähigkeiten-Upgrades 5 und 16): Die Seltenheit bei der Ziehung: Reihenfolge der Karten,
# Ausweichen auf einen anderen Topf, Gewicht innerhalb der Seltenheit und die Verteilung über
# 10 000 Würfe. Der Rest der Ziehung: `test_upgrade_roller.gd`.

var _pool: UpgradePoolConfig


func before_each() -> void:
	_pool = UpgradePoolConfig.new()


func _roll(
	options: Array[AbilityUpgradeOption], state: RunUpgradeState = null, seed_value: int = 1
) -> Array[String]:
	var used_state := state if state != null else UpgradeRollFixture.state_for(options)
	var rng := UpgradeRollFixture.seeded(seed_value)
	return UpgradeRollFixture.ids_of(UpgradeRoller.roll(used_state, options, _pool, rng))


func test_the_cards_are_sorted_legendary_then_rare_then_common() -> void:
	_pool.weight_common = 1.0
	_pool.weight_rare = 1.0
	_pool.weight_legendary = 1.0
	var options: Array[AbilityUpgradeOption] = [
		UpgradeRollFixture.option("c", UpgradeRarity.Rarity.COMMON),
		UpgradeRollFixture.option("r", UpgradeRarity.Rarity.RARE),
		UpgradeRollFixture.option("l", UpgradeRarity.Rarity.LEGENDARY),
	]

	var cards := _roll(options, UpgradeRollFixture.state_for(options, 5))

	assert_eq(cards, ["l", "r", "c"] as Array[String])


func test_an_empty_rarity_pot_falls_back_to_the_lower_one() -> void:
	_pool.weight_common = 0.0
	_pool.weight_rare = 1.0
	_pool.weight_legendary = 0.0
	var options: Array[AbilityUpgradeOption] = [UpgradeRollFixture.option("only_common")]

	assert_eq(_roll(options), ["only_common"] as Array[String])


func test_an_empty_pot_without_lower_ones_falls_back_to_the_higher_one() -> void:
	_pool.weight_common = 1.0
	_pool.weight_rare = 0.0
	_pool.weight_legendary = 0.0
	var options: Array[AbilityUpgradeOption] = [
		UpgradeRollFixture.option("only_rare", UpgradeRarity.Rarity.RARE)
	]

	assert_eq(_roll(options), ["only_rare"] as Array[String])


func test_the_weight_inside_a_rarity_makes_an_option_more_likely() -> void:
	_pool.choices_per_level_up = 1
	var heavy := UpgradeRollFixture.option("heavy")
	heavy.weight = 3.0
	var light := UpgradeRollFixture.option("light")
	var options: Array[AbilityUpgradeOption] = [heavy, light]
	var rng := UpgradeRollFixture.seeded(5)
	var heavy_count := 0

	for roll_index in 4000:
		var state := UpgradeRollFixture.state_for(options)
		heavy_count += 1 if UpgradeRoller.roll(state, options, _pool, rng)[0] == heavy else 0

	assert_almost_eq(float(heavy_count) / 4000.0, 0.75, 0.02)


func test_ten_thousand_rolls_follow_the_rarity_weights_within_two_percent() -> void:
	_pool.choices_per_level_up = 1
	_pool.pity_after_level_ups = 0
	var options: Array[AbilityUpgradeOption] = [
		UpgradeRollFixture.option("c1"),
		UpgradeRollFixture.option("c2"),
		UpgradeRollFixture.option("r1", UpgradeRarity.Rarity.RARE),
		UpgradeRollFixture.option("e1", UpgradeRarity.Rarity.EPIC),
		UpgradeRollFixture.option("l1", UpgradeRarity.Rarity.LEGENDARY),
	]
	var rng := UpgradeRollFixture.seeded(2026)
	var counts: Dictionary[UpgradeRarity.Rarity, int] = {}

	for roll_index in 10000:
		var state := UpgradeRollFixture.state_for(options, 9)
		var rarity := UpgradeRoller.roll(state, options, _pool, rng)[0].rarity
		counts[rarity] = counts.get(rarity, 0) + 1

	var total_weight := (
		_pool.weight_common + _pool.weight_rare + _pool.weight_epic + _pool.weight_legendary
	)
	for rarity in UpgradeRarity.ORDER:
		var expected := _pool.get_weight(rarity) / total_weight
		assert_almost_eq(float(counts.get(rarity, 0)) / 10000.0, expected, 0.02, str(rarity))


func test_an_epic_card_is_drawn_between_rare_and_legendary_and_sorted_there() -> void:
	_pool.choices_per_level_up = 4
	_pool.weight_common = 1.0
	_pool.weight_rare = 1.0
	_pool.weight_epic = 1.0
	_pool.weight_legendary = 1.0
	var options: Array[AbilityUpgradeOption] = [
		UpgradeRollFixture.option("c", UpgradeRarity.Rarity.COMMON),
		UpgradeRollFixture.option("r", UpgradeRarity.Rarity.RARE),
		UpgradeRollFixture.option("e", UpgradeRarity.Rarity.EPIC),
		UpgradeRollFixture.option("l", UpgradeRarity.Rarity.LEGENDARY),
	]

	var cards := _roll(options, UpgradeRollFixture.state_for(options, 5))

	assert_eq(cards, ["l", "e", "r", "c"] as Array[String])
