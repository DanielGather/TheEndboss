extends GutTest

# Zu abilityUpgradeTypes.ts (TheIdle, features/dungeon/model/) gibt es in der Referenz keinen Test;
# alle Tests sind neu. Die Union `AbilityUpgradeEffect` mit 12 Varianten ist hier eine abstrakte
# Basis mit einer Klasse je Effekt-Art (Regel 4): Jede Klasse hat nur ihre Pflichtfelder und prüft
# sich selbst. Eine frische Resource ist nie gültig (Pflichtfeld ohne Sonderwert, PATTERNS 12).
# Wie die Effekte wirken, prüfen `test_ability_stats.gd` und die Tests der Fähigkeiten.


func _problems_of(effect: AbilityUpgradeEffect) -> String:
	return " ".join(effect.validate())


func _build_ring(tiers: Array[PackedFloat64Array], multiplier: float) -> DirectionalRingEffect:
	var ring := DirectionalRingEffect.new()
	ring.tier_angles_deg = tiers
	ring.damage_multiplier = multiplier
	return ring


func test_a_fresh_effect_of_every_kind_is_invalid() -> void:
	var fresh_effects: Array[AbilityUpgradeEffect] = [
		AdditionalProjectilesEffect.new(),
		CooldownReductionEffect.new(),
		DamageBonusEffect.new(),
		FlatDamageBonusEffect.new(),
		DirectionalRingEffect.new(),
		PiercingEffect.new(),
		ExplosionOnImpactEffect.new(),
		UnlockAbilityEffect.new(),
		FlameCloakRadiusBoostEffect.new(),
		MeteorShowerExtraStrikesEffect.new(),
		MeteorShowerRadiusBoostEffect.new(),
		MeteorShowerDamageBoostEffect.new(),
	]

	assert_eq(fresh_effects.size(), 12)
	for effect in fresh_effects:
		assert_false(effect.validate().is_empty(), "%s" % effect.get_script().get_global_name())


func test_additional_projectiles_need_a_count_an_angle_and_a_damage_factor() -> void:
	var effect := AdditionalProjectilesEffect.new()
	effect.count = 2
	effect.angle_offset_deg = 30.0
	effect.damage_multiplier = 1.0

	assert_eq(effect.validate(), [] as Array[String])

	effect.count = 0
	assert_string_contains(_problems_of(effect), "count")
	effect.count = 2
	effect.angle_offset_deg = 0.0
	assert_string_contains(_problems_of(effect), "angle_offset_deg")
	effect.angle_offset_deg = 30.0
	effect.damage_multiplier = 0.0
	assert_string_contains(_problems_of(effect), "damage_multiplier")
	effect.damage_multiplier = NAN
	assert_string_contains(_problems_of(effect), "damage_multiplier")


func test_percent_effects_accept_up_to_100_percent_and_reject_zero_negative_or_more() -> void:
	var percent_effects: Array[AbilityUpgradeEffect] = [
		CooldownReductionEffect.new(),
		# `DamageBonusEffect` trägt auch Abzüge und hat seinen eigenen Test.
		FlameCloakRadiusBoostEffect.new(),
		MeteorShowerRadiusBoostEffect.new(),
		MeteorShowerDamageBoostEffect.new(),
	]

	for effect in percent_effects:
		var label: String = effect.get_script().get_global_name()
		effect.set("percent", 5.0)
		assert_eq(effect.validate(), [] as Array[String], label)
		effect.set("percent", 100.0)
		assert_eq(effect.validate(), [] as Array[String], "%s 100" % label)
		for invalid_percent: float in [0.0, -1.0, 100.5, NAN, INF]:
			effect.set("percent", invalid_percent)
			assert_string_contains(
				_problems_of(effect), "percent", "%s %s" % [label, invalid_percent]
			)


func test_a_flat_damage_bonus_needs_a_positive_amount() -> void:
	var effect := FlatDamageBonusEffect.new()
	effect.amount = 0.5
	assert_eq(effect.validate(), [] as Array[String])

	for invalid_amount: float in [0.0, -0.5, NAN, INF]:
		effect.amount = invalid_amount
		assert_string_contains(_problems_of(effect), "amount", "%s" % invalid_amount)


func test_piercing_and_extra_strikes_need_at_least_one() -> void:
	var piercing := PiercingEffect.new()
	piercing.additional_hits = 1
	assert_eq(piercing.validate(), [] as Array[String])
	piercing.additional_hits = 0
	assert_string_contains(_problems_of(piercing), "additional_hits")

	var extra_strikes := MeteorShowerExtraStrikesEffect.new()
	extra_strikes.count = 2
	assert_eq(extra_strikes.validate(), [] as Array[String])
	extra_strikes.count = 0
	assert_string_contains(_problems_of(extra_strikes), "count")


