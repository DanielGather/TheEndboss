extends GutTest

# PRD_Relikte_Katalog 3 und 12, Etappe 3: Zwillingsdocht (jeder n-te Hauptschuss doppelt, eigener
# Zähler), Spiegelscherbe (genau ein Rückwärtsschuss je Hauptschuss mit Anteil am Schaden, keine
# Kopien aus Mehrfachschuss), Aschekrone (Fläche tickt duration/tick-mal, `max_active_fields`) und
# Seelenkette (springt genau einmal auf ein anderes Ziel in Reichweite, ohne Ziel kein Sprung).


func _shots() -> DungeonFireballShots:
	var shots := DungeonFireballShots.new()
	shots.config = FireballConfig.new()
	return shots


func _stats(projectile_count: int = 1) -> EffectiveAbilityStats:
	var stats := AbilityStatsFixture.build_baseline_stats()
	var fireball := AbilityStatsFixture.build_fireball()
	var computed := AbilityStats.compute(fireball, stats, [])
	var plans: Array[AbilityProjectilePlan] = []
	for index in projectile_count:
		plans.append(computed.projectiles[0])
	computed.projectiles = plans
	computed.crit_chance = 0.0
	return computed


func test_every_nth_main_shot_fires_a_second_one() -> void:
	var shots := _shots()
	shots.twin_wick_every_nth = 3
	var rng := RandomNumberGenerator.new()

	for shot in 6:
		shots.launch_shot(_stats(), 0.0, Vector2.ZERO, rng)

	assert_eq(shots._pending_twins.size(), 2, "Schuss 3 und 6")


func test_the_mirror_fires_exactly_one_backwards_with_its_share() -> void:
	var shots := _shots()
	shots.mirror_shot_damage = 0.5
	var rng := RandomNumberGenerator.new()

	var flights := shots.launch_shot(_stats(3), 0.0, Vector2.ZERO, rng)

	assert_eq(flights.size(), 4, "drei aus Mehrfachschuss, ein Rückwärtsschuss")
	var mirror := flights[3]
	assert_almost_eq(absf(mirror.velocity.angle()), PI, 0.01)
	assert_almost_eq(mirror.damage_roll.damage, flights[0].damage_roll.damage * 0.5, 0.0001)


func test_an_ash_field_ticks_duration_over_tick_times() -> void:
	var config := RelicRunConfig.new()
	var fields := AshFields.create(config)
	var target := TargetCandidate.create("1", Vector2(10.0, 0.0), 8.0)
	fields.spawn(Vector2.ZERO, 100.0, 40.0, 0.2)
	var hits := 0

	for frame in 40:
		hits += fields.advance(100.0, [target] as Array[TargetCandidate]).size()

	assert_eq(hits, 4, "2 s / 0,5 s")
	assert_eq(fields.get_fields().size(), 0)


func test_ash_fields_are_capped() -> void:
	var config := RelicRunConfig.new()
	var fields := AshFields.create(config)

	for wave in config.ash_crown_max_active_fields + 3:
		fields.spawn(Vector2.ZERO, 100.0, 10.0, 0.2)

	assert_eq(fields.get_fields().size(), config.ash_crown_max_active_fields)


func test_a_spark_jumps_once_to_another_target_in_range() -> void:
	var near := TargetCandidate.create("2", Vector2(150.0, 0.0), 8.0)
	var far := TargetCandidate.create("3", Vector2(900.0, 0.0), 8.0)
	var origin := TargetCandidate.create("1", Vector2.ZERO, 8.0)
	var hit := AbilityHit.create("1", 20.0)
	var targets: Array[TargetCandidate] = [origin, near, far]

	var jumps := SparkChain.chain([hit] as Array[AbilityHit], targets, 0.5, 200.0)

	assert_eq(jumps.size(), 1)
	assert_eq([jumps[0].target_id, jumps[0].amount], ["2", 10.0])
	var alone: Array[TargetCandidate] = [origin, far]
	assert_eq(SparkChain.chain([hit] as Array[AbilityHit], alone, 0.5, 200.0).size(), 0)
