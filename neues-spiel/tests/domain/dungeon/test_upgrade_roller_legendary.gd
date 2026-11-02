extends GutTest

# Neu (PRD Fähigkeiten-Upgrades 5 und 16): Legendäre Karten (Mindest-Level, Limit pro Lauf), der
# Mitleids-Zähler (Pity) und die garantierte Verschmelzung bei der Ziehung. Der Rest der Ziehung:
# `test_upgrade_roller.gd`.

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


# Legendär und Pity


func _legendary_pool() -> Array[AbilityUpgradeOption]:
	var options := _commons(6)
	options.append(UpgradeRollFixture.option("phoenix", UpgradeRarity.Rarity.LEGENDARY, 1))
	options.append(UpgradeRollFixture.option("second", UpgradeRarity.Rarity.LEGENDARY, 1))
	return options


func test_legendary_cards_wait_for_the_minimum_level() -> void:
	_pool.weight_legendary = 1000.0
	var options := _legendary_pool()

	for seed_value in 20:
		var cards := _roll(options, UpgradeRollFixture.state_for(options, 4), seed_value)
		assert_false(_has_legendary(cards), "Seed %d" % seed_value)


func test_legendary_cards_can_appear_from_the_minimum_level() -> void:
	_pool.weight_legendary = 1000.0
	var options := _legendary_pool()

	var cards := _roll(options, UpgradeRollFixture.state_for(options, 5))

	assert_true(_has_legendary(cards))


func test_no_more_legendary_cards_after_the_limit_per_run() -> void:
	_pool.weight_legendary = 1000.0
	_pool.max_legendary_per_run = 1
	var options := _legendary_pool()
	var state := UpgradeRollFixture.state_for(options, 9)
	state.apply(options[6])

	for seed_value in 20:
		assert_false(_roll(options, state, seed_value).has("second"), "Seed %d" % seed_value)


func test_pity_guarantees_a_legendary_card_and_then_starts_again() -> void:
	_pool.weight_legendary = 0.0
	_pool.pity_after_level_ups = 3
	var options := _legendary_pool()
	var state := UpgradeRollFixture.state_for(options, 9)

	for level_up in 3:
		assert_false(_has_legendary(_roll(options, state, level_up)), "noch kein Mitleid")
	assert_eq(state.pity_counter, 3)

	assert_true(_has_legendary(_roll(options, state, 10)))
	assert_eq(state.pity_counter, 0)


func test_pity_off_never_forces_a_legendary_card() -> void:
	_pool.weight_legendary = 0.0
	_pool.pity_after_level_ups = 0
	var options := _legendary_pool()
	var state := UpgradeRollFixture.state_for(options, 9)

	for level_up in 40:
		assert_false(_has_legendary(_roll(options, state, level_up)))


# Verschmelzung


func _fusion_setup() -> Array[AbilityUpgradeOption]:
	var wave := UpgradeRollFixture.unlock_option(
		"fire_wave", UnlockAbilityEffect.Unlockable.FIREWAVE
	)
	var cloak := UpgradeRollFixture.unlock_option(
		"flame_cloak", UnlockAbilityEffect.Unlockable.FLAME_CLOAK
	)
	var storm := UpgradeRollFixture.fusion(
		"firestorm", PackedStringArray(["fire_wave", "flame_cloak"])
	)
	var options: Array[AbilityUpgradeOption] = [wave, cloak, storm]
	options.append_array(_commons(5))
	return options


func test_a_fusion_is_not_offered_before_its_requirements_are_maxed() -> void:
	var options := _fusion_setup()
	var state := UpgradeRollFixture.state_for(options)
	state.apply(options[0])

	assert_false(_roll(options, state).has("firestorm"))


func test_a_fusion_is_guaranteed_and_first_once_its_requirements_are_maxed() -> void:
	var options := _fusion_setup()
	var state := UpgradeRollFixture.state_for(options)
	state.apply(options[0])
	state.apply(options[1])

	for seed_value in 10:
		var cards := _roll(options, state, seed_value)
		assert_eq(cards[0], "firestorm", "Seed %d" % seed_value)
		assert_eq(cards.size(), 3)


func test_a_fusion_that_is_not_guaranteed_is_never_rolled() -> void:
	_pool.fusion_guaranteed = false
	var options := _fusion_setup()
	var state := UpgradeRollFixture.state_for(options)
	state.apply(options[0])
	state.apply(options[1])
	var appearances := 0

	for seed_value in 30:
		appearances += 1 if _roll(options, state, seed_value).has("firestorm") else 0

	assert_eq(appearances, 0, "eine Verschmelzung wird nie gewürfelt")


func test_the_replaced_upgrades_and_the_chosen_fusion_are_not_offered_again() -> void:
	var options := _fusion_setup()
	var state := UpgradeRollFixture.state_for(options)
	state.apply(options[0])
	state.apply(options[1])
	state.apply(options[2])

	for seed_value in 10:
		var cards := _roll(options, state, seed_value)
		assert_false(cards.has("firestorm") or cards.has("fire_wave") or cards.has("flame_cloak"))
