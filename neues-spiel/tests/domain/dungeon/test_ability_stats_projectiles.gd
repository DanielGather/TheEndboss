extends GutTest

# Portiert aus computeEffectiveAbilityStats.test.ts (TheIdle, features/dungeon/model/), Teil 2 von 3
# (13 der 33 Tests): Doppelschuss, Feuerring, Durchschlag und Explosion. Teil 1 steht in
# `test_ability_stats_damage.gd`, Teil 3 in `test_ability_stats_selection.gd`. Basiswert 100 und
# Grundschaden 10 wie dort (`AbilityStatsFixture`).


func _compute(effects: Array[AbilityUpgradeEffect]) -> EffectiveAbilityStats:
	return AbilityStats.compute(
		AbilityStatsFixture.build_fireball(), AbilityStatsFixture.build_baseline_stats(), effects
	)


func _angles_of(effects: Array[AbilityUpgradeEffect]) -> Array[float]:
	return AbilityStatsFixture.sorted_angles(_compute(effects))


func test_fires_only_the_standard_shot_with_no_additional_projectiles_upgrade() -> void:
	var result := _compute([])

	assert_eq(result.projectiles.size(), 1)
	assert_eq(result.projectiles[0].angle_offset_deg, 0.0)
	assert_eq(result.projectiles[0].damage_multiplier, 1.0)


func test_adds_two_projectiles_at_minus_30_and_plus_30_degrees_for_one_double_shot_stack() -> void:
	var result := _compute([AbilityStatsFixture.build_double_shot()])

	assert_eq(result.projectiles.size(), 3)
	assert_eq(AbilityStatsFixture.sorted_angles(result), [-30.0, 0.0, 30.0] as Array[float])
	for projectile in result.projectiles:
		assert_eq(projectile.damage_multiplier, 1.0)


func test_every_stack_brings_its_own_fan_so_two_stacks_give_the_inner_and_outer_pair() -> void:
	var inner := AbilityStatsFixture.build_double_shot()
	var outer := AbilityStatsFixture.build_double_shot()
	outer.angle_offset_deg = 60.0

	var result := _compute([inner, outer])

	assert_eq(result.projectiles.size(), 5)  # 1 Standard + 4 zusätzliche
	var extra_angles: Array[float] = []
	for angle in AbilityStatsFixture.sorted_angles(result):
		if angle != 0.0:
			extra_angles.append(angle)
	assert_eq(extra_angles, [-60.0, -30.0, 30.0, 60.0] as Array[float])


func test_the_limits_no_longer_cut_additional_projectiles() -> void:
	# PRD Barriere/Schwarzglut/Verderben 6.3 (Daniel): Die Höchstzahl zusätzlicher Geschosse entfällt.
	var effects: Array[AbilityUpgradeEffect] = []
	for angle_deg: float in [10.0, 20.0, 30.0, 40.0, 50.0, 60.0]:
		var fan := AbilityStatsFixture.build_double_shot()
		fan.angle_offset_deg = angle_deg
		effects.append(fan)

	var result := AbilityStats.compute(
		AbilityStatsFixture.build_fireball(),
		AbilityStatsFixture.build_baseline_stats(),
		effects,
		UpgradeLimits.new()
	)

	assert_eq(result.projectiles.size(), 13, "1 Standard + 12 zusätzliche")


func test_also_boosts_additional_double_shot_projectiles_since_their_multiplier_is_relative(
) -> void:
	var result := _compute(
		[AbilityStatsFixture.build_damage_upgrade(), AbilityStatsFixture.build_double_shot()]
	)

	assert_almost_eq(result.damage_per_hit, 10.5, 0.000001)
	for projectile in result.projectiles:
		assert_eq(projectile.damage_multiplier, 1.0)


func test_unlocks_plus_minus_45_degrees_for_one_ring_pick() -> void:
	var result := _compute([AbilityStatsFixture.build_ring()])

	assert_eq(result.projectiles.size(), 3)
	assert_eq(AbilityStatsFixture.sorted_angles(result), [-45.0, 0.0, 45.0] as Array[float])


func test_additionally_unlocks_plus_minus_90_degrees_for_two_ring_picks() -> void:
	var ring := AbilityStatsFixture.build_ring()

	assert_eq(_angles_of([ring, ring]), [-90.0, -45.0, 0.0, 45.0, 90.0] as Array[float])


