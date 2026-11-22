extends GutTest

# Neu (PRD Fähigkeiten-Wandlung 3): Hat eine Fähigkeit mit Wandlungen ihre Maximalstufe erreicht,
# ist das nächste Level-up das Wandlungs-Angebot. Weg A: Eine Wandlung schließt jede Verschmelzung
# mit ihrer Fähigkeit aus; Ablehnen ist endgültig und zieht dasselbe Level-up normal.

var _pool: UpgradePoolConfig
var _wave: AbilityUpgradeOption
var _cloak: AbilityUpgradeOption
var _meteor: AbilityUpgradeOption
var _storm: AbilityUpgradeOption
var _quake: AbilityUpgradeOption
var _options: Array[AbilityUpgradeOption] = []


func before_each() -> void:
	_pool = UpgradePoolConfig.new()
	_pool.rerolls_per_run = 2
	_pool.base_banishes_per_run = 2
	_pool.max_active_abilities = 6
	_wave = UpgradeRollFixture.option("wave", UpgradeRarity.Rarity.COMMON, 5)
	_cloak = UpgradeRollFixture.option("cloak", UpgradeRarity.Rarity.COMMON, 5)
	_meteor = UpgradeRollFixture.option("meteor", UpgradeRarity.Rarity.COMMON, 5)
	_storm = UpgradeRollFixture.fusion("storm", PackedStringArray(["wave", "cloak"]))
	_quake = UpgradeRollFixture.fusion("quake", PackedStringArray(["meteor", "wave"]))
	_options = [_wave, _cloak, _meteor, _storm, _quake]
	for base_id: String in ["wave", "meteor"]:
		for index in 3:
			_options.append(UpgradeRollFixture.transformation("%s_t%d" % [base_id, index], base_id))
	for index in 6:
		_options.append(UpgradeRollFixture.option("common_%d" % index))


func _state() -> RunUpgradeState:
	return UpgradeRollFixture.state_for(_options)


func _max(state: RunUpgradeState, option: AbilityUpgradeOption) -> void:
	for pick in option.max_picks_per_run - state.get_stacks(option.id):
		state.apply(option)


func _roll(state: RunUpgradeState, seed_value: int = 1) -> Array[String]:
	return UpgradeRollFixture.ids_of(
		UpgradeRoller.roll(state, _options, _pool, UpgradeRollFixture.seeded(seed_value))
	)


func _option(option_id: String) -> AbilityUpgradeOption:
	for option in _options:
		if option.id == option_id:
			return option
	return null


func _has_transformation(cards: Array[String]) -> bool:
	for card_id in cards:
		if card_id.contains("_t"):
			return true
	return false


func test_no_transformation_is_offered_before_the_maximum_stage() -> void:
	var state := _state()
	for pick in 4:
		state.apply(_wave)

	for seed_value in 30:
		assert_false(_has_transformation(_roll(state, seed_value)), "Seed %d" % seed_value)
	assert_eq(UpgradeRoller.find_due_transformation_base(state, _options), "")


func test_the_level_up_after_the_maximum_stage_offers_exactly_the_three_transformations() -> void:
	var state := _state()
	_max(state, _wave)
	state.pity_counter = 3

	var cards := _roll(state)

	assert_eq(cards, ["wave_t0", "wave_t1", "wave_t2"] as Array[String])
	assert_eq(state.pity_counter, 3, "das Wandlungs-Angebot zählt nicht für die Pity")


func test_a_ready_fusion_stands_left_of_the_transformations() -> void:
	var state := _state()
	_max(state, _wave)
	_max(state, _cloak)

	assert_eq(_roll(state), ["storm", "wave_t0", "wave_t1", "wave_t2"] as Array[String])


func test_the_ability_that_reached_its_maximum_first_is_due_first() -> void:
	var state := _state()
	_max(state, _meteor)
	_max(state, _wave)

	assert_eq(UpgradeRoller.find_due_transformation_base(state, _options), "meteor")


func test_a_chosen_transformation_ends_the_offer_and_every_fusion_with_its_ability() -> void:
	var state := _state()
	_max(state, _wave)
	_max(state, _cloak)

	state.apply(_option("wave_t1"))

	assert_true(state.transformations.is_transformed("wave"))
	assert_eq(state.transformations.get_chosen("wave"), "wave_t1")
	for seed_value in 30:
		var cards := _roll(state, seed_value)
		assert_false(_has_transformation(cards), "Seed %d" % seed_value)
		assert_false(cards.has("storm"), "Seed %d" % seed_value)