func test_an_explosion_needs_a_radius_and_a_damage_factor() -> void:
	var effect := ExplosionOnImpactEffect.new()
	effect.radius_px = 80.0
	effect.damage_multiplier = 0.6
	assert_eq(effect.validate(), [] as Array[String])

	effect.radius_px = 0.0
	assert_string_contains(_problems_of(effect), "radius_px")
	effect.radius_px = 80.0
	for invalid_multiplier: float in [0.0, -0.1]:
		effect.damage_multiplier = invalid_multiplier
		assert_string_contains(_problems_of(effect), "damage_multiplier", "%s" % invalid_multiplier)


func test_a_ring_needs_tiers_with_angles_and_a_damage_factor() -> void:
	var tiers: Array[PackedFloat64Array] = [
		PackedFloat64Array([45.0, -45.0]), PackedFloat64Array([180.0])
	]
	assert_eq(_build_ring(tiers, 1.0).validate(), [] as Array[String])

	var no_tiers: Array[PackedFloat64Array] = []
	assert_string_contains(_problems_of(_build_ring(no_tiers, 1.0)), "tier_angles_deg")
	var empty_tier: Array[PackedFloat64Array] = [PackedFloat64Array([45.0]), PackedFloat64Array()]
	assert_string_contains(_problems_of(_build_ring(empty_tier, 1.0)), "tier_angles_deg[1]")
	var bad_angle: Array[PackedFloat64Array] = [PackedFloat64Array([45.0, NAN])]
	assert_string_contains(_problems_of(_build_ring(bad_angle, 1.0)), "tier_angles_deg[0]")
	assert_string_contains(_problems_of(_build_ring(tiers, 0.0)), "damage_multiplier")


func test_an_unlock_effect_needs_an_ability_and_names_the_unlocked_one() -> void:
	var effect := UnlockAbilityEffect.new()
	assert_string_contains(_problems_of(effect), "ability")

	var expected_abilities: Dictionary[UnlockAbilityEffect.Unlockable, DungeonAbility.Id] = {
		UnlockAbilityEffect.Unlockable.FIREWAVE: DungeonAbility.Id.FIREWAVE,
		UnlockAbilityEffect.Unlockable.FLAME_CLOAK: DungeonAbility.Id.FLAME_CLOAK,
		UnlockAbilityEffect.Unlockable.METEOR_SHOWER: DungeonAbility.Id.METEOR_SHOWER,
	}
	for unlockable in expected_abilities:
		effect.ability = unlockable
		assert_eq(effect.validate(), [] as Array[String])
		assert_eq(effect.get_unlocked_ability(), expected_abilities[unlockable])


func test_the_fireball_cannot_be_unlocked() -> void:
	# Er ist von Anfang an aktiv: Der Wert fehlt im Enum, nicht in einer Prüfung (Regel 4).
	assert_false("FIREBALL" in UnlockAbilityEffect.Unlockable.keys())


func test_only_the_unlock_effect_unlocks_something() -> void:
	var unlock := UnlockAbilityEffect.new()
	unlock.ability = UnlockAbilityEffect.Unlockable.FLAME_CLOAK
	var piercing := PiercingEffect.new()
	piercing.additional_hits = 1

	assert_true(unlock.unlocks(DungeonAbility.Id.FLAME_CLOAK))
	assert_false(unlock.unlocks(DungeonAbility.Id.FIREWAVE))
	assert_false(piercing.unlocks(DungeonAbility.Id.FLAME_CLOAK))


func test_a_ring_tier_with_several_invalid_angles_is_reported_once() -> void:
	var tiers: Array[PackedFloat64Array] = [PackedFloat64Array([NAN, INF, -INF])]

	var problems := _build_ring(tiers, 1.0).validate()

	assert_eq(problems.size(), 1, "%s" % [problems])


func test_an_unlock_effect_without_an_ability_unlocks_nothing() -> void:
	var effect := UnlockAbilityEffect.new()
	var tally := AbilityEffectTally.new()

	effect.accumulate_into(tally)

	for ability_id: DungeonAbility.Id in DungeonAbility.Id.values():
		assert_false(effect.unlocks(ability_id), DungeonAbility.get_key_name(ability_id))
	assert_eq(tally.unlocked_abilities.size(), 0)
