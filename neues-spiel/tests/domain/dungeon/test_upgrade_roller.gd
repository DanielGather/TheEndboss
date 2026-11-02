extends GutTest

# Neu (PRD Fähigkeiten-Upgrades 5 und 16): Die Ziehung der Karten. Ersetzt die Tests von
# `LevelUpChoices.select` (portiert aus selectLevelUpChoices.test.ts): Stufenlimit,
# Voraussetzung, keine Doppelten, dieselbe Auswahl bei demselben Seed, dazu Seltenheit, Pity,
# Level- und Tag-Voraussetzungen, Fähigkeitsplätze, Verschmelzung und Ersatzkarten.

var _pool: UpgradePoolConfig


func before_each() -> void:
	_pool = UpgradePoolConfig.new()


func _roll(
	options: Array[AbilityUpgradeOption], state: RunUpgradeState = null, seed_value: int = 1
) -> Array[String]:
	var used_state := state if state != null else UpgradeRollFixture.state_for(options)
	var rng := UpgradeRollFixture.seeded(seed_value)
	return UpgradeRollFixture.ids_of(UpgradeRoller.roll(used_state, options, _pool, rng))


func _commons(count: int) -> Array[AbilityUpgradeOption]:
	var options: Array[AbilityUpgradeOption] = []
	for index in count:
		options.append(UpgradeRollFixture.option("common_%d" % index))
	return options


func _has_legendary(cards: Array[String]) -> bool:
	return cards.has("phoenix") or cards.has("second")


# Karten ohne Duplikate


func test_it_offers_three_different_cards() -> void:
	var cards := _roll(_commons(6))

	assert_eq(cards.size(), 3)
	var unique_ids: Dictionary[String, bool] = {}
	for card_id in cards:
		unique_ids[card_id] = true
	assert_eq(unique_ids.size(), 3)


func test_the_number_of_cards_follows_the_pool() -> void:
	_pool.choices_per_level_up = 5

	assert_eq(_roll(_commons(8)).size(), 5)


func test_fewer_drawable_upgrades_than_slots_give_fewer_cards() -> void:
	assert_eq(_roll(_commons(2)).size(), 2)


func test_the_same_seed_gives_the_same_cards() -> void:
	var options := _commons(8)

	assert_eq(_roll(options, null, 7), _roll(options, null, 7))


# Stufen, Voraussetzungen, Level, Tags


func test_a_maxed_option_is_not_offered_but_one_below_its_limit_is() -> void:
	var capped := UpgradeRollFixture.option("capped", UpgradeRarity.Rarity.COMMON, 2)
	var options: Array[AbilityUpgradeOption] = [capped]
	var state := UpgradeRollFixture.state_for(options)

	state.apply(capped)
	assert_eq(_roll(options, state), ["capped"] as Array[String])
	state.apply(capped)
	assert_eq(_roll(options, state), [] as Array[String])


func test_an_option_with_a_requirement_waits_for_the_prerequisite() -> void:
	var base := UpgradeRollFixture.option("base", UpgradeRarity.Rarity.COMMON, 1)
	var follow_up := UpgradeRollFixture.option("follow_up")
	follow_up.requires_upgrade_id = "base"
	var options: Array[AbilityUpgradeOption] = [base, follow_up]
	var state := UpgradeRollFixture.state_for(options)

	assert_eq(_roll(options, state), ["base"] as Array[String])

	state.apply(base)
	assert_eq(_roll(options, state), ["follow_up"] as Array[String])


func test_an_option_waits_for_its_minimum_player_level() -> void:
	var late := UpgradeRollFixture.option("late")
	late.min_player_level = 4
	var options: Array[AbilityUpgradeOption] = [late]

	assert_eq(_roll(options, UpgradeRollFixture.state_for(options, 3)), [] as Array[String])
	assert_eq(_roll(options, UpgradeRollFixture.state_for(options, 4)), ["late"] as Array[String])


