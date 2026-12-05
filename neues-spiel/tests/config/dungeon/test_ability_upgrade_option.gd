extends GutTest

# Zu `AbilityUpgradeOption` (abilityUpgradeTypes.ts, TheIdle) gibt es in der Referenz keinen
# eigenen Test; die Auswahl (`selectLevelUpChoices`) und der Dev-Filter haben ihre in
# `test_level_up_choices.gd`. Hier: Pflichtfelder, `validate()`, wem eine Option gilt. Was die
# Referenz als `appliesToAbilityId: string | "any"` schreibt, ist hier ein Enum (Regel 4).


func _build_option(option_scope: AbilityUpgradeOption.Scope) -> AbilityUpgradeOption:
	var piercing := PiercingEffect.new()
	piercing.additional_hits = 1
	var option := AbilityUpgradeOption.new()
	option.id = "fireball_piercing"
	option.label = "Durchschlag"
	option.description = "Der Feuerball durchschlägt einen zusätzlichen Gegner."
	option.scope = option_scope
	option.effect = piercing
	return option


func _problems_of(option: AbilityUpgradeOption) -> String:
	return " ".join(option.validate())


func test_a_complete_option_is_valid() -> void:
	assert_eq(_build_option(AbilityUpgradeOption.Scope.FIREBALL).validate(), [] as Array[String])


func test_a_fresh_option_is_invalid() -> void:
	assert_false(AbilityUpgradeOption.new().validate().is_empty())


func test_a_missing_id_label_or_description_is_reported() -> void:
	for property_name: String in ["id", "label", "description"]:
		var option := _build_option(AbilityUpgradeOption.Scope.ANY)
		option.set(property_name, "")

		assert_string_contains(_problems_of(option), property_name)


func test_an_unset_scope_is_reported() -> void:
	var option := _build_option(AbilityUpgradeOption.Scope.UNSET)

	assert_string_contains(_problems_of(option), "scope")


func test_a_missing_effect_is_reported() -> void:
	var option := _build_option(AbilityUpgradeOption.Scope.ANY)
	option.effect = null

	assert_string_contains(_problems_of(option), "effect")


func test_a_problem_of_the_effect_is_reported_with_its_prefix() -> void:
	var option := _build_option(AbilityUpgradeOption.Scope.ANY)
	(option.effect as PiercingEffect).additional_hits = 0

	assert_string_contains(_problems_of(option), "effect: additional_hits")


func test_a_negative_pick_limit_is_reported_but_zero_means_unlimited() -> void:
	var option := _build_option(AbilityUpgradeOption.Scope.ANY)
	assert_eq(option.max_picks_per_run, 0)
	assert_false(option.has_pick_limit())
	assert_eq(option.validate(), [] as Array[String])

	option.max_picks_per_run = 3
	assert_true(option.has_pick_limit())
	assert_eq(option.validate(), [] as Array[String])

	option.max_picks_per_run = -1
	assert_string_contains(_problems_of(option), "max_picks_per_run")


func test_an_option_may_require_another_but_not_itself() -> void:
	var option := _build_option(AbilityUpgradeOption.Scope.ANY)
	assert_false(option.has_requirement())

	option.requires_upgrade_id = "unlock_flame_cloak"
	assert_true(option.has_requirement())
	assert_eq(option.validate(), [] as Array[String])

	option.requires_upgrade_id = option.id
	assert_string_contains(_problems_of(option), "requires_upgrade_id")


func test_an_option_for_any_ability_applies_to_each_but_is_scoped_to_none() -> void:
	var option := _build_option(AbilityUpgradeOption.Scope.ANY)

	for ability_id: DungeonAbility.Id in DungeonAbility.Id.values():
		assert_true(option.applies_to(ability_id), DungeonAbility.get_key_name(ability_id))
		assert_false(option.is_scoped_to(ability_id), DungeonAbility.get_key_name(ability_id))


func test_an_option_for_one_ability_applies_to_that_ability_only() -> void:
	var scopes: Dictionary[AbilityUpgradeOption.Scope, DungeonAbility.Id] = {
		AbilityUpgradeOption.Scope.FIREBALL: DungeonAbility.Id.FIREBALL,
		AbilityUpgradeOption.Scope.FIREWAVE: DungeonAbility.Id.FIREWAVE,
		AbilityUpgradeOption.Scope.FLAME_CLOAK: DungeonAbility.Id.FLAME_CLOAK,
		AbilityUpgradeOption.Scope.METEOR_SHOWER: DungeonAbility.Id.METEOR_SHOWER,
		AbilityUpgradeOption.Scope.CHAIN_LIGHTNING: DungeonAbility.Id.CHAIN_LIGHTNING,
		AbilityUpgradeOption.Scope.PULSE: DungeonAbility.Id.PULSE,
		AbilityUpgradeOption.Scope.FROST_LANCE: DungeonAbility.Id.FROST_LANCE,
		AbilityUpgradeOption.Scope.EMBER_BEAM: DungeonAbility.Id.EMBER_BEAM,
		AbilityUpgradeOption.Scope.EMBER_SPIRITS: DungeonAbility.Id.EMBER_SPIRITS,
		AbilityUpgradeOption.Scope.RUNE_MINE: DungeonAbility.Id.RUNE_MINE,
	}

	for option_scope in scopes:
		var option := _build_option(option_scope)
		for ability_id: DungeonAbility.Id in DungeonAbility.Id.values():
			var expected := ability_id == scopes[option_scope]
			assert_eq(option.applies_to(ability_id), expected, "%s" % option_scope)
			assert_eq(option.is_scoped_to(ability_id), expected, "%s" % option_scope)


