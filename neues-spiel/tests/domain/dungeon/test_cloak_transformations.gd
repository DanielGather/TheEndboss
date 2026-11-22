extends GutTest

# Neu (PRD Fähigkeiten-Wandlung 4.3): die Wandlungen des Flammenmantels.

const CLOAK_PATH: String = "res://src/config/dungeon/flame_cloak_config.tres"
const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"

var _config: FlameCloakConfig


func before_each() -> void:
	_config = load(CLOAK_PATH) as FlameCloakConfig


func _stats(effects: Array[AbilityUpgradeEffect] = []) -> FlameCloakStats:
	return FlameCloakStats.compute(_config, AbilityStatsFixture.build_baseline_stats(), effects)


func _enemy(enemy_id: String, position: Vector2) -> TargetCandidate:
	return TargetCandidate.create(enemy_id, position, 10.0)


func _hits(ids: Array[String]) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	for target_id in ids:
		hits.append(AbilityHit.create(target_id, 10.0))
	return hits


func test_the_prices_change_damage_and_radius() -> void:
	var plain := _stats()

	assert_almost_eq(
		_stats([FlameCloakHeatUpEffect.new()]).damage_per_tick, plain.damage_per_tick * 0.6, 0.0001
	)
	assert_almost_eq(
		_stats([FlameCloakCorpseIgniterEffect.new()]).damage_per_tick,
		plain.damage_per_tick * 0.75,
		0.0001
	)
	assert_almost_eq(
		_stats([FlameCloakEmberArmorEffect.new()]).radius_px, plain.radius_px * 0.6, 0.0001
	)


func test_heat_grows_with_every_tick_in_the_aura_and_is_lost_outside() -> void:
	var heat := HeatStacks.new()

	var first := _hits(["a"])
	heat.heat(first, 15.0, 10)
	assert_eq(first[0].amount, 10.0, "der erste Tick ohne Bonus")
	var second := _hits(["a"])
	heat.heat(second, 15.0, 10)
	assert_almost_eq(second[0].amount, 11.5, 0.0001)
	heat.heat(_hits(["b"]), 15.0, 10)
	assert_eq(heat.get_stacks("a"), 0, "a hat den Mantel verlassen")


func test_heat_stops_at_the_maximum() -> void:
	var heat := HeatStacks.new()
	for tick in 15:
		heat.heat(_hits(["a"]), 15.0, 10)

	var hit := _hits(["a"])
	heat.heat(hit, 15.0, 10)

	assert_almost_eq(hit[0].amount, 10.0 * 2.5, 0.0001)


func test_only_deaths_in_the_aura_explode_and_the_budget_limits_them() -> void:
	var explosions := CorpseExplosions.new()
	var igniter := FlameCloakCorpseIgniterEffect.new()
	igniter.max_explosions_per_second = 2.0
	var deaths: Array[Vector2] = [Vector2(10, 0), Vector2(20, 0), Vector2(30, 0), Vector2(500, 0)]

	var centers := explosions.explode(1000.0, deaths, Vector2.ZERO, 100.0, igniter)

	assert_eq(centers, [Vector2(10, 0), Vector2(20, 0)] as Array[Vector2])


func test_an_explosion_hits_every_enemy_around_it() -> void:
	var enemies: Array[TargetCandidate] = [
		_enemy("near", Vector2(50, 0)), _enemy("far", Vector2(400, 0))
	]

	var hits := CorpseExplosions.hit_enemies([Vector2.ZERO], enemies, 90.0, 40.0, 0.0)

	assert_eq(hits.size(), 1)
	assert_eq(hits[0].target_id, "near")
	assert_eq(hits[0].amount, 40.0)
	assert_eq(hits[0].lifesteal_coefficient, 0.0)


func _run_cloak() -> UnlockedAbilities:
	var unlocked := UnlockedAbilities.create(
		load(ABILITIES_PATH) as DungeonAbilitiesConfig, UpgradeLimits.new()
	)
	unlocked.sync([DungeonAbility.Id.FLAME_CLOAK] as Array[DungeonAbility.Id])
	return unlocked


func _frame(effects: Array[AbilityUpgradeEffect]) -> AbilityFrame:
	return AbilityFrame.create(
		AbilityStatsFixture.build_baseline_stats(),
		func(_ability_id: DungeonAbility.Id) -> Array[AbilityUpgradeEffect]: return effects,
		AbilityEffectTally.from_effects(effects),
		Vector2.ZERO,
		Vector2(3000, 2000),
		RandomNumberGenerator.new()
	)


func test_the_ember_armor_lowers_damage_and_strikes_back_at_melee_attackers() -> void:
	var effects: Array[AbilityUpgradeEffect] = [FlameCloakEmberArmorEffect.new()]
	var unlocked := _run_cloak()
	var step := HordeStep.create(10.0, [] as Array[EnemyDeath])
	step.melee_attacker_ids = ["7"] as Array[String]
	unlocked.note_horde_step(step)

	var hits := unlocked.advance(16.0, [] as Array[TargetCandidate], _frame(effects))

	assert_almost_eq(unlocked.player_damage_taken_factor, 0.85, 0.0001)
	assert_eq(hits.size(), 1)
	assert_eq(hits[0].target_id, "7")
	assert_almost_eq(hits[0].amount, _stats(effects).damage_per_tick * 3.0, 0.0001)
	assert_eq(unlocked.advance(16.0, [] as Array[TargetCandidate], _frame(effects)).size(), 0)


func test_without_the_armor_the_player_takes_full_damage() -> void:
	var unlocked := _run_cloak()

	unlocked.advance(16.0, [] as Array[TargetCandidate], _frame([]))

	assert_eq(unlocked.player_damage_taken_factor, 1.0)


func test_the_three_transformations_of_the_cloak_are_in_the_config() -> void:
	var abilities := load(ABILITIES_PATH) as DungeonAbilitiesConfig

	for option_id: String in ["cloak_heat_up", "cloak_corpse_igniter", "cloak_ember_armor"]:
		var option := abilities.get_upgrade(option_id)
		assert_true(option.is_transformation(), option_id)
		assert_eq(option.transforms_option_id, "flame_cloak", option_id)
		assert_eq(option.scope, AbilityUpgradeOption.Scope.FLAME_CLOAK, option_id)
	assert_eq(FlameCloakHeatUpEffect.new().validate(), [] as Array[String])
	assert_eq(FlameCloakCorpseIgniterEffect.new().validate(), [] as Array[String])
	assert_eq(FlameCloakEmberArmorEffect.new().validate(), [] as Array[String])
