extends GutTest

# Portiert aus selectLevelUpChoices.test.ts (TheIdle, features/dungeon/model/), Teil 1 von 2
# (11 der 16 Tests): `pickRandomSubset` (2) und `selectLevelUpChoices` (9). Teil 2, der Dev-Filter
# `filterDisabledAbilityOptions` (5 Tests), steht in `test_level_up_choice_filter.gd`.
#
# Die Referenz gibt `random: () => number` vor ("() => 0"); hier kommt ein `RandomNumberGenerator`
# mit festem Seed. Die Tests der Referenz prüfen nur Mengen (Anzahl, keine Doppelten, wer fehlt),
# keine Reihenfolge; das gilt für jeden Seed. Zusätze am Ende (Fisher-Yates, Würfe,
# Gleichverteilung).

var _double_shot: AbilityUpgradeOption
var _cooldown_upgrade: AbilityUpgradeOption
var _capped_upgrade: AbilityUpgradeOption
var _rng: RandomNumberGenerator


func before_each() -> void:
	_double_shot = AbilityStatsFixture.build_option(
		"fireball_double_shot",
		AbilityUpgradeOption.Scope.FIREBALL,
		AbilityStatsFixture.build_double_shot()
	)
	_cooldown_upgrade = AbilityStatsFixture.build_option(
		"fireball_cooldown_reduction",
		AbilityUpgradeOption.Scope.FIREBALL,
		AbilityStatsFixture.build_cooldown_upgrade()
	)
	_capped_upgrade = AbilityStatsFixture.build_option(
		"fireball_base_damage_boost",
		AbilityUpgradeOption.Scope.FIREBALL,
		AbilityStatsFixture.build_flat_damage_upgrade(),
		2
	)
	_rng = RandomNumberGenerator.new()
	_rng.seed = 12345


func _ids_of(options: Array[AbilityUpgradeOption]) -> Array[String]:
	var option_ids: Array[String] = []
	for option in options:
		option_ids.append(option.id)
	option_ids.sort()
	return option_ids


func _select(
	options: Array[AbilityUpgradeOption],
	pick_counts: Dictionary[String, int],
	choices_per_level_up: int
) -> Array[AbilityUpgradeOption]:
	return LevelUpChoices.select(
		DungeonAbility.Id.FIREBALL, options, pick_counts, choices_per_level_up, _rng
	)


func _build_gated_upgrade() -> AbilityUpgradeOption:
	var radius_boost := FlameCloakRadiusBoostEffect.new()
	radius_boost.percent = 15.0
	return AbilityStatsFixture.build_option(
		"flame_cloak_radius_boost",
		AbilityUpgradeOption.Scope.ANY,
		radius_boost,
		0,
		"unlock_flame_cloak"
	)


# --- pickRandomSubset ---


func test_pick_returns_every_item_when_count_exceeds_the_list_length() -> void:
	var options: Array[AbilityUpgradeOption] = [_double_shot, _cooldown_upgrade, _capped_upgrade]

	assert_eq(LevelUpChoices.pick_random_subset(options, 10, _rng).size(), 3)


func test_pick_returns_exactly_count_items_without_duplicates() -> void:
	var options: Array[AbilityUpgradeOption] = [_double_shot, _cooldown_upgrade, _capped_upgrade]

	var picked := LevelUpChoices.pick_random_subset(options, 2, _rng)

	assert_eq(picked.size(), 2)
	assert_ne(picked[0], picked[1])


# --- selectLevelUpChoices ---


func test_offers_every_eligible_option_when_the_pool_is_smaller_than_choices_per_level_up() -> void:
	var options: Array[AbilityUpgradeOption] = [_double_shot, _cooldown_upgrade]

	var choices := _select(options, {}, 2)

	assert_eq(
		_ids_of(choices), ["fireball_cooldown_reduction", "fireball_double_shot"] as Array[String]
	)


func test_excludes_options_scoped_to_a_different_ability() -> void:
	var other_ability := AbilityStatsFixture.build_option(
		"other_only", AbilityUpgradeOption.Scope.FIREWAVE, AbilityStatsFixture.build_double_shot()
	)

	assert_eq(_select([other_ability], {}, 2).size(), 0)


func test_still_offers_an_option_with_no_pick_count_recorded_yet_even_if_it_has_a_cap() -> void:
	var choices := _select([_capped_upgrade], {}, 1)

	assert_eq(choices.size(), 1)
	assert_same(choices[0], _capped_upgrade)


func test_still_offers_a_capped_option_below_its_max_picks_per_run() -> void:
	var choices := _select([_capped_upgrade], {"fireball_base_damage_boost": 1}, 1)

	assert_eq(choices.size(), 1)
	assert_same(choices[0], _capped_upgrade)