func test_an_option_for_the_start_spell_applies_to_each_ability_that_can_be_one() -> void:
	# Neu (PRD Kettenblitz 4.1): `START_SPELL` gilt für den Start-Zauber des Laufs, was immer er ist.
	var option := _build_option(AbilityUpgradeOption.Scope.START_SPELL)

	for ability_id: DungeonAbility.Id in DungeonAbility.Id.values():
		var expected := DungeonAbility.can_be_start_spell(ability_id)
		assert_eq(option.applies_to(ability_id), expected, DungeonAbility.get_key_name(ability_id))
		assert_eq(
			option.is_scoped_to(ability_id), expected, DungeonAbility.get_key_name(ability_id)
		)
	assert_true(option.applies_to(DungeonAbility.Id.FIREBALL))
	assert_false(option.applies_to(DungeonAbility.Id.FIREWAVE))


func test_the_scopes_keep_their_numbers_because_the_configs_store_numbers() -> void:
	# Neue Geltungen kommen ans Ende (Kettenblitz: PRD Talentbäume der Zauber, Etappe 4).
	assert_eq(AbilityUpgradeOption.Scope.START_SPELL, 9)
	assert_eq(AbilityUpgradeOption.Scope.CHAIN_LIGHTNING, 10)
	assert_eq(AbilityUpgradeOption.Scope.PULSE, 11)
	assert_eq(AbilityUpgradeOption.Scope.FROST_LANCE, 12)
	assert_eq(AbilityUpgradeOption.Scope.EMBER_BEAM, 13)
	assert_eq(AbilityUpgradeOption.Scope.EMBER_SPIRITS, 14)
	assert_eq(AbilityUpgradeOption.Scope.RUNE_MINE, 15)
	assert_eq(AbilityUpgradeOption.Scope.FIREBALL, 2)


# Seltenheit, Voraussetzungen und Verschmelzung (PRD Fähigkeiten-Upgrades 4.2)


func test_a_new_option_is_common_with_weight_one_and_no_requirements() -> void:
	var option := _build_option(AbilityUpgradeOption.Scope.FIREBALL)

	assert_eq(option.rarity, UpgradeRarity.Rarity.COMMON)
	assert_eq(option.weight, 1.0)
	assert_eq(option.required_tags, 0)
	assert_eq(option.min_player_level, 1)
	assert_false(option.is_fusion())


func test_a_weight_of_zero_or_a_level_below_one_is_rejected() -> void:
	var option := _build_option(AbilityUpgradeOption.Scope.FIREBALL)
	option.weight = 0.0
	option.min_player_level = 0

	assert_string_contains(_problems_of(option), "weight")
	assert_string_contains(_problems_of(option), "min_player_level")


func test_a_fusion_needs_requirements_and_only_a_fusion_may_have_them() -> void:
	var fusion := _build_option(AbilityUpgradeOption.Scope.ANY)
	fusion.rarity = UpgradeRarity.Rarity.FUSION

	assert_string_contains(_problems_of(fusion), "fusion_requires_ids fehlt")

	fusion.fusion_requires_ids = PackedStringArray(["a", "b"])
	assert_eq(fusion.validate(), [] as Array[String])

	var common := _build_option(AbilityUpgradeOption.Scope.ANY)
	common.fusion_requires_ids = PackedStringArray(["a"])
	assert_string_contains(_problems_of(common), "nur für die Seltenheit Verschmelzung")


# Wirkung je Stufe


func test_without_later_effects_the_same_effect_works_on_every_stack() -> void:
	var option := _build_option(AbilityUpgradeOption.Scope.FIREBALL)

	assert_eq(option.get_effect_for_stack(1), option.effect)
	assert_eq(option.get_effect_for_stack(4), option.effect)


func test_later_effects_take_over_from_the_second_stack_and_the_last_one_repeats() -> void:
	var option := _build_option(AbilityUpgradeOption.Scope.FIREBALL)
	var second := DamageBonusEffect.new()
	var third := DamageBonusEffect.new()
	option.later_stack_effects = [second, third] as Array[AbilityUpgradeEffect]

	assert_eq(option.get_effect_for_stack(1), option.effect)
	assert_eq(option.get_effect_for_stack(2), second)
	assert_eq(option.get_effect_for_stack(3), third)
	assert_eq(option.get_effect_for_stack(5), third)


func test_the_problems_of_a_later_effect_are_reported_with_its_index() -> void:
	var option := _build_option(AbilityUpgradeOption.Scope.FIREBALL)
	option.later_stack_effects = [DamageBonusEffect.new(), null] as Array[AbilityUpgradeEffect]

	var problems := _problems_of(option)

	assert_string_contains(problems, "later_stack_effects[0]: percent")
	assert_string_contains(problems, "later_stack_effects[1] fehlt")


func test_a_transformation_needs_the_option_it_transforms() -> void:
	var transformation := UpgradeRollFixture.transformation("wave_t0", "")
	transformation.effect.set("percent", 5.0)

	var problems := transformation.validate()

	assert_eq(problems.size(), 1)
	assert_string_contains(problems[0], "transforms_option_id fehlt")


func test_only_a_transformation_may_name_an_option_to_transform() -> void:
	var option := UpgradeRollFixture.option("plain")
	option.effect.set("percent", 5.0)
	option.transforms_option_id = "wave"

	var problems := option.validate()

	assert_eq(problems.size(), 1)
	assert_string_contains(problems[0], "nur für die Seltenheit Wandlung")
