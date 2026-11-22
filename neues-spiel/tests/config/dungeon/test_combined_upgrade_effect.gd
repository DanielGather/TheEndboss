extends GutTest

# Neu (PRD Fähigkeiten-Wandlung 3.4): Eine Stufe mit mehreren Effekten. Alle Teile tragen sich in
# die Summe ein, die Stärke-Zeile verbindet ihre Texte, die Art ist die stärkste der Teile.


func _strikes(count: int) -> MeteorShowerExtraStrikesEffect:
	var effect := MeteorShowerExtraStrikesEffect.new()
	effect.count = count
	return effect


func _radius(percent: float) -> MeteorShowerRadiusBoostEffect:
	var effect := MeteorShowerRadiusBoostEffect.new()
	effect.percent = percent
	return effect


func _damage(percent: float) -> MeteorShowerDamageBoostEffect:
	var effect := MeteorShowerDamageBoostEffect.new()
	effect.percent = percent
	return effect


func _combined(parts: Array[AbilityUpgradeEffect]) -> CombinedUpgradeEffect:
	var effect := CombinedUpgradeEffect.new()
	effect.effects = parts
	return effect


func test_every_part_is_added_to_the_tally() -> void:
	var effect := _combined([_strikes(2), _radius(20.0), _damage(15.0)])

	var tally := AbilityEffectTally.from_effects([effect])

	assert_eq(tally.meteor_extra_strikes, 2)
	assert_eq(tally.meteor_radius_bonus_percent, 20.0)
	assert_eq(tally.meteor_damage_bonus_percent, 15.0)


func test_two_stages_add_up_like_two_single_picks() -> void:
	var first := _combined([_strikes(2), _damage(20.0)])
	var second := _combined([_strikes(2), _damage(20.0)])

	var tally := AbilityEffectTally.from_effects([first, second])

	assert_eq(tally.meteor_extra_strikes, 4)
	assert_eq(tally.meteor_damage_bonus_percent, 40.0)


func test_the_strength_joins_the_texts_of_the_parts() -> void:
	var texts := UpgradeStrengthTexts.new()
	var effect := _combined([_strikes(2), _radius(20.0), _damage(20.0)])

	assert_eq(
		effect.describe_strength(texts), "+2 Meteore je Schauer, +20 % AOE-Radius, +20 % Schaden"
	)


func test_the_kind_is_the_strongest_of_the_parts() -> void:
	var unlock := UnlockAbilityEffect.new()
	unlock.ability = UnlockAbilityEffect.Unlockable.METEOR_SHOWER
	var boosts := _combined([_radius(20.0), _damage(20.0)])
	var with_unlock := _combined([_damage(20.0), unlock])

	assert_eq(boosts.get_kind(), _damage(20.0).get_kind())
	assert_eq(with_unlock.get_kind(), UpgradeKind.Kind.NEW_ABILITY)


func test_a_valid_combination_has_no_problems() -> void:
	assert_eq(_combined([_strikes(2), _damage(20.0)]).validate(), [] as Array[String])


func test_an_empty_combination_is_rejected() -> void:
	var problems := _combined([]).validate()

	assert_eq(problems.size(), 1)
	assert_string_contains(problems[0], "effects")


func test_a_missing_or_invalid_part_is_reported_with_its_index() -> void:
	var problems := _combined([null, _strikes(0)]).validate()

	assert_eq(problems.size(), 2)
	assert_eq(problems[0], "effects[0] fehlt.")
	assert_string_contains(problems[1], "effects[1]: count")
