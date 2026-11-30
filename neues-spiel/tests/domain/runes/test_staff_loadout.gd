extends GutTest

# Neu (PRD Stäbe/Runen/Passivbaum 5.6, Etappe 3): `StaffLoadout` aus dem Stab im aktiven Raster und
# was die Runen an der Fertigkeit ändern. Erwartete Werte aus der Runen-Config (PRD 5.4) mit dem
# Feuerball der Tests: Grundschaden 10, Abklingzeit 500 ms, Geschosstempo 700.

const STAFF_ID: String = "staff-1"

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


## Die Runen als Satz: ["pierce", 2] je Platz in dieser Reihenfolge.
func _rune_set(runes: Array, skill_id: StringName = &"fireball") -> StaffRuneSet:
	var supports: Dictionary[int, SocketedRune] = {}
	for slot_index in runes.size():
		supports[slot_index] = SocketedRune.create(
			StringName(runes[slot_index][0]), runes[slot_index][1]
		)
	return StaffRuneSet.create(skill_id, supports)


## Der Aufbau des Knochenzepters (3 Plätze) ohne seine Eigenschaft, damit nur die Runen zählen.
func _loadout(runes: Array, content: GameContent = null) -> StaffLoadout:
	var used_content := _content if content == null else content
	var staff := used_content.get_item("deathknight_staff").duplicate() as StaffItemDef
	staff.staff_trait = null
	staff.support_slot_count = 3
	var outcome := StaffLoadout.build(
		staff, ItemQuality.Tier.NORMAL, _rune_set(runes), used_content
	)
	assert_true(outcome.is_ok, outcome.message)
	return outcome as StaffLoadout


## Was vom Schaden bleibt, wenn diese Rune auf dieser Stufe ihren Schadens-Preis nimmt (0,7 bei
## −30 %); der Preis kommt aus der Config (Etappe 9 hat ihn in der Simulation eingestellt).
func _after_price(rune_id: StringName, level: int) -> float:
	return 1.0 - _content.runes.get_support_rune(rune_id).get_damage_cost_percent(level) / 100.0


func _stats(runes: Array) -> EffectiveAbilityStats:
	return AbilityStats.compute(
		AbilityStatsFixture.build_fireball(),
		AbilityStatsFixture.build_baseline_stats(),
		[] as Array[AbilityUpgradeEffect],
		_content.dungeon.dungeon_config.upgrade_limits,
		_loadout(runes).effects
	)


func _from_grid(active_ids: Array, storage_ids: Array, staff_runes: StaffRunes) -> Outcome:
	var active: Array[GridItemEntry] = []
	for index in active_ids.size():
		active.append(GridItemEntry.create("active-%d" % index, active_ids[index], index, 0, 0))
	var storage: Array[GridItemEntry] = []
	for index in storage_ids.size():
		storage.append(GridItemEntry.create("stored-%d" % index, storage_ids[index], index, 0, 0))
	var no_qualities: Dictionary[String, int] = {}
	return StaffLoadout.from_active_grid(
		ItemHoldings.create(active, storage), staff_runes, no_qualities, _content
	)


func test_without_a_staff_in_the_active_grid_there_is_no_loadout() -> void:
	var runes := StaffRunes.create({"stored-0": _rune_set([])})

	var outcome := _from_grid(["iron_hat"], ["novice_staff"], runes)

	assert_eq(outcome.code, ErrorCodes.RUN_NO_STAFF)
	assert_eq(outcome.message, "Lege einen Stab mit einer Fertigkeits-Rune ins aktive Raster.")


func test_a_staff_without_a_skill_rune_gives_no_loadout() -> void:
	var outcome := _from_grid(["novice_staff"], [], StaffRunes.create_empty())

	assert_eq(outcome.code, ErrorCodes.RUN_NO_SKILL_RUNE)
	assert_eq(outcome.message, "Lege einen Stab mit einer Fertigkeits-Rune ins aktive Raster.")


func test_the_active_staff_with_its_skill_rune_is_the_loadout() -> void:
	var runes := StaffRunes.create({"active-1": _rune_set([["pierce", 1]])})

	var loadout := _from_grid(["iron_hat", "novice_staff"], [], runes) as StaffLoadout

	assert_eq(loadout.staff.id, "novice_staff")
	assert_eq(loadout.staff_instance_id, "active-1")
	assert_eq(loadout.skill_rune.id, &"fireball")
	assert_eq(loadout.get_start_ability_id(), DungeonAbility.BASE_ABILITY)
	assert_eq(loadout.runes.size(), 1)
	assert_eq(loadout.runes[0].rune.id, &"pierce")
	assert_true(loadout.runes[0].is_active)


func test_a_staff_without_support_runes_changes_nothing() -> void:
	var loadout := _loadout([])
	var stats := _stats([])

	assert_true(loadout.effects.is_empty())
	assert_almost_eq(stats.damage_per_hit, 10.0, 0.000001)
	assert_almost_eq(stats.cooldown_ms, 500.0, 0.000001)
	assert_eq(stats.projectiles.size(), 1)
	assert_almost_eq(loadout.power_dps_factor, 1.0, 0.000001)
	assert_almost_eq(loadout.power_ehp_factor, 1.0, 0.000001)


