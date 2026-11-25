extends GutTest

# Neu (Talentbaum-Umbau 24.11.2026): Zunder (Versengen stapelt), Ruhige Hand (Schaden nach
# Stillstehen) und Aufprall (weggestoßene Gegner prallen gegeneinander).

const WORLD: Vector2 = Vector2(3000.0, 1688.0)


func _enemy_at(horde: EnemyHorde, position: Vector2) -> DungeonEnemy:
	var enemy := horde.spawn(EnemyFixture.build_melee(), position, RandomNumberGenerator.new())
	enemy.has_entered_world = true
	return enemy


func _talents(effects: Array[AbilityUpgradeEffect]) -> FireballTalents:
	return AbilityEffectTally.from_effects(effects).fireball_talents


func _tinder_talents() -> FireballTalents:
	var scorch := ScorchEffect.new()
	scorch.duration_ms = 3000.0
	scorch.damage_taken_percent = 10.0
	return _talents([scorch, TinderEffect.new()] as Array[AbilityUpgradeEffect])


func _impact_hit(enemy: DungeonEnemy) -> AbilityHit:
	var hit := AbilityHit.create(str(enemy.id), 100.0)
	hit.talents = _talents([ImpactEffect.new()] as Array[AbilityUpgradeEffect])
	hit.source_ability_id = AbilityHit.SOURCE_FIREBALL
	return hit


func test_the_effects_are_valid_by_default() -> void:
	for effect: AbilityUpgradeEffect in [
		TinderEffect.new(), SteadyHandEffect.new(), ImpactEffect.new()
	]:
		assert_eq(effect.validate(), [] as Array[String])


# Zunder


func test_many_hits_at_once_add_no_stack_before_the_interval() -> void:
	var enemy := _enemy_at(EnemyHorde.new(), Vector2(500.0, 500.0))
	var talents := _tinder_talents()

	for _hit in 20:
		enemy.scorch(talents)

	assert_almost_eq(enemy.get_damage_taken_factor(), 1.1, 0.0001)


func test_stacks_come_one_by_one_up_to_three() -> void:
	var enemy := _enemy_at(EnemyHorde.new(), Vector2(500.0, 500.0))
	var talents := _tinder_talents()
	enemy.scorch(talents)
	var factors: Array[float] = []

	for _step in 4:
		enemy.advance_conditions(500.0)
		enemy.scorch(talents)
		enemy.scorch(talents)
		factors.append(enemy.get_damage_taken_factor())

	var expected: Array[float] = [1.15, 1.2, 1.25, 1.25]
	for index in expected.size():
		assert_almost_eq(factors[index], expected[index], 0.0001)


func test_the_stacks_vanish_with_the_scorch() -> void:
	var enemy := _enemy_at(EnemyHorde.new(), Vector2(500.0, 500.0))
	var talents := _tinder_talents()
	enemy.scorch(talents)
	enemy.advance_conditions(500.0)
	enemy.scorch(talents)

	enemy.advance_conditions(3000.0)
	assert_eq(enemy.get_damage_taken_factor(), 1.0)
	enemy.scorch(talents)

	assert_almost_eq(enemy.get_damage_taken_factor(), 1.1, 0.0001)


# Ruhige Hand


## Schaden des Schusses nach diesen Schritten, gemessen an einem Schuss ohne das Talent.
func _damage_factor_after(moves: Array[Vector2], step_ms: float) -> float:
	var shots := DungeonFireballShots.create(FireballConfig.new())
	for player_position in moves:
		shots.advance(step_ms, [] as Array[TargetCandidate], WORLD, player_position)
	var stats := AbilityStats.compute(
		AbilityStatsFixture.build_fireball(),
		AbilityStatsFixture.build_baseline_stats(),
		[],
		null,
		[SteadyHandEffect.new()] as Array[AbilityUpgradeEffect]
	)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var flights := shots.launch_shot(stats, 0.0, Vector2.ZERO, rng)
	rng.seed = 1
	var plain := FireballVolley.launch(stats, 0.0, Vector2.ZERO, rng, false)
	return flights[0].damage_roll.damage / plain[0].damage_roll.damage


func test_standing_still_for_half_a_second_adds_damage() -> void:
	var spot := Vector2(100.0, 100.0)

	assert_almost_eq(_damage_factor_after([spot, spot] as Array[Vector2], 400.0), 1.0, 0.0001)
	assert_almost_eq(_damage_factor_after([spot, spot] as Array[Vector2], 500.0), 1.2, 0.0001)


func test_a_step_ends_the_steady_hand() -> void:
	var spot := Vector2(100.0, 100.0)
	var moves: Array[Vector2] = [spot, spot, spot + Vector2(5.0, 0.0)]

	assert_almost_eq(_damage_factor_after(moves, 500.0), 1.0, 0.0001)


# Aufprall


func test_a_pushed_enemy_hurts_itself_and_the_one_it_hits() -> void:
	var horde := EnemyHorde.new()
	var pushed := _enemy_at(horde, Vector2(500.0, 500.0))
	var partner := _enemy_at(horde, Vector2(540.0, 500.0))
	_enemy_at(horde, Vector2(1500.0, 500.0))
	var from := pushed.position
	pushed.push_by(Vector2(50.0, 0.0), WORLD)

	var hits := EnemyImpact.collide(pushed, from, _impact_hit(pushed), horde)

	assert_eq(hits.size(), 2)
	assert_eq(hits[0].target_id, str(pushed.id))
	assert_eq(hits[1].target_id, str(partner.id))
	for hit in hits:
		assert_almost_eq(hit.amount, 40.0, 0.0001)
		assert_null(hit.talents, "kein weiterer Aufprall")
		assert_eq(hit.push, Vector2.ZERO)
		assert_eq(hit.source_ability_id, AbilityHit.SOURCE_FIREBALL)


func test_each_enemy_takes_an_impact_only_once_per_second() -> void:
	var horde := EnemyHorde.new()
	var pushed := _enemy_at(horde, Vector2(500.0, 500.0))
	_enemy_at(horde, Vector2(540.0, 500.0))
	var from := pushed.position
	pushed.push_by(Vector2(50.0, 0.0), WORLD)
	EnemyImpact.collide(pushed, from, _impact_hit(pushed), horde)

	assert_eq(EnemyImpact.collide(pushed, from, _impact_hit(pushed), horde).size(), 0)
	for enemy in horde.get_enemies():
		enemy.advance_conditions(1000.0)

	assert_eq(EnemyImpact.collide(pushed, from, _impact_hit(pushed), horde).size(), 2)


func test_without_a_push_or_a_partner_nothing_happens() -> void:
	var horde := EnemyHorde.new()
	var enemy := _enemy_at(horde, Vector2(500.0, 500.0))
	var from := Vector2(450.0, 500.0)

	assert_eq(EnemyImpact.collide(enemy, enemy.position, _impact_hit(enemy), horde).size(), 0)
	assert_eq(EnemyImpact.collide(enemy, from, _impact_hit(enemy), horde).size(), 0)
