extends GutTest

# Zu computeEffectiveAbilityStats.ts (TheIdle) gehört die Schleife, die jeden Effekt nach seinem
# `type` ausliest (`if effect.type === ...`). Hier trägt jeder Effekt sich selbst in eine
# `AbilityEffectTally` ein (`accumulate_into`), die Berechnungen lesen nur die Summe. Alle Tests
# sind neu; die Regeln (Prozente addieren sich, der erste Stapel gibt Winkel und Faktor vor, die
# Abklingzeit multipliziert sich) stammen aus den Kommentaren und Tests der Referenz.


func _tally_of(effects: Array[AbilityUpgradeEffect]) -> AbilityEffectTally:
	return AbilityEffectTally.from_effects(effects)


func _build_projectiles(count: int, angle_deg: float, multiplier: float) -> AbilityUpgradeEffect:
	var effect := AdditionalProjectilesEffect.new()
	effect.count = count
	effect.angle_offset_deg = angle_deg
	effect.damage_multiplier = multiplier
	return effect


func _build_percent_effect(effect: AbilityUpgradeEffect, percent: float) -> AbilityUpgradeEffect:
	effect.set("percent", percent)
	return effect


func test_no_effects_leave_every_value_neutral() -> void:
	var tally := _tally_of([] as Array[AbilityUpgradeEffect])

	assert_eq(tally.cooldown_multiplier, 1.0)
	assert_eq(tally.damage_bonus_percent, 0.0)
	assert_eq(tally.flat_damage_bonus, 0.0)
	assert_eq(tally.extra_projectile_count, 0)
	assert_eq(tally.ring_tier_count, 0)
	assert_eq(tally.pierce_hit_limit, 0)
	assert_eq(tally.explosion_radius_px, 0.0)
	assert_eq(tally.unlocked_abilities, [] as Array[DungeonAbility.Id])
	assert_eq(tally.flame_cloak_radius_bonus_percent, 0.0)
	assert_eq(tally.meteor_extra_strikes, 0)
	assert_eq(tally.meteor_radius_bonus_percent, 0.0)
	assert_eq(tally.meteor_damage_bonus_percent, 0.0)


func test_cooldown_reductions_multiply_and_damage_bonuses_add() -> void:
	var cooldown := _build_percent_effect(CooldownReductionEffect.new(), 50.0)
	var damage := _build_percent_effect(DamageBonusEffect.new(), 5.0)

	var tally := _tally_of([cooldown, cooldown, damage, damage] as Array[AbilityUpgradeEffect])

	assert_almost_eq(tally.cooldown_multiplier, 0.25, 0.0000001)
	assert_almost_eq(tally.damage_bonus_percent, 10.0, 0.0000001)


func test_flat_damage_bonuses_add_up() -> void:
	var flat := FlatDamageBonusEffect.new()
	flat.amount = 0.5

	var tally := _tally_of([flat, flat] as Array[AbilityUpgradeEffect])

	assert_almost_eq(tally.flat_damage_bonus, 1.0, 0.0000001)


func test_additional_projectiles_add_their_counts_and_the_first_stack_sets_angle_and_factor(
) -> void:
	var first := _build_projectiles(2, 30.0, 1.5)
	var second := _build_projectiles(3, 50.0, 2.0)

	var tally := _tally_of([first, second] as Array[AbilityUpgradeEffect])

	assert_eq(tally.extra_projectile_count, 5)
	assert_eq(tally.extra_projectile_angle_deg, 30.0)
	assert_eq(tally.extra_projectile_damage_multiplier, 1.5)


func test_each_ring_pick_adds_a_tier_and_the_first_stack_sets_the_table_and_factor() -> void:
	var first_table: Array[PackedFloat64Array] = [PackedFloat64Array([45.0, -45.0])]
	var second_table: Array[PackedFloat64Array] = [PackedFloat64Array([10.0])]
	var first := DirectionalRingEffect.new()
	first.tier_angles_deg = first_table
	first.damage_multiplier = 1.5
	var second := DirectionalRingEffect.new()
	second.tier_angles_deg = second_table
	second.damage_multiplier = 3.0

	var tally := _tally_of([first, second] as Array[AbilityUpgradeEffect])

	assert_eq(tally.ring_tier_count, 2)
	assert_eq(tally.ring_tier_angles_deg, first_table)
	assert_eq(tally.ring_damage_multiplier, 1.5)


func test_piercing_hits_add_up() -> void:
	var piercing := PiercingEffect.new()
	piercing.additional_hits = 1

	assert_eq(_tally_of([piercing, piercing] as Array[AbilityUpgradeEffect]).pierce_hit_limit, 2)


func test_the_first_explosion_sets_radius_and_factor() -> void:
	var first := ExplosionOnImpactEffect.new()
	first.radius_px = 80.0
	first.damage_multiplier = 0.6
	var second := ExplosionOnImpactEffect.new()
	second.radius_px = 200.0
	second.damage_multiplier = 2.0

	var tally := _tally_of([first, second] as Array[AbilityUpgradeEffect])

	assert_eq(tally.explosion_radius_px, 80.0)
	assert_eq(tally.explosion_damage_multiplier, 0.6)


func test_unlocks_are_listed_in_the_order_they_were_picked() -> void:
	var cloak := UnlockAbilityEffect.new()
	cloak.ability = UnlockAbilityEffect.Unlockable.FLAME_CLOAK
	var meteors := UnlockAbilityEffect.new()
	meteors.ability = UnlockAbilityEffect.Unlockable.METEOR_SHOWER

	var tally := _tally_of([meteors, cloak] as Array[AbilityUpgradeEffect])

	assert_eq(
		tally.unlocked_abilities,
		[DungeonAbility.Id.METEOR_SHOWER, DungeonAbility.Id.FLAME_CLOAK] as Array[DungeonAbility.Id]
	)


func test_flame_cloak_and_meteor_shower_boosts_add_up_separately() -> void:
	var cloak_radius := _build_percent_effect(FlameCloakRadiusBoostEffect.new(), 15.0)
	var meteor_radius := _build_percent_effect(MeteorShowerRadiusBoostEffect.new(), 20.0)
	var meteor_damage := _build_percent_effect(MeteorShowerDamageBoostEffect.new(), 30.0)
	var extra_strikes := MeteorShowerExtraStrikesEffect.new()
	extra_strikes.count = 2

	var effects: Array[AbilityUpgradeEffect] = [
		cloak_radius,
		cloak_radius,
		meteor_radius,
		meteor_radius,
		meteor_damage,
		meteor_damage,
		extra_strikes,
		extra_strikes,
	]

	var tally := _tally_of(effects)

	assert_almost_eq(tally.flame_cloak_radius_bonus_percent, 30.0, 0.0000001)
	assert_almost_eq(tally.meteor_radius_bonus_percent, 40.0, 0.0000001)
	assert_almost_eq(tally.meteor_damage_bonus_percent, 60.0, 0.0000001)
	assert_eq(tally.meteor_extra_strikes, 4)


func test_an_effect_changes_only_its_own_values() -> void:
	var piercing := PiercingEffect.new()
	piercing.additional_hits = 1

	var tally := _tally_of([piercing] as Array[AbilityUpgradeEffect])

	assert_eq(tally.cooldown_multiplier, 1.0)
	assert_eq(tally.damage_bonus_percent, 0.0)
	assert_eq(tally.extra_projectile_count, 0)
	assert_eq(tally.explosion_radius_px, 0.0)
	assert_eq(tally.meteor_extra_strikes, 0)