func test_additionally_unlocks_plus_minus_135_degrees_for_three_ring_picks() -> void:
	var ring := AbilityStatsFixture.build_ring()

	assert_eq(
		_angles_of([ring, ring, ring]),
		[-135.0, -90.0, -45.0, 0.0, 45.0, 90.0, 135.0] as Array[float]
	)


func test_completes_the_full_8_direction_circle_for_four_ring_picks() -> void:
	var ring := AbilityStatsFixture.build_ring()

	var result := _compute([ring, ring, ring, ring])

	assert_eq(
		AbilityStatsFixture.sorted_angles(result),
		[-135.0, -90.0, -45.0, 0.0, 45.0, 90.0, 135.0, 180.0] as Array[float]
	)
	for projectile in result.projectiles:
		assert_eq(projectile.damage_multiplier, 1.0)


func test_combines_ring_and_double_shot_independently_in_the_same_projectile_list() -> void:
	var angles := _angles_of(
		[AbilityStatsFixture.build_ring(), AbilityStatsFixture.build_double_shot()]
	)

	assert_eq(angles, [-45.0, -30.0, 0.0, 30.0, 45.0] as Array[float])


func test_has_no_pierce_or_explosion_by_default() -> void:
	var result := _compute([])

	assert_eq(result.pierce_hit_limit, 0)
	assert_eq(result.explosion_radius_px, 0.0)


func test_grants_one_additional_pierce_hit_per_piercing_pick() -> void:
	assert_eq(_compute([AbilityStatsFixture.build_piercing()]).pierce_hit_limit, 1)


func test_stacks_piercing_additively_across_multiple_picks() -> void:
	var piercing := AbilityStatsFixture.build_piercing()

	assert_eq(_compute([piercing, piercing]).pierce_hit_limit, 2)


func test_applies_the_configured_explosion_radius_and_multiplier_for_one_explosion_pick() -> void:
	var result := _compute([AbilityStatsFixture.build_explosion()])

	assert_eq(result.explosion_radius_px, 80.0)
	assert_eq(result.explosion_damage_multiplier, 0.6)


# --- Zusätze (nicht in der Referenz) ---


func test_the_standard_shot_comes_first_then_the_double_shot_then_the_ring() -> void:
	var result := _compute(
		[AbilityStatsFixture.build_ring(), AbilityStatsFixture.build_double_shot()]
	)

	var angles: Array[float] = []
	for projectile in result.projectiles:
		angles.append(projectile.angle_offset_deg)
	assert_eq(angles, [0.0, -30.0, 30.0, 45.0, -45.0] as Array[float])


func test_a_ring_projectile_carries_the_damage_factor_of_the_ring() -> void:
	var ring := AbilityStatsFixture.build_ring()
	ring.damage_multiplier = 0.5

	var result := _compute([ring])

	assert_eq(result.projectiles[1].damage_multiplier, 0.5)
	assert_eq(result.projectiles[2].damage_multiplier, 0.5)
	assert_eq(result.projectiles[0].damage_multiplier, 1.0)


func test_more_ring_picks_than_tiers_add_no_further_angles() -> void:
	var ring := AbilityStatsFixture.build_ring()

	var result := _compute([ring, ring, ring, ring, ring])

	assert_eq(result.projectiles.size(), 8)


func test_a_single_extra_projectile_goes_to_the_positive_angle() -> void:
	# Die Referenz verteilt genau ein zusätzliches Projektil auf +angle (`totalCount === 1`).
	var single := AbilityStatsFixture.build_double_shot()
	single.count = 1

	assert_eq(_angles_of([single]), [0.0, 30.0] as Array[float])


func test_a_double_shot_projectile_carries_the_damage_factor_of_the_double_shot() -> void:
	var double_shot := AbilityStatsFixture.build_double_shot()
	double_shot.damage_multiplier = 0.5

	var result := _compute([double_shot])

	assert_eq(result.projectiles[0].damage_multiplier, 1.0)
	assert_eq(result.projectiles[1].damage_multiplier, 0.5)
	assert_eq(result.projectiles[2].damage_multiplier, 0.5)