func test_excludes_an_option_that_has_reached_its_max_picks_per_run() -> void:
	assert_eq(_select([_capped_upgrade], {"fireball_base_damage_boost": 2}, 1).size(), 0)


func test_drops_only_the_exhausted_option_keeping_the_rest_eligible() -> void:
	var options: Array[AbilityUpgradeOption] = [_double_shot, _cooldown_upgrade, _capped_upgrade]

	var choices := _select(options, {"fireball_base_damage_boost": 2}, 3)

	assert_eq(
		_ids_of(choices), ["fireball_cooldown_reduction", "fireball_double_shot"] as Array[String]
	)


func test_returns_an_empty_list_once_every_eligible_option_is_exhausted() -> void:
	assert_eq(_select([_capped_upgrade], {"fireball_base_damage_boost": 5}, 2).size(), 0)


func test_excludes_an_option_with_a_requirement_before_the_prerequisite_is_picked() -> void:
	assert_eq(_select([_build_gated_upgrade()], {}, 1).size(), 0)


func test_offers_an_option_with_a_requirement_once_the_prerequisite_was_picked_at_least_once(
) -> void:
	var gated := _build_gated_upgrade()

	var choices := _select([gated], {"unlock_flame_cloak": 1}, 1)

	assert_eq(choices.size(), 1)
	assert_same(choices[0], gated)


# --- Zusätze (nicht in der Referenz) ---


func test_a_requirement_with_a_pick_count_of_zero_does_not_count() -> void:
	assert_eq(_select([_build_gated_upgrade()], {"unlock_flame_cloak": 0}, 1).size(), 0)


func test_never_offers_more_than_choices_per_level_up() -> void:
	var options: Array[AbilityUpgradeOption] = [_double_shot, _cooldown_upgrade, _capped_upgrade]

	assert_eq(_select(options, {}, 2).size(), 2)
	assert_eq(_select(options, {}, 1).size(), 1)


func test_picking_zero_or_a_negative_count_gives_nothing() -> void:
	var options: Array[AbilityUpgradeOption] = [_double_shot, _cooldown_upgrade]

	assert_eq(LevelUpChoices.pick_random_subset(options, 0, _rng).size(), 0)
	assert_eq(LevelUpChoices.pick_random_subset(options, -1, _rng).size(), 0)


func test_the_same_seed_gives_the_same_choice() -> void:
	var options: Array[AbilityUpgradeOption] = [_double_shot, _cooldown_upgrade, _capped_upgrade]
	var first_rng := RandomNumberGenerator.new()
	first_rng.seed = 77
	var second_rng := RandomNumberGenerator.new()
	second_rng.seed = 77

	var first := LevelUpChoices.pick_random_subset(options, 3, first_rng)
	var second := LevelUpChoices.pick_random_subset(options, 3, second_rng)

	assert_eq(first, second)


func test_picking_leaves_the_given_list_unchanged() -> void:
	var options: Array[AbilityUpgradeOption] = [_double_shot, _cooldown_upgrade, _capped_upgrade]

	LevelUpChoices.pick_random_subset(options, 2, _rng)

	assert_same(options[0], _double_shot)
	assert_same(options[1], _cooldown_upgrade)
	assert_same(options[2], _capped_upgrade)


func test_a_pick_uses_one_roll_per_swap_step() -> void:
	# Fisher-Yates: n - 1 Würfe für n Einträge (i von n - 1 bis 1), unabhängig von `count`.
	var options: Array[AbilityUpgradeOption] = [_double_shot, _cooldown_upgrade, _capped_upgrade]
	var twin := RandomNumberGenerator.new()
	twin.seed = _rng.seed

	LevelUpChoices.pick_random_subset(options, 1, _rng)
	twin.randi_range(0, 2)
	twin.randi_range(0, 1)

	assert_eq(_rng.randi(), twin.randi())


func test_every_option_gets_a_fair_chance_over_many_picks() -> void:
	# 3 aus 6, 6000 Züge: Jede Option erscheint in etwa der Hälfte der Züge (erwartet 3000).
	var options: Array[AbilityUpgradeOption] = []
	for option_index in 6:
		options.append(
			AbilityStatsFixture.build_option(
				"option_%d" % option_index,
				AbilityUpgradeOption.Scope.ANY,
				AbilityStatsFixture.build_piercing()
			)
		)
	var appearances: Dictionary[String, int] = {}

	for draw in 6000:
		for picked in LevelUpChoices.pick_random_subset(options, 3, _rng):
			appearances[picked.id] = appearances.get(picked.id, 0) + 1

	for option in options:
		assert_almost_eq(float(appearances[option.id]), 3000.0, 250.0, option.id)