func test_the_chosen_transformation_counts_as_an_effect_of_the_run() -> void:
	var state := _state()
	_max(state, _wave)
	var chosen := _option("wave_t0")

	state.apply(chosen)

	assert_true(state.get_chosen_effects().has(chosen.effect))


func test_declining_draws_normal_cards_and_the_offer_never_returns() -> void:
	var state := _state()
	_max(state, _wave)
	var rng := UpgradeRollFixture.seeded(4)
	UpgradeRoller.roll(state, _options, _pool, rng)

	var cards := UpgradeRollFixture.ids_of(
		UpgradeRoller.decline_transformation(state, _options, _pool, rng)
	)

	assert_eq(cards.size(), _pool.choices_per_level_up)
	assert_false(_has_transformation(cards))
	assert_true(state.transformations.is_decided("wave"))
	assert_false(state.transformations.is_transformed("wave"))
	for seed_value in 20:
		assert_false(_has_transformation(_roll(state, seed_value)), "Seed %d" % seed_value)


func test_after_declining_the_fusion_stays_possible() -> void:
	var state := _state()
	_max(state, _wave)
	UpgradeRoller.decline_transformation(state, _options, _pool, UpgradeRollFixture.seeded(1))

	_max(state, _cloak)

	assert_eq(_roll(state)[0], "storm")


func test_declining_without_a_due_transformation_changes_nothing() -> void:
	var state := _state()

	var cards := UpgradeRoller.decline_transformation(
		state, _options, _pool, UpgradeRollFixture.seeded(1)
	)

	assert_eq(cards, [] as Array[AbilityUpgradeOption])
	assert_false(state.transformations.is_decided("wave"))


func test_the_offer_can_neither_be_rerolled_nor_banished() -> void:
	var state := _state()
	_max(state, _wave)
	var rng := UpgradeRollFixture.seeded(1)
	var cards := UpgradeRoller.roll(state, _options, _pool, rng)

	assert_eq(UpgradeRoller.reroll(state, _options, _pool, rng), [] as Array[AbilityUpgradeOption])
	assert_eq(state.rerolls_used, 0)
	assert_false(UpgradeRoller.can_banish(cards[0], state, _pool))
	assert_eq(UpgradeRoller.replace_card(cards, 0, state, _options, _pool, rng), cards)
	assert_eq(state.banishes_used, 0)


func test_a_transformation_is_never_drawn_as_a_normal_card() -> void:
	var state := _state()

	assert_false(UpgradeRoller.is_drawable(_option("wave_t0"), state, _pool))


func test_all_ready_fusions_are_offered() -> void:
	var state := _state()
	for base: AbilityUpgradeOption in [_wave, _cloak, _meteor]:
		_max(state, base)
	state.transformations.decline("wave")
	state.transformations.decline("meteor")

	var cards := _roll(state)

	assert_eq(cards.slice(0, 2), ["storm", "quake"] as Array[String])


func test_a_fusion_whose_requirement_went_into_another_fusion_is_no_longer_offered() -> void:
	var state := _state()
	for base: AbilityUpgradeOption in [_wave, _cloak, _meteor]:
		_max(state, base)
	state.transformations.decline("wave")
	state.transformations.decline("meteor")

	state.apply(_storm)

	for seed_value in 20:
		assert_false(_roll(state, seed_value).has("quake"), "Seed %d" % seed_value)


func test_the_card_names_the_fusions_it_would_end() -> void:
	var state := _state()
	var wave_transformation := _option("wave_t0")

	assert_eq(
		UpgradeRoller.find_fusions_lost_by(wave_transformation, state, _options),
		["storm", "quake"] as Array[String]
	)
	state.apply(_option("meteor_t0"))
	assert_eq(
		UpgradeRoller.find_fusions_lost_by(wave_transformation, state, _options),
		["storm"] as Array[String]
	)


func test_an_offer_is_recognized_by_its_transformations() -> void:
	assert_true(UpgradeRoller.is_transformation_offer([_storm, _option("wave_t0")]))
	assert_false(UpgradeRoller.is_transformation_offer([_storm, _wave]))