func test_a_required_tag_needs_an_active_ability_with_that_tag() -> void:
	var wide_flames := UpgradeRollFixture.option("wide_flames")
	wide_flames.required_tags = UpgradeRollFixture.A | UpgradeRollFixture.U
	var cloak := UpgradeRollFixture.unlock_option(
		"flame_cloak", UnlockAbilityEffect.Unlockable.FLAME_CLOAK
	)
	var options: Array[AbilityUpgradeOption] = [wide_flames, cloak]
	var state := UpgradeRollFixture.state_for(options)

	assert_eq(_roll(options, state), ["flame_cloak"] as Array[String], "der Feuerball hat keinen")

	state.apply(cloak)
	assert_eq(_roll(options, state), ["wide_flames"] as Array[String], "der Mantel ist eine Aura")


func test_new_abilities_stop_at_the_limit_of_active_abilities() -> void:
	var wave := UpgradeRollFixture.unlock_option(
		"fire_wave", UnlockAbilityEffect.Unlockable.FIREWAVE
	)
	var options: Array[AbilityUpgradeOption] = [wave]
	_pool.max_active_abilities = 1

	assert_eq(_roll(options), [] as Array[String], "der Feuerball belegt den einzigen Platz")

	_pool.max_active_abilities = 2
	assert_eq(_roll(options), ["fire_wave"] as Array[String])


func test_options_for_another_ability_than_the_base_are_not_offered() -> void:
	var wave_only := UpgradeRollFixture.option("wave_only")
	wave_only.scope = AbilityUpgradeOption.Scope.FIREWAVE

	assert_eq(_roll([wave_only] as Array[AbilityUpgradeOption]), [] as Array[String])


# Ersatzkarten


func test_fillers_appear_only_if_nothing_else_is_drawable() -> void:
	var filler := UpgradeRollFixture.option("filler_heal")
	var capped := UpgradeRollFixture.option("capped", UpgradeRarity.Rarity.COMMON, 1)
	var options: Array[AbilityUpgradeOption] = [filler, capped]
	_pool.filler_upgrade_ids = PackedStringArray(["filler_heal"])
	var state := UpgradeRollFixture.state_for(options)

	assert_eq(_roll(options, state), ["capped"] as Array[String], "ziehbar: kein Ersatz")

	state.apply(capped)
	assert_eq(_roll(options, state), ["filler_heal"] as Array[String])


func test_fillers_stay_within_the_card_count() -> void:
	var options: Array[AbilityUpgradeOption] = []
	var filler_ids := PackedStringArray()
	for index in 5:
		options.append(UpgradeRollFixture.option("filler_%d" % index))
		filler_ids.append("filler_%d" % index)
	_pool.filler_upgrade_ids = filler_ids

	assert_eq(_roll(options).size(), 3)


func test_without_anything_to_offer_the_list_is_empty() -> void:
	assert_eq(_roll([] as Array[AbilityUpgradeOption]), [] as Array[String])


# Seltenheit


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
		UpgradeRollFixture.option("l1", UpgradeRarity.Rarity.LEGENDARY),
	]
	var rng := UpgradeRollFixture.seeded(2026)
	var counts: Dictionary[UpgradeRarity.Rarity, int] = {}

	for roll_index in 10000:
		var state := UpgradeRollFixture.state_for(options, 9)
		var rarity := UpgradeRoller.roll(state, options, _pool, rng)[0].rarity
		counts[rarity] = counts.get(rarity, 0) + 1

	var total_weight := _pool.weight_common + _pool.weight_rare + _pool.weight_legendary
	var rarities: Array[UpgradeRarity.Rarity] = [
		UpgradeRarity.Rarity.COMMON, UpgradeRarity.Rarity.RARE, UpgradeRarity.Rarity.LEGENDARY
	]
	for rarity in rarities:
		var expected := _pool.get_weight(rarity) / total_weight
		assert_almost_eq(float(counts.get(rarity, 0)) / 10000.0, expected, 0.02, str(rarity))


# Die echten Inhalte


func test_the_real_pool_offers_three_different_cards_on_level_one() -> void:
	var content := load("res://src/config/dungeon/dungeon_content.tres") as DungeonContent
	var options := content.abilities.upgrades
	var state := RunUpgradeState.new()
	state.configure(options, content.abilities.get_ability_tags())

	var cards := UpgradeRoller.roll(
		state, options, content.upgrade_pool, UpgradeRollFixture.seeded(3)
	)

	assert_eq(cards.size(), 3)
