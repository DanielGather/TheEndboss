extends GutTest

# PRD_Relikte_Katalog 7 und 12, Etappe 5: Herz des Vulkans (Chance mit festem Seed, Kettentiefe
# höchstens 3, Obergrenze je Sekunde), Zeitsand (erster Auslöser nach 60 s, Dauer = Wurf,
# Gegnertempo × 0,4) und Geisterschild (Reduktion auf den Wurf begrenzt, schwächere unverändert).


func _death(at: Vector2, source: StringName = &"") -> EnemyDeath:
	var death := EnemyDeath.new()
	death.position = at
	death.source_ability_id = source
	return death


func test_explosions_follow_the_chance_and_hit_everything_near() -> void:
	var heart := VulcanHeart.create(RelicRunConfig.new(), 1.0)
	var near := TargetCandidate.create("2", Vector2(30.0, 0.0), 8.0)
	var far := TargetCandidate.create("3", Vector2(400.0, 0.0), 8.0)
	var centers := PackedVector2Array()

	var hits := heart.on_deaths(
		[_death(Vector2.ZERO)] as Array[EnemyDeath],
		[near, far] as Array[TargetCandidate],
		20.0,
		0.0,
		RandomNumberGenerator.new(),
		centers
	)

	assert_eq(hits.size(), 1)
	assert_eq(
		[hits[0].target_id, hits[0].amount, hits[0].source_ability_id], ["2", 10.0, &"vulcan_heart"]
	)
	assert_eq(centers.size(), 1)
	var never := VulcanHeart.create(RelicRunConfig.new(), 0.0)
	assert_eq(
		(
			never
			. on_deaths(
				[_death(Vector2.ZERO)] as Array[EnemyDeath],
				[near] as Array[TargetCandidate],
				20.0,
				0.0,
				RandomNumberGenerator.new(),
				PackedVector2Array()
			)
			. size()
		),
		0
	)


func test_the_chain_stops_after_three_explosions() -> void:
	var heart := VulcanHeart.create(RelicRunConfig.new(), 1.0)
	var rng := RandomNumberGenerator.new()
	var targets: Array[TargetCandidate] = []
	var exploded := 0

	var first := PackedVector2Array()
	heart.on_deaths([_death(Vector2.ZERO)] as Array[EnemyDeath], targets, 10.0, 0.0, rng, first)
	for depth in 5:
		var centers := PackedVector2Array()
		heart.on_deaths(
			[_death(Vector2.ZERO, VulcanHeart.SOURCE)] as Array[EnemyDeath],
			targets,
			10.0,
			0.1 * (depth + 1),
			rng,
			centers
		)
		exploded += centers.size()

	assert_eq(first.size(), 1, "Tiefe 1")
	assert_eq(exploded, 2, "Tiefe 2 und 3, danach nicht mehr")
	assert_eq(heart.explosion_count, 3)


func test_explosions_are_capped_per_second() -> void:
	var config := RelicRunConfig.new()
	config.vulcan_max_explosions_per_second = 4
	var heart := VulcanHeart.create(config, 1.0)
	var deaths: Array[EnemyDeath] = []
	for index in 10:
		deaths.append(_death(Vector2(index * 500.0, 0.0)))

	var rng := RandomNumberGenerator.new()
	var no_targets: Array[TargetCandidate] = []
	heart.on_deaths(deaths, no_targets, 10.0, 0.0, rng, PackedVector2Array())

	assert_eq(heart.explosion_count, 4)


func test_the_time_sand_slows_enemies_every_minute() -> void:
	var sand := TimeSand.create(RelicRunConfig.new(), 2.5)

	assert_eq(sand.get_enemy_time_scale(59.0), 1.0, "erst nach 60 s")
	assert_eq(sand.get_enemy_time_scale(61.0), 0.4)
	assert_eq(sand.get_enemy_time_scale(63.0), 1.0, "nach 2,5 s vorbei")
	assert_eq(sand.get_enemy_time_scale(121.0), 0.4, "eine Minute später wieder")
	assert_eq(TimeSand.create(RelicRunConfig.new(), 0.0).get_enemy_time_scale(61.0), 1.0)


func test_the_ghost_shield_caps_only_stronger_reductions() -> void:
	var debuffs := PlayerDebuffs.new()
	var strong := HealingReductionDef.new()
	strong.reduction = 0.5
	debuffs.apply(strong)

	debuffs.max_reduction = 0.25

	assert_eq(debuffs.get_active_reductions(), [0.25] as Array[float])
	debuffs.max_reduction = 0.8
	assert_eq(debuffs.get_active_reductions(), [0.5] as Array[float], "schwächere bleiben")
