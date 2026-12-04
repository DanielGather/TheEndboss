extends GutTest

# Neu (PRD Stäbe/Runen/Passivbaum 4.4, Etappe 3a): die drei Stabeigenschaften ohne Kampfcode.
# Lehrmeister (Kupferstab): Runen wirken eine Stufe höher, höchstens Stufe 3. Resonanz (Eisenstab):
# dieselbe Rune darf zweimal stecken, Wirkung und Preis zählen beide Male. Blutpakt (Knochenzepter):
# kein Schadens- und Abklingzeit-Preis, dafür 15 % des maximalen Lebens je wirkender Rune.
# Erwartete Werte aus der Runen-Config (PRD 5.4) mit dem Feuerball der Tests (Schaden 10,
# Abklingzeit 500 ms).

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


func _rune_set(runes: Array) -> StaffRuneSet:
	var supports: Dictionary[int, SocketedRune] = {}
	for slot_index in runes.size():
		supports[slot_index] = SocketedRune.create(
			StringName(runes[slot_index][0]), runes[slot_index][1]
		)
	return StaffRuneSet.create(&"fireball", supports)


func _loadout(staff_id: String, runes: Array, quality: int = 0) -> StaffLoadout:
	var staff := _content.get_item(staff_id) as StaffItemDef
	return (
		StaffLoadout.build(staff, quality as ItemQuality.Tier, _rune_set(runes), _content)
		as StaffLoadout
	)


func _stats(loadout: StaffLoadout) -> EffectiveAbilityStats:
	return AbilityStats.compute(
		AbilityStatsFixture.build_fireball(),
		AbilityStatsFixture.build_baseline_stats(),
		[] as Array[AbilityUpgradeEffect],
		_content.dungeon.dungeon_config.upgrade_limits,
		loadout.effects
	)


# Lehrmeister


func test_the_mentor_lets_a_rune_work_one_level_higher() -> void:
	var loadout := _loadout("copper_staff", [["pierce", 1]])

	assert_eq(loadout.runes[0].socketed_level, 1)
	assert_eq(loadout.runes[0].level, 2)
	assert_eq(_stats(loadout).pierce_hit_limit, 2, "Durchbohren Stufe 2: +2 Gegner")


func test_the_mentor_lifts_a_rune_of_level_three_to_level_four() -> void:
	# Seit PRD Barriere/Schwarzglut/Verderben 6.3 ohne Deckel bei Stufe 3 (vorher blieb sie bei 3).
	var loadout := _loadout("copper_staff", [["heavy_ember", 3]])

	assert_eq(loadout.runes[0].level, 4)
	assert_almost_eq(_stats(loadout).damage_per_hit, 17.5, 0.000001, "Stufe 4: +75 %")


func test_the_mentor_counts_the_higher_level_for_price_and_power() -> void:
	# Schwere Glut 1 wirkt wie Stufe 2: +45 % Schaden, +20 % Abklingzeit und der gemessene Faktor
	# der Stufe 2. Der Gewinn der Eigenschaft steckt damit in der höheren Stufe; ihr eigener Faktor
	# ist 1 (Etappe 9), sonst zählte er doppelt.
	var loadout := _loadout("copper_staff", [["heavy_ember", 1]])
	var staff := _content.get_item("copper_staff") as StaffItemDef

	assert_almost_eq(_stats(loadout).damage_per_hit, 14.5, 0.000001)
	assert_almost_eq(_stats(loadout).cooldown_ms, 600.0, 0.0001)
	var level_two := _content.runes.get_support_rune(&"heavy_ember").get_power_dps_factor(2)
	assert_almost_eq(loadout.power_dps_factor, level_two, 0.000001)
	assert_eq(staff.staff_trait.power_dps_factor, 1.0)


func test_other_staffs_leave_the_level_alone() -> void:
	assert_eq(_loadout("novice_staff", [["pierce", 1]]).runes[0].level, 1)


# Resonanz


func _resonance_holdings(runes: Dictionary[String, int]) -> ItemHoldings:
	var storage: Array[GridItemEntry] = [
		GridItemEntry.create("staff-1", "iron_staff_resonance", 0, 0, 0)
	]
	return SaveFixture.holdings_with(runes, _content, ItemHoldings.create([], storage))


func test_resonance_takes_the_same_rune_twice() -> void:
	var holdings := _resonance_holdings({"rune_pierce_2": 1, "rune_pierce_3": 1})
	var no_qualities: Dictionary[String, int] = {}
	var first := (
		RuneSocketing.plan_insert(
			holdings,
			StaffRunes.create_empty(),
			no_qualities,
			"staff-1",
			"rune_pierce_2",
			0,
			_content
		)
		as RuneSocketPlan
	)

	var second := RuneSocketing.plan_insert(
		first.holdings, first.staff_runes, no_qualities, "staff-1", "rune_pierce_3", 1, _content
	)

	assert_true(second.is_ok, second.message)


func test_resonance_refuses_a_third_copy() -> void:
	# Ein Meisterwerk hat einen dritten Platz; mehr als zwei gleiche Runen passen trotzdem nicht.
	var holdings := _resonance_holdings({"rune_pierce_1": 3})
	var qualities: Dictionary[String, int] = {"staff-1": ItemQuality.Tier.MASTERWORK}
	var staff_runes := StaffRunes.create_empty()
	for slot_index in 2:
		var plan := (
			RuneSocketing.plan_insert(
				holdings, staff_runes, qualities, "staff-1", "rune_pierce_1", slot_index, _content
			)
			as RuneSocketPlan
		)
		holdings = plan.holdings
		staff_runes = plan.staff_runes

	var third := RuneSocketing.plan_insert(
		holdings, staff_runes, qualities, "staff-1", "rune_pierce_1", 2, _content
	)

	assert_eq(third.code, ErrorCodes.RUNE_DUPLICATE_SUPPORT)


