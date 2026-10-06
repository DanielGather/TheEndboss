extends GutTest

# Portiert aus computeEffectiveAbilityStats.test.ts (TheIdle, features/dungeon/model/), Teil 3 von 3
# (5 der 33 Tests): `selectApplicableUpgradeEffects`. Die ID einer anderen Fähigkeit ("some_other_
# ability" der Referenz) ist hier die Feuerwelle; `appliesToAbilityId: "any"` ist `Scope.ANY`.
# Zusätze am Ende.

const DOUBLE_SHOT_ID: String = "fireball_double_shot"
const COOLDOWN_ID: String = "fireball_cooldown_reduction"

var _double_shot: AbilityUpgradeOption
var _cooldown_upgrade: AbilityUpgradeOption
var _options: Array[AbilityUpgradeOption]


func before_each() -> void:
	_double_shot = AbilityStatsFixture.build_option(
		DOUBLE_SHOT_ID, AbilityUpgradeOption.Scope.FIREBALL, AbilityStatsFixture.build_double_shot()
	)
	_cooldown_upgrade = AbilityStatsFixture.build_option(
		COOLDOWN_ID,
		AbilityUpgradeOption.Scope.FIREBALL,
		AbilityStatsFixture.build_cooldown_upgrade()
	)
	_options = [_double_shot, _cooldown_upgrade]


func _select(chosen_ids: Array[String], options: Array[AbilityUpgradeOption]) -> Array:
	return AbilityStats.select_applicable_upgrade_effects(
		DungeonAbility.Id.FIREBALL, chosen_ids, options
	)


func test_resolves_chosen_upgrade_ids_to_their_effects_in_selection_order() -> void:
	var effects := _select([DOUBLE_SHOT_ID, COOLDOWN_ID], _options)

	assert_eq(effects.size(), 2)
	assert_same(effects[0], _double_shot.effect)
	assert_same(effects[1], _cooldown_upgrade.effect)


func test_keeps_duplicate_selections_stacking_instead_of_deduplicating() -> void:
	var effects := _select([DOUBLE_SHOT_ID, DOUBLE_SHOT_ID], _options)

	assert_eq(effects.size(), 2)
	assert_same(effects[0], _double_shot.effect)
	assert_same(effects[1], _double_shot.effect)


func test_ignores_an_upgrade_scoped_to_a_different_ability() -> void:
	var scoped := AbilityStatsFixture.build_option(
		"other_ability_only",
		AbilityUpgradeOption.Scope.FIREWAVE,
		AbilityStatsFixture.build_double_shot()
	)

	assert_eq(_select(["other_ability_only"], [scoped]).size(), 0)


func test_includes_an_upgrade_scoped_to_any_ability() -> void:
	var any_ability := AbilityStatsFixture.build_option(
		"any_cdr", AbilityUpgradeOption.Scope.ANY, AbilityStatsFixture.build_cooldown_upgrade()
	)

	var effects := _select(["any_cdr"], [any_ability])

	assert_eq(effects.size(), 1)
	assert_same(effects[0], any_ability.effect)


func test_silently_skips_an_unknown_upgrade_id() -> void:
	assert_eq(_select(["does_not_exist"], _options).size(), 0)


# --- Zusätze (nicht in der Referenz) ---


func test_an_empty_choice_gives_no_effects() -> void:
	assert_eq(_select([], _options).size(), 0)


func test_the_ability_asked_for_decides_which_scoped_options_count() -> void:
	var for_firewave := AbilityStats.select_applicable_upgrade_effects(
		DungeonAbility.Id.FIREWAVE, [DOUBLE_SHOT_ID], _options
	)

	assert_eq(for_firewave.size(), 0)
