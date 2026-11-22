extends GutTest

# Neu (PRD Fähigkeiten-Wandlung 4.2): die Wandlungen der Feuerwelle. Werte aus der echten Config,
# Basiswert 100 (`AbilityStatsFixture`), erwartete Zahlen aus den Faktoren nachgerechnet.

const FIREWAVE_PATH: String = "res://src/config/dungeon/firewave_config.tres"
const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"

var _config: FirewaveConfig


func before_each() -> void:
	_config = load(FIREWAVE_PATH) as FirewaveConfig


func _plain() -> FirewaveStats:
	return FirewaveStats.compute(_config, AbilityStatsFixture.build_baseline_stats())


func _with(effect: AbilityUpgradeEffect) -> FirewaveStats:
	return FirewaveStats.compute(_config, AbilityStatsFixture.build_baseline_stats(), [effect])


func _enemy(enemy_id: String, position: Vector2) -> TargetCandidate:
	return TargetCandidate.create(enemy_id, position, 10.0)


func test_the_shockwave_costs_damage_and_pushes() -> void:
	var stats := _with(FirewaveShockwaveEffect.new())

	assert_almost_eq(stats.damage_per_pulse, _plain().damage_per_pulse * 0.75, 0.0001)
	assert_eq(stats.knockback_px, 150.0)
	assert_eq(_plain().knockback_px, 0.0)


func test_the_echo_costs_cooldown_and_brings_its_rule() -> void:
	var echo := FirewaveEchoEffect.new()
	var stats := _with(echo)

	assert_almost_eq(stats.cooldown_ms, _plain().cooldown_ms * 1.25, 0.0001)
	assert_eq(stats.echo, echo)


func test_the_heartbeat_beats_four_times_as_often_smaller_and_weaker() -> void:
	var stats := _with(FirewaveHeartbeatEffect.new())

	assert_almost_eq(stats.cooldown_ms, _plain().cooldown_ms * 0.25, 0.0001)
	assert_almost_eq(stats.radius_px, _plain().radius_px * 0.6, 0.0001)
	assert_almost_eq(stats.damage_per_pulse, _plain().damage_per_pulse * 0.4, 0.0001)


func test_the_push_points_away_from_the_center() -> void:
	var hits: Array[AbilityHit] = [AbilityHit.create("a", 5.0), AbilityHit.create("b", 5.0)]
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(100, 0)), _enemy("b", Vector2(0, 0))]

	HitPush.push_away(hits, enemies, Vector2.ZERO, 150.0)

	assert_eq(hits[0].push, Vector2(150, 0))
	assert_eq(hits[1].push, Vector2(150, 0), "in der Mitte nach rechts")


func test_an_echo_hits_the_same_area_again_after_its_delay() -> void:
	var ability := AreaPulseAbility.new()
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(50, 0))]
	var damage := FireballCombatStats.create(10.0, 0.0, 2.0, 0.0)
	var rng := RandomNumberGenerator.new()
	ability.schedule_echo(Vector2.ZERO, 100.0, 450.0)

	assert_eq(ability.advance_echoes(400.0, enemies, damage, rng).size(), 0)
	var echoes := ability.advance_echoes(60.0, enemies, damage, rng)

	assert_eq(echoes.size(), 1)
	assert_true(echoes[0].is_echo)
	assert_eq(echoes[0].hits.size(), 1)
	assert_eq(ability.advance_echoes(1000.0, enemies, damage, rng).size(), 0, "nur einmal")


func test_the_three_transformations_of_the_wave_are_in_the_config() -> void:
	var abilities := load(ABILITIES_PATH) as DungeonAbilitiesConfig

	for option_id: String in ["firewave_shockwave", "firewave_echo", "firewave_heartbeat"]:
		var option := abilities.get_upgrade(option_id)
		assert_true(option.is_transformation(), option_id)
		assert_eq(option.transforms_option_id, "fire_wave", option_id)
		assert_eq(option.scope, AbilityUpgradeOption.Scope.FIREWAVE, option_id)
	assert_eq(FirewaveShockwaveEffect.new().validate(), [] as Array[String])
	assert_eq(FirewaveEchoEffect.new().validate(), [] as Array[String])
	assert_eq(FirewaveHeartbeatEffect.new().validate(), [] as Array[String])


func test_broken_prices_are_reported() -> void:
	var heartbeat := FirewaveHeartbeatEffect.new()
	heartbeat.interval_multiplier = 1.5
	var echo := FirewaveEchoEffect.new()
	echo.interval_multiplier = 0.5

	assert_eq(heartbeat.validate().size(), 1)
	assert_eq(echo.validate().size(), 1)


func _run_wave() -> UnlockedAbilities:
	var unlocked := UnlockedAbilities.create(
		load(ABILITIES_PATH) as DungeonAbilitiesConfig, UpgradeLimits.new()
	)
	unlocked.sync([DungeonAbility.Id.FIREWAVE] as Array[DungeonAbility.Id])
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


func test_a_shockwave_pulse_pushes_every_hit_enemy_in_the_run() -> void:
	var effects: Array[AbilityUpgradeEffect] = [FirewaveShockwaveEffect.new()]
	var unlocked := _run_wave()
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(0, 80))]

	var hits := unlocked.advance(16.0, enemies, _frame(effects))

	assert_eq(hits.size(), 1)
	assert_almost_eq(hits[0].push.y, 150.0, 0.001)


func test_an_echo_hits_again_after_its_delay_in_the_run() -> void:
	var effects: Array[AbilityUpgradeEffect] = [FirewaveEchoEffect.new()]
	var unlocked := _run_wave()
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(0, 80))]
	var frame := _frame(effects)
	assert_eq(unlocked.advance(16.0, enemies, frame).size(), 1)

	var echo_hits := unlocked.advance(450.0, enemies, frame)

	assert_eq(echo_hits.size(), 1)