func test_two_equal_runes_count_twice_with_effect_and_price() -> void:
	# Zweimal Schwere Glut 1: +30 % und +30 % Schaden, +15 % und +15 % Abklingzeit.
	var stats := _stats(_loadout("iron_staff_resonance", [["heavy_ember", 1], ["heavy_ember", 1]]))

	assert_almost_eq(stats.damage_per_hit, 16.0, 0.000001)
	assert_almost_eq(stats.cooldown_ms, 650.0, 0.0001)


func test_two_pierce_runes_add_their_hits() -> void:
	var stats := _stats(_loadout("iron_staff_resonance", [["pierce", 2], ["pierce", 3]]))

	assert_eq(stats.pierce_hit_limit, 5)


func test_the_limits_still_hold_with_resonance() -> void:
	# Zweimal Mehrfachprojektile 2: +8 Geschosse (ohne Höchstzahl seit PRD Barriere/Schwarzglut/
	# Verderben 6.3); jede nimmt ihren Preis vom Rest, und der Schaden fällt nie unter die Grenze
	# der Upgrades.
	var limits := _content.dungeon.dungeon_config.upgrade_limits
	var stats := _stats(
		_loadout("iron_staff_resonance", [["multi_projectile", 2], ["multi_projectile", 2]])
	)

	assert_eq(stats.projectiles.size(), 1 + 8)
	var price := _content.runes.get_support_rune(&"multi_projectile").get_damage_cost_percent(2)
	assert_almost_eq(
		stats.damage_per_hit,
		10.0 * maxf(pow(1.0 - price / 100.0, 2.0), limits.min_damage_factor),
		0.000001
	)
	# Zweimal Schnellfeuer 3 wären 36 % der Abklingzeit; die Grenze hält 25 %.
	var rapid := _stats(_loadout("iron_staff_resonance", [["rapid_fire", 3], ["rapid_fire", 3]]))
	assert_almost_eq(rapid.cooldown_ms, 500.0 * 0.36, 0.0001)
	assert_gt(0.36, limits.min_cooldown_multiplier)


# Blutpakt


func test_the_blood_pact_drops_the_prices_of_the_runes() -> void:
	# Mehrfachprojektile 1 (sonst −30 %), Schwere Glut 1 (+30 %, sonst +15 % Abklingzeit),
	# Schnellfeuer 1 (−20 % Abklingzeit, sonst −10 %): Schaden 10 × 1,3; Abklingzeit 500 × 0,8.
	# Als Meisterwerk hat das Knochenzepter drei Plätze.
	var loadout := _loadout(
		"deathknight_staff",
		[["multi_projectile", 1], ["heavy_ember", 1], ["rapid_fire", 1]],
		ItemQuality.Tier.MASTERWORK
	)
	var stats := _stats(loadout)

	assert_almost_eq(stats.damage_per_hit, 13.0, 0.000001)
	assert_almost_eq(stats.cooldown_ms, 400.0, 0.0001)
	assert_eq(stats.projectiles.size(), 3)
	assert_almost_eq(loadout.get_cooldown_cost_percent(), 0.0, 0.000001)


func test_the_blood_pact_costs_life_for_every_working_rune() -> void:
	var one := _loadout("deathknight_staff", [["pierce", 1]])
	var three := _loadout(
		"deathknight_staff",
		[["pierce", 1], ["burst", 1], ["heavy_ember", 1]],
		ItemQuality.Tier.MASTERWORK
	)

	assert_almost_eq(one.max_hp_percent, -0.15, 0.000001)
	assert_almost_eq(three.max_hp_percent, -0.45, 0.000001)
	assert_almost_eq(
		three.with_percent_stats(null).get_value(Stats.StatKey.MAX_HP), -0.45, 0.000001
	)
	assert_almost_eq(_loadout("deathknight_staff", []).max_hp_percent, 0.0, 0.000001)
	assert_almost_eq(_loadout("novice_staff", [["pierce", 1]]).max_hp_percent, 0.0, 0.000001)


func test_the_life_price_adds_to_the_percent_values_of_the_passive_tree() -> void:
	var loadout := _loadout("deathknight_staff", [["pierce", 1], ["burst", 1]])
	var passive_percent := StatBlock.with_values(
		{Stats.StatKey.MAX_HP: -0.4, Stats.StatKey.CRIT_CHANCE: 0.1}
	)

	var combined := loadout.with_percent_stats(passive_percent)

	assert_almost_eq(combined.get_value(Stats.StatKey.MAX_HP), -0.7, 0.000001)
	assert_almost_eq(combined.get_value(Stats.StatKey.CRIT_CHANCE), 0.1, 0.000001)
	assert_almost_eq(passive_percent.get_value(Stats.StatKey.MAX_HP), -0.4, 0.000001, "unverändert")


func test_the_final_stats_carry_the_life_price() -> void:
	# Grundwert 100 Leben, zwei wirkende Runen: 100 × (1 − 0,30) = 70.
	var loadout := _loadout("deathknight_staff", [["pierce", 1], ["burst", 1]])
	var base := CharacterStats.compute_final_stats([], {}, _content)

	var stats := CharacterStats.compute_final_stats(
		[], {}, _content, {}, null, loadout.with_percent_stats(null)
	)

	assert_almost_eq(stats.max_hp.total, base.max_hp.total * 0.7, 0.0001)
