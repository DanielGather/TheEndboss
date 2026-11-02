extends GutTest

# Neu (PRD_Dungeon_Skalierung 8.1, Akzeptanzkriterium 15 und 7): Elite-Multiplikatoren auf Leben,
# Schaden und EXP zusätzlich zur normalen Skalierung (mit den harten Grenzen danach), die Größe der
# Hitbox, der Preis im Director und die Prüfungen von `AffixDef` und `DungeonContent`.

const TOLERANCE: float = 0.001

var _scaling: EnemyScalingConfig
var _elite: EliteConfig


func before_each() -> void:
	_scaling = ScalingFixture.build_scaling()
	_elite = ScalingFixture.build_elite()
	_elite.multipliers.hp = 4.0
	_elite.multipliers.damage = 1.5
	_elite.multipliers.xp_reward = 5.0
	_elite.multipliers.size_scale = 1.35


func test_the_elite_multipliers_apply_on_top_of_the_normal_scaling() -> void:
	_scaling.hp = ScalingFixture.build_stat(ScalingFixture.build_exponential(2.0))

	var multipliers := EnemyStatMultipliers.compute(_scaling, 3, 0.0, _elite.multipliers)

	assert_almost_eq(multipliers.hp, 16.0, TOLERANCE, "Stufe 3: x4, Elite: x4")
	assert_almost_eq(multipliers.damage, 1.5, TOLERANCE)
	assert_almost_eq(multipliers.xp_reward, 5.0, TOLERANCE)
	assert_eq(multipliers.move_speed, 1.0, "Tempo bleibt")


func test_without_an_elite_the_multipliers_are_the_normal_ones() -> void:
	var multipliers := EnemyStatMultipliers.compute(_scaling, 1, 0.0)

	assert_eq(multipliers.hp, 1.0)
	assert_eq(multipliers.damage, 1.0)


func test_an_elite_enemy_has_the_multiplied_hp_damage_and_xp() -> void:
	var melee := EnemyFixture.build_melee()
	var multipliers := EnemyStatMultipliers.compute(_scaling, 1, 0.0, _elite.multipliers)

	var scaled_def := melee.scaled(multipliers, _scaling.limits) as MeleeEnemyDef

	assert_almost_eq(scaled_def.hp, melee.hp * 4.0, TOLERANCE)
	assert_almost_eq(scaled_def.contact_damage, melee.contact_damage * 1.5, TOLERANCE)
	assert_eq(scaled_def.xp_reward, melee.xp_reward * 5)


func test_the_limits_hold_for_elites_too() -> void:
	_scaling.move_speed = ScalingFixture.build_stat(ScalingFixture.build_linear(50.0))
	_scaling.attack_speed = ScalingFixture.build_stat(ScalingFixture.build_linear(50.0))
	var multipliers := EnemyStatMultipliers.compute(_scaling, 9, 0.0, _elite.multipliers)

	var scaled_def := (
		EnemyFixture.build_melee().scaled(multipliers, _scaling.limits) as MeleeEnemyDef
	)

	assert_lte(scaled_def.move_speed_px, 320.0)
	assert_gte(scaled_def.contact_damage_cooldown_ms, 400.0)


func test_run_scaling_scales_an_elite_and_reports_its_multipliers() -> void:
	var content := load("res://src/config/dungeon/dungeon_content.tres") as DungeonContent
	var run_scaling := RunEnemyScaling.create(
		content.create_resolver(), DungeonConfigFixture.build_dungeon(), content.enemies, 1
	)
	var base_def := content.get_enemy("skeleton_melee")

	var normal := run_scaling.scale("skeleton_melee", 0.0)
	var elite := run_scaling.scale("skeleton_melee", 0.0, true)

	assert_eq(normal.hp, base_def.hp)
	assert_almost_eq(elite.hp, base_def.hp * 4.0, TOLERANCE, "Elite-Leben x4 laut PRD")
	assert_almost_eq(
		run_scaling.get_multipliers("skeleton_melee", 0.0, true).damage, 1.5, TOLERANCE
	)
	assert_eq(run_scaling.get_elite().multipliers.hp, 4.0)


func test_an_elite_is_bigger_in_the_hitbox_and_a_normal_enemy_is_not() -> void:
	var horde := EnemyHorde.new()
	var rng := DirectorFixture.seeded(1)
	var normal := horde.spawn(EnemyFixture.build_melee(), Vector2.ZERO, rng)
	var elite_info := EliteInfo.create([] as Array[AffixDef], _elite, 1.0)
	var elite := horde.spawn(EnemyFixture.build_melee(), Vector2.ZERO, rng, elite_info)

	assert_eq(normal.get_size_scale(), 1.0)
	assert_almost_eq(elite.get_size_scale(), 1.35, TOLERANCE)
	assert_almost_eq(elite.get_hitbox_radius(), normal.get_hitbox_radius() * 1.35, TOLERANCE)
	assert_almost_eq(elite.get_hitbox().radius, elite.get_hitbox_radius(), TOLERANCE)
	assert_null(normal.elite)


func test_an_elite_in_a_pack_costs_the_cost_multiplier_times_more() -> void:
	var director := DirectorFixture.build_director()
	director.max_spawns_per_tick = 1
	var elite := ScalingFixture.build_elite()
	elite.base_chance = 1.0
	elite.max_chance = 1.0
	elite.cost_multiplier = 4.0
	var entries: Array[EnemyPoolEntry] = [DirectorFixture.build_entry("skeleton_melee", 1.0, 1, 1)]
	var planner := SpawnPlanner.create(entries, PackedFloat64Array([1.0]), director, elite, 1)

	var spawn_plan := planner.plan(10.0, 0.0, {}, 0, 1000, DirectorFixture.seeded(1))

	assert_eq(spawn_plan.groups[0].elite_count, 1)
	assert_eq(spawn_plan.groups[0].cost, 4.0)


