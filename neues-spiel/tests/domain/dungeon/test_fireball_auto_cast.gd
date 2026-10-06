extends GutTest

# Neu (die Referenz hat keine Tests zu AbilityController.ts): die automatische Zielwahl und die
# Abklingzeit des Feuerballs aus `update`: der nächste Gegner in Reichweite (`findNearestTarget`),
# kein Leerschuss; die Abklingzeit läuft ohne Ziel nur mit `CONTINUE` (`cooldownWhileNoTarget`) und
# startet beim Schussbefehl mit `cooldown_ms` der effektiven Werte.

const CONTINUE: DungeonConfig.NoTargetCooldown = DungeonConfig.NoTargetCooldown.CONTINUE
const PAUSE: DungeonConfig.NoTargetCooldown = DungeonConfig.NoTargetCooldown.PAUSE


func _stats(cooldown_ms: float = 500.0, range_px: float = 750.0) -> EffectiveAbilityStats:
	var plans: Array[AbilityProjectilePlan] = [AbilityProjectilePlan.create(0.0, 1.0)]
	return EffectiveAbilityStats.create(
		10.0, cooldown_ms, range_px, 700.0, 0.0, 2.0, 0.0, plans, 0, 0.0, 1.0
	)


func _enemies(positions: Array[Vector2]) -> Array[TargetCandidate]:
	var enemies: Array[TargetCandidate] = []
	for index in positions.size():
		enemies.append(TargetCandidate.create(str(index), positions[index], 24.0))
	return enemies


func test_a_ready_fireball_fires_at_the_nearest_enemy_in_range() -> void:
	var auto_cast := FireballAutoCast.new()
	var enemies := _enemies([Vector2(600.0, 0.0), Vector2(300.0, 0.0)])

	var target := auto_cast.advance(16.0, Vector2.ZERO, enemies, _stats(), CONTINUE)

	assert_not_null(target)
	assert_eq(target.id, "1")


func test_no_enemy_in_range_means_no_shot() -> void:
	var auto_cast := FireballAutoCast.new()

	assert_null(
		auto_cast.advance(16.0, Vector2.ZERO, _enemies([Vector2(751.0, 0.0)]), _stats(), CONTINUE)
	)


func test_after_a_shot_the_cooldown_of_the_effective_stats_runs() -> void:
	var auto_cast := FireballAutoCast.new()
	var enemies := _enemies([Vector2(300.0, 0.0)])
	auto_cast.advance(16.0, Vector2.ZERO, enemies, _stats(300.0), CONTINUE)

	assert_null(auto_cast.advance(299.0, Vector2.ZERO, enemies, _stats(300.0), CONTINUE))
	assert_not_null(auto_cast.advance(1.0, Vector2.ZERO, enemies, _stats(300.0), CONTINUE))


func test_with_continue_the_cooldown_runs_without_a_target() -> void:
	var auto_cast := FireballAutoCast.new()
	auto_cast.advance(16.0, Vector2.ZERO, _enemies([Vector2(300.0, 0.0)]), _stats(), CONTINUE)
	auto_cast.advance(500.0, Vector2.ZERO, _enemies([]), _stats(), CONTINUE)

	assert_not_null(
		auto_cast.advance(0.0, Vector2.ZERO, _enemies([Vector2(300.0, 0.0)]), _stats(), CONTINUE)
	)


func test_with_pause_the_cooldown_waits_for_a_target() -> void:
	var auto_cast := FireballAutoCast.new()
	auto_cast.advance(16.0, Vector2.ZERO, _enemies([Vector2(300.0, 0.0)]), _stats(), PAUSE)
	auto_cast.advance(500.0, Vector2.ZERO, _enemies([]), _stats(), PAUSE)

	assert_null(
		auto_cast.advance(0.0, Vector2.ZERO, _enemies([Vector2(300.0, 0.0)]), _stats(), PAUSE)
	)
	assert_not_null(
		auto_cast.advance(500.0, Vector2.ZERO, _enemies([Vector2(300.0, 0.0)]), _stats(), PAUSE)
	)