func test_multi_projectile_adds_shots_and_costs_damage() -> void:
	# Stufe 1: +2 Geschosse; Stufe 2 und 3: +4. Jedes Geschoss macht weniger Schaden (der Preis).
	var expected_counts: Dictionary[int, int] = {1: 3, 2: 5, 3: 5}
	for level in expected_counts:
		var stats := _stats([["multi_projectile", level]])
		assert_eq(stats.projectiles.size(), expected_counts[level], "Stufe %d" % level)
		assert_almost_eq(
			stats.damage_per_hit,
			10.0 * _after_price(&"multi_projectile", level),
			0.000001,
			"Stufe %d" % level
		)
		assert_lt(stats.damage_per_hit, 10.0, "Mehrfachprojektile hat einen Preis")
		assert_almost_eq(stats.cooldown_ms, 500.0, 0.000001)


func test_pierce_goes_through_more_enemies_and_costs_damage() -> void:
	# Etappe 9: In der Simulation war Durchbohren ohne Preis weit über dem Zielwert.
	for level: int in [1, 2, 3]:
		var stats := _stats([["pierce", level]])
		assert_eq(stats.pierce_hit_limit, level)
		assert_almost_eq(stats.damage_per_hit, 10.0 * _after_price(&"pierce", level), 0.000001)


func test_fire_ring_adds_directions_and_costs_damage() -> void:
	# Stufe 1: 2 weitere Richtungen; Stufe 2: 4; Stufe 3: 7. Jedes Geschoss macht weniger Schaden.
	var expected_counts: Dictionary[int, int] = {1: 3, 2: 5, 3: 8}
	for level in expected_counts:
		var stats := _stats([["fire_ring", level]])
		assert_eq(stats.projectiles.size(), expected_counts[level], "Stufe %d" % level)
		assert_almost_eq(
			stats.damage_per_hit,
			10.0 * _after_price(&"fire_ring", level),
			0.000001,
			"Stufe %d" % level
		)


func test_burst_explodes_on_impact() -> void:
	var radii: Dictionary[int, float] = {1: 60.0, 2: 75.0, 3: 90.0}
	for level in radii:
		var stats := _stats([["burst", level]])
		assert_almost_eq(stats.explosion_radius_px, radii[level], 0.000001)
		assert_almost_eq(stats.explosion_damage_multiplier, 0.5, 0.000001)
		# Etappe 9: Auch Glutbersten hat einen Schadens-Preis.
		assert_almost_eq(stats.damage_per_hit, 10.0 * _after_price(&"burst", level), 0.000001)


func test_swift_projectiles_are_faster_and_stronger() -> void:
	# +30 % Tempo und +8 % Schaden, +45 % und +14 %, +60 % und +20 %.
	var expected: Dictionary[int, Array] = {1: [910.0, 10.8], 2: [1015.0, 11.4], 3: [1120.0, 12.0]}
	for level in expected:
		var stats := _stats([["swift_projectiles", level]])
		assert_almost_eq(stats.projectile_speed_px, expected[level][0], 0.0001, "Stufe %d" % level)
		assert_almost_eq(stats.damage_per_hit, expected[level][1], 0.000001, "Stufe %d" % level)


func test_heavy_ember_hits_harder_and_reloads_longer() -> void:
	# +30 % Schaden und +15 % Abklingzeit, +45 % und +20 %, +60 % und +25 %.
	var expected: Dictionary[int, Array] = {1: [13.0, 575.0], 2: [14.5, 600.0], 3: [16.0, 625.0]}
	for level in expected:
		var stats := _stats([["heavy_ember", level]])
		assert_almost_eq(stats.damage_per_hit, expected[level][0], 0.000001, "Stufe %d" % level)
		assert_almost_eq(stats.cooldown_ms, expected[level][1], 0.0001, "Stufe %d" % level)


func test_rapid_fire_reloads_faster_and_hits_weaker() -> void:
	# −20 %, −30 %, −40 % Abklingzeit; dafür weniger Schaden (der Preis aus der Config).
	var expected_cooldowns: Dictionary[int, float] = {1: 400.0, 2: 350.0, 3: 300.0}
	for level in expected_cooldowns:
		var stats := _stats([["rapid_fire", level]])
		assert_almost_eq(
			stats.damage_per_hit,
			10.0 * _after_price(&"rapid_fire", level),
			0.000001,
			"Stufe %d" % level
		)
		assert_almost_eq(stats.cooldown_ms, expected_cooldowns[level], 0.0001, "Stufe %d" % level)


func test_several_runes_work_together() -> void:
	# Schwere Glut 1 (+30 %, +15 % Abklingzeit) und Schnellfeuer 1 (−20 % Abklingzeit, dazu sein
	# Schadens-Preis): Der Preis nimmt seinen Anteil vom Schaden samt Zuschlag; Abklingzeit
	# 500 × 0,8 × 1,15 = 460.
	var stats := _stats([["heavy_ember", 1], ["rapid_fire", 1]])

	assert_almost_eq(stats.damage_per_hit, 10.0 * 1.30 * _after_price(&"rapid_fire", 1), 0.000001)
	assert_almost_eq(stats.cooldown_ms, 460.0, 0.0001)


