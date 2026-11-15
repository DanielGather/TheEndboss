extends GutTest

# Portiert aus selectLevelUpChoices.test.ts (TheIdle, features/dungeon/model/), Teil 2 von 2
# (5 der 16 Tests): `filterDisabledAbilityOptions`, der Dev-Filter für abgeschaltete Fähigkeiten
# (`DungeonDevConfig.disabledAbilityIds`). Teil 1 steht in `test_level_up_choices.gd`.
# Zusätze am Ende.

var _double_shot: AbilityUpgradeOption
var _cooldown_upgrade: AbilityUpgradeOption
var _unlock_flame_cloak: AbilityUpgradeOption
var _unlock_firewave: AbilityUpgradeOption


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
	_unlock_flame_cloak = _build_unlock(
		"unlock_flame_cloak", UnlockAbilityEffect.Unlockable.FLAME_CLOAK
	)
	_unlock_firewave = _build_unlock("unlock_firewave", UnlockAbilityEffect.Unlockable.FIREWAVE)


func _build_unlock(
	option_id: String, unlockable: UnlockAbilityEffect.Unlockable
) -> AbilityUpgradeOption:
	var effect := UnlockAbilityEffect.new()
	effect.ability = unlockable
	return AbilityStatsFixture.build_option(option_id, AbilityUpgradeOption.Scope.ANY, effect, 1)


func test_returns_every_option_unchanged_when_nothing_is_disabled() -> void:
	var options: Array[AbilityUpgradeOption] = [_double_shot, _unlock_flame_cloak]

	var result := LevelUpChoices.filter_disabled_ability_options(options, [])

	assert_eq(result, options)


func test_excludes_an_option_scoped_directly_to_a_disabled_ability() -> void:
	var options: Array[AbilityUpgradeOption] = [_double_shot, _cooldown_upgrade]

	var result := LevelUpChoices.filter_disabled_ability_options(
		options, [DungeonAbility.Id.FIREBALL]
	)

	assert_eq(result.size(), 0)


func test_excludes_an_unlock_option_whose_target_ability_is_disabled() -> void:
	var options: Array[AbilityUpgradeOption] = [_unlock_flame_cloak, _unlock_firewave]

	var result := LevelUpChoices.filter_disabled_ability_options(
		options, [DungeonAbility.Id.FLAME_CLOAK]
	)

	assert_eq(result.size(), 1)
	assert_same(result[0], _unlock_firewave)


func test_keeps_an_unlock_option_whose_target_ability_is_not_disabled() -> void:
	var options: Array[AbilityUpgradeOption] = [_unlock_flame_cloak, _unlock_firewave]

	var result := LevelUpChoices.filter_disabled_ability_options(
		options, [DungeonAbility.Id.METEOR_SHOWER]
	)

	assert_eq(result, options)


func test_combines_both_filters_when_multiple_abilities_are_disabled() -> void:
	var options: Array[AbilityUpgradeOption] = [_double_shot, _unlock_flame_cloak, _unlock_firewave]

	var result := LevelUpChoices.filter_disabled_ability_options(
		options, [DungeonAbility.Id.FIREBALL, DungeonAbility.Id.FLAME_CLOAK]
	)

	assert_eq(result.size(), 1)
	assert_same(result[0], _unlock_firewave)


# --- Zusätze (nicht in der Referenz) ---


func test_the_filter_keeps_the_order_and_leaves_the_given_list_unchanged() -> void:
	var options: Array[AbilityUpgradeOption] = [_unlock_firewave, _double_shot, _unlock_flame_cloak]

	var result := LevelUpChoices.filter_disabled_ability_options(
		options, [DungeonAbility.Id.FIREBALL]
	)

	assert_eq(options.size(), 3)
	assert_eq(result.size(), 2)
	assert_same(result[0], _unlock_firewave)
	assert_same(result[1], _unlock_flame_cloak)


func test_an_option_for_any_ability_that_unlocks_nothing_is_never_filtered() -> void:
	var radius_boost := FlameCloakRadiusBoostEffect.new()
	radius_boost.percent = 15.0
	var any_boost := AbilityStatsFixture.build_option(
		"flame_cloak_radius_boost", AbilityUpgradeOption.Scope.ANY, radius_boost
	)
	var options: Array[AbilityUpgradeOption] = [any_boost]

	var result := LevelUpChoices.filter_disabled_ability_options(
		options, [DungeonAbility.Id.FLAME_CLOAK, DungeonAbility.Id.FIREBALL]
	)

	assert_eq(result, options)


# Neu: alle Filter des Laufs hintereinander (aus der Dungeon-Welt herausgelöst, 15.11.2026).


func test_the_run_filter_drops_disabled_abilities_and_keeps_the_order() -> void:
	var options: Array[AbilityUpgradeOption] = [
		_double_shot, _unlock_flame_cloak, _cooldown_upgrade
	]

	var result := LevelUpChoices.filter_for_run(
		options, [DungeonAbility.Id.FLAME_CLOAK], [] as Array[StringName], false
	)

	assert_eq(result, [_double_shot, _cooldown_upgrade] as Array[AbilityUpgradeOption])


func test_with_only_special_the_run_filter_keeps_only_legendary_and_fusion() -> void:
	_double_shot.rarity = UpgradeRarity.Rarity.LEGENDARY
	_cooldown_upgrade.rarity = UpgradeRarity.Rarity.RARE
	var options: Array[AbilityUpgradeOption] = [_double_shot, _cooldown_upgrade]

	var result := LevelUpChoices.filter_for_run(options, [], [] as Array[StringName], true)

	assert_eq(result, [_double_shot] as Array[AbilityUpgradeOption])
