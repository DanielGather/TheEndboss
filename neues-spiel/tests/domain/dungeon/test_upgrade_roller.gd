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


func test_it_never_offers_the_same_stat_in_two_rarities() -> void:
	var options: Array[AbilityUpgradeOption] = []
	var rarities: Array[UpgradeRarity.Rarity] = [
		UpgradeRarity.Rarity.COMMON, UpgradeRarity.Rarity.RARE, UpgradeRarity.Rarity.EPIC
	]
	for rarity in rarities:
		var variant := UpgradeRollFixture.option("power_%d" % rarity, rarity)
		variant.stat_family = "power"
		options.append(variant)
	options.append_array(_commons(4))

	for seed_value in 50:
		var families: Array[String] = []
		for card in UpgradeRoller.roll(
			UpgradeRollFixture.state_for(options),
			options,
			_pool,
			UpgradeRollFixture.seeded(seed_value)
		):
			assert_false(families.has(card.get_family_id()), "Seed %d" % seed_value)
			families.append(card.get_family_id())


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


func test_an_option_for_a_certain_ability_waits_until_that_ability_is_active() -> void:
	var wave_only := UpgradeRollFixture.option("wave_only")
	wave_only.scope = AbilityUpgradeOption.Scope.FIREWAVE
	var wave := UpgradeRollFixture.unlock_option(
		"fire_wave", UnlockAbilityEffect.Unlockable.FIREWAVE
	)
	var options: Array[AbilityUpgradeOption] = [wave_only, wave]
	var state := UpgradeRollFixture.state_for(options)

	assert_eq(_roll(options, state), ["fire_wave"] as Array[String])

	state.apply(wave)
	assert_eq(_roll(options, state), ["wave_only"] as Array[String])


func test_a_staged_ability_option_keeps_coming_until_its_last_stage() -> void:
	var staged := UpgradeRollFixture.unlock_option(
		"flame_cloak", UnlockAbilityEffect.Unlockable.FLAME_CLOAK
	)
	staged.max_picks_per_run = 3
	staged.later_stack_effects = [DamageBonusEffect.new()] as Array[AbilityUpgradeEffect]
	var options: Array[AbilityUpgradeOption] = [staged]
	_pool.max_active_abilities = 2
	var state := UpgradeRollFixture.state_for(options)

	for stack in 3:
		assert_eq(_roll(options, state), ["flame_cloak"] as Array[String], "Stufe %d" % (stack + 1))
		state.apply(staged)

	assert_eq(_roll(options, state), [] as Array[String])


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


# Die echten Inhalte


func test_the_real_pool_offers_four_different_cards_on_level_one() -> void:
	var content := load("res://src/config/dungeon/dungeon_content.tres") as DungeonContent
	var options := content.abilities.upgrades
	var state := RunUpgradeState.new()
	state.configure(options, content.abilities.get_ability_tags())

	var cards := UpgradeRoller.roll(
		state, options, content.upgrade_pool, UpgradeRollFixture.seeded(3)
	)

	assert_eq(cards.size(), 4)


# Neu würfeln


func test_a_reroll_gives_new_cards_and_uses_up_an_attempt() -> void:
	var options := _commons(8)
	var state := UpgradeRollFixture.state_for(options)

	var first := UpgradeRoller.roll(state, options, _pool, UpgradeRollFixture.seeded(1))
	var second := UpgradeRoller.reroll(state, options, _pool, UpgradeRollFixture.seeded(2))

	assert_eq(second.size(), _pool.choices_per_level_up)
	assert_ne(UpgradeRollFixture.ids_of(second), UpgradeRollFixture.ids_of(first))
	assert_eq(state.rerolls_used, 1)


func test_a_reroll_keeps_the_pity_of_a_single_level_up() -> void:
	var options := _commons(8)
	var state := UpgradeRollFixture.state_for(options)
	state.pity_counter = 4

	UpgradeRoller.roll(state, options, _pool, UpgradeRollFixture.seeded(1))
	UpgradeRoller.reroll(state, options, _pool, UpgradeRollFixture.seeded(2))
	UpgradeRoller.reroll(state, options, _pool, UpgradeRollFixture.seeded(3))

	assert_eq(state.pity_counter, 5)


func test_a_reroll_without_attempts_left_gives_nothing() -> void:
	var options := _commons(8)
	var state := UpgradeRollFixture.state_for(options)
	_pool.rerolls_per_run = 1
	UpgradeRoller.roll(state, options, _pool, UpgradeRollFixture.seeded(1))
	UpgradeRoller.reroll(state, options, _pool, UpgradeRollFixture.seeded(2))

	var third := UpgradeRoller.reroll(state, options, _pool, UpgradeRollFixture.seeded(3))

	assert_true(third.is_empty())
	assert_eq(state.rerolls_used, 1)