func test_the_prices_of_several_runes_multiply() -> void:
	# Etappe 9: Jede Rune nimmt ihren Anteil von dem, was die anderen übrig lassen. Zusammengezählt
	# wären Mehrfachprojektile 2, Feuerring 3 und Schnellfeuer 3 über 100 % und der Schaden fort.
	var limits := _content.dungeon.dungeon_config.upgrade_limits

	var stats := _stats([["multi_projectile", 2], ["fire_ring", 3], ["rapid_fire", 3]])

	var remaining := (
		_after_price(&"multi_projectile", 2)
		* _after_price(&"fire_ring", 3)
		* _after_price(&"rapid_fire", 3)
	)
	assert_almost_eq(stats.damage_per_hit, 10.0 * remaining, 0.000001)
	assert_gt(remaining, limits.min_damage_factor)


func test_the_limit_of_additional_projectiles_holds_for_runes_together() -> void:
	# Mehrfachprojektile 3 (+4) und Feuerring 3 (+7) wären 11; die Grenze der Upgrades erlaubt
	# 8 zusätzliche Geschosse: erst der Fächer, dann der Ring, bis die Grenze erreicht ist.
	var limits := _content.dungeon.dungeon_config.upgrade_limits

	var stats := _stats([["multi_projectile", 3], ["fire_ring", 3]])

	assert_eq(limits.max_additional_projectiles, 8)
	assert_eq(stats.projectiles.size(), 1 + limits.max_additional_projectiles)
	var angles: Array[float] = []
	for plan in stats.projectiles:
		angles.append(plan.angle_offset_deg)
	assert_eq(angles, [0.0, -20.0, 20.0, -40.0, 40.0, 45.0, -45.0, 90.0, -90.0] as Array[float])


func test_the_runes_take_effect_in_the_order_of_their_slots() -> void:
	var loadout := _loadout([["burst", 1], ["pierce", 3]])

	assert_eq(loadout.runes[0].rune.id, &"burst")
	assert_eq(loadout.runes[1].rune.id, &"pierce")
	assert_true(loadout.effects[0] is ExplosionOnImpactEffect)
	assert_true(loadout.effects[1] is PiercingEffect)


func test_a_rune_that_does_not_fit_the_skill_stays_in_the_staff_but_does_nothing() -> void:
	# Ohne das Tag Projektil passen die Geschoss-Runen nicht mehr; Schwere Glut passt zu allem.
	var content := _content.duplicate() as GameContent
	content.dungeon = content.dungeon.duplicate() as DungeonContent
	content.dungeon.abilities = content.dungeon.abilities.duplicate() as DungeonAbilitiesConfig
	content.dungeon.abilities.fireball = (
		content.dungeon.abilities.fireball.duplicate() as AbilityDef
	)
	content.dungeon.abilities.fireball.traits = AbilityTraits.new()
	content.dungeon.abilities.fireball.traits.tags = AbilityTag.Tag.FIRE

	var loadout := _loadout([["pierce", 3], ["heavy_ember", 1]], content)

	assert_eq(loadout.runes.size(), 2)
	assert_false(loadout.runes[0].is_active)
	assert_true(loadout.runes[1].is_active)
	var tally := AbilityEffectTally.from_effects(loadout.effects)
	assert_eq(tally.pierce_hit_limit, 0)
	assert_almost_eq(tally.damage_bonus_percent, 30.0, 0.000001)
	assert_almost_eq(
		loadout.power_dps_factor,
		_content.runes.get_support_rune(&"heavy_ember").get_power_dps_factor(1),
		0.000001,
		"nur die wirkende Rune zählt"
	)


func test_the_power_factor_is_the_product_of_the_working_runes() -> void:
	# Die gemessenen Faktoren aus der Config (Zielwerte je Stufe: 1,10 / 1,18 / 1,28, PRD 9.2).
	var loadout := _loadout([["pierce", 1], ["burst", 2], ["heavy_ember", 3]])

	var runes := _content.runes
	var expected := (
		runes.get_support_rune(&"pierce").get_power_dps_factor(1)
		* runes.get_support_rune(&"burst").get_power_dps_factor(2)
		* runes.get_support_rune(&"heavy_ember").get_power_dps_factor(3)
	)
	assert_almost_eq(loadout.power_dps_factor, expected, 0.000001)
	assert_gt(expected, 1.5)
	assert_almost_eq(loadout.power_ehp_factor, 1.0, 0.000001)


func test_the_trait_of_the_staff_counts_for_the_power() -> void:
	var staff := _content.get_item("warlock_staff") as StaffItemDef

	var loadout := (
		StaffLoadout.build(staff, ItemQuality.Tier.NORMAL, _rune_set([]), _content) as StaffLoadout
	)

	assert_almost_eq(loadout.power_dps_factor, staff.staff_trait.power_dps_factor, 0.000001)