func test_an_elite_is_bought_on_credit_when_the_account_only_covers_the_normal_price() -> void:
	var director := DirectorFixture.build_director()
	director.max_spawns_per_tick = 1
	var elite := ScalingFixture.build_elite()
	elite.base_chance = 1.0
	elite.max_chance = 1.0
	elite.cost_multiplier = 4.0
	var entries: Array[EnemyPoolEntry] = [DirectorFixture.build_entry("skeleton_melee", 1.0, 1, 1)]
	var planner := SpawnPlanner.create(entries, PackedFloat64Array([1.0]), director, elite, 1)

	var spawn_plan := planner.plan(1.0, 0.0, {}, 0, 1000, DirectorFixture.seeded(1))

	assert_eq(spawn_plan.groups[0].elite_count, 1, "mit 1 Credit, obwohl der Elite 4 kostet")
	assert_eq(spawn_plan.groups[0].cost, 4.0)
	assert_eq(spawn_plan.spent_credits - 1.0, 3.0, "3 Credits Schulden")


func test_after_buying_on_credit_nothing_is_bought_until_the_debt_is_paid() -> void:
	var director := DirectorFixture.build_director()
	director.max_spawns_per_tick = 10
	director.base_credits_per_sec = 1.0
	director.tick_ms = 1000.0
	var elite := ScalingFixture.build_elite()
	elite.base_chance = 1.0
	elite.max_chance = 1.0
	elite.cost_multiplier = 4.0
	var entries: Array[EnemyPoolEntry] = [DirectorFixture.build_entry("skeleton_melee", 1.0, 1, 1)]
	var director_run := DirectorRun.create(director, elite, entries, PackedFloat64Array([1.0]), 1)
	var rng := DirectorFixture.seeded(1)

	var counts: Array[int] = []
	for second in 8:
		counts.append(
			director_run.advance(second + 1.0, 1000.0, {}, 0, 1000, rng).get_total_count()
		)

	# Sekunde 1: 1 Credit, Elite für 4 (Konto -3). Danach 3 Sekunden Pause, dann wieder einer.
	assert_eq(counts, [1, 0, 0, 0, 1, 0, 0, 0] as Array[int])


func test_the_normal_part_of_the_spent_credits_never_exceeds_the_account() -> void:
	var director := DirectorFixture.build_director()
	var elite := ScalingFixture.build_elite()
	elite.base_chance = 0.5
	elite.cost_multiplier = 3.0
	var entries: Array[EnemyPoolEntry] = [DirectorFixture.build_entry("skeleton_melee", 1.0, 1, 4)]
	var planner := SpawnPlanner.create(entries, PackedFloat64Array([1.0]), director, elite, 1)

	for seed_value in 50:
		var spawn_plan := planner.plan(9.0, 0.0, {}, 0, 1000, DirectorFixture.seeded(seed_value))

		var surcharge := 0.0
		for group in spawn_plan.groups:
			assert_lte(group.elite_count, group.count)
			surcharge += group.elite_count * 2.0
		assert_lte(spawn_plan.spent_credits - surcharge, 9.0, "Seed %d" % seed_value)


func test_an_affix_checks_its_values() -> void:
	var affix := AffixDef.new()
	assert_false(affix.validate().is_empty())

	affix.id = "a"
	affix.display_name = "A"
	affix.effect = AffixEffect.new()
	assert_eq(affix.validate(), [] as Array[String])

	affix.weight = 0.0
	affix.min_tier = 0
	affix.allowed_archetypes = 99
	affix.incompatible_with = PackedStringArray(["a"])
	var problems := " ".join(affix.validate())
	for expected_part: String in [
		"weight", "min_tier", "allowed_archetypes", "nennt den Affix selbst"
	]:
		assert_string_contains(problems, expected_part)


func test_an_affix_knows_its_archetypes_and_unfit_partners() -> void:
	var affix := AffixDef.new()
	affix.id = "a"
	assert_true(affix.allows_archetype(EnemyDef.Archetype.MAGE), "keine Auswahl = alle")

	affix.allowed_archetypes = EnemyDef.Archetype.MELEE | EnemyDef.Archetype.RANGED
	assert_true(affix.allows_archetype(EnemyDef.Archetype.RANGED))
	assert_false(affix.allows_archetype(EnemyDef.Archetype.MAGE))

	var other := AffixDef.new()
	other.id = "b"
	assert_true(affix.is_compatible_with(other))
	other.incompatible_with = PackedStringArray(["a"])
	assert_false(affix.is_compatible_with(other), "gilt in beide Richtungen")


func test_the_archetypes_of_the_enemies() -> void:
	assert_eq(EnemyFixture.build_melee().get_archetype(), EnemyDef.Archetype.MELEE)
	assert_eq(EnemyFixture.build_ranged().get_archetype(), EnemyDef.Archetype.RANGED)
	assert_eq(EnemyFixture.build_mage().get_archetype(), EnemyDef.Archetype.MAGE)


func test_the_content_checks_affixes() -> void:
	var content := DungeonContentFixture.build_content()
	var good := AffixDef.new()
	good.id = "good"
	good.display_name = "Gut"
	good.effect = AffixEffect.new()
	good.incompatible_with = PackedStringArray(["missing"])
	content.affixes = [good, null, good] as Array[AffixDef]
	var problems := " ".join(content.validate())

	assert_string_contains(problems, "affixes[1] fehlt")
	assert_string_contains(problems, 'doppelte Affix-ID "good"')
	assert_string_contains(problems, 'nennt "missing", den es nicht gibt')
	assert_not_null(content.get_affix("good"))
	assert_null(content.get_affix("nowhere"))
