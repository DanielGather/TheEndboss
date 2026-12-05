extends GutTest

# Neu (PRD Kettenblitz 4.1): Der Feuerball als erster Start-Zauber im Dungeon umschließt die
# Zielwahl (`FireballAutoCast`, mit Salve) und seine Feuerbälle (`DungeonFireballShots`), ohne ihr
# Verhalten zu ändern.

const CONTINUE: DungeonConfig.NoTargetCooldown = DungeonConfig.NoTargetCooldown.CONTINUE


func _stats(cooldown_ms: float = 500.0) -> EffectiveAbilityStats:
	var plans: Array[AbilityProjectilePlan] = [AbilityProjectilePlan.create(0.0, 1.0)]
	return EffectiveAbilityStats.create(
		10.0, cooldown_ms, 750.0, 700.0, 0.0, 2.0, 0.0, plans, 0, 0.0, 1.0
	)


func _enemies(positions: Array[Vector2]) -> Array[TargetCandidate]:
	var enemies: Array[TargetCandidate] = []
	for index in positions.size():
		enemies.append(TargetCandidate.create(str(index), positions[index], 24.0))
	return enemies


func test_it_is_the_fireball_and_its_hits_belong_to_the_fireball() -> void:
	var spell := FireballStartSpell.create(DungeonFireballShots.new())
	var abilities := DungeonAbilitiesConfig.new()
	abilities.fireball = AbilityDef.new()

	assert_eq(spell.get_ability_id(), DungeonAbility.Id.FIREBALL)
	assert_eq(spell.get_source_id(), AbilityHit.SOURCE_FIREBALL)
	assert_same(spell.get_ability_def(abilities), abilities.fireball)


func test_it_casts_exactly_like_the_bare_auto_cast() -> void:
	var spell := FireballStartSpell.create(DungeonFireballShots.new())
	var bare := FireballAutoCast.new()
	var near := _enemies([Vector2(600.0, 0.0), Vector2(300.0, 0.0)])
	var far := _enemies([Vector2(900.0, 0.0)])
	var frames: Array[Array] = [[16.0, near], [200.0, near], [400.0, far], [100.0, near]]

	for frame in frames:
		var enemies: Array[TargetCandidate] = frame[1]
		var expected := bare.advance(frame[0], Vector2.ZERO, enemies, _stats(), CONTINUE)
		var planned := spell.plan_cast(frame[0], Vector2.ZERO, enemies, _stats(), CONTINUE)
		assert_eq(planned == null, expected == null)
		if expected != null:
			assert_eq(planned.id, expected.id)
		assert_eq(spell.get_cooldown().get_remaining_ms(), bare.cooldown.get_remaining_ms())


func test_a_blink_makes_the_next_shots_of_its_fireballs_critical() -> void:
	var shots := DungeonFireballShots.new()
	shots.blink_crits = BlinkCritShots.create(2)
	var spell := FireballStartSpell.create(shots)

	spell.on_blink()

	assert_true(shots.blink_crits.take_shot())
	assert_true(shots.blink_crits.take_shot())
	assert_false(shots.blink_crits.take_shot())


func test_low_life_raises_the_damage_of_the_next_cast_like_its_fireballs() -> void:
	# Letzte Glut (Feuerball-Talent) steckt in den Feuerbällen; der Start-Zauber reicht sie durch.
	var ember := LastEmberEffect.new()
	var stats := AbilityStats.compute(
		AbilityStatsFixture.build_fireball(),
		AbilityStatsFixture.build_baseline_stats(),
		[],
		null,
		[ember] as Array[AbilityUpgradeEffect]
	)
	var spell := FireballStartSpell.create(DungeonFireballShots.new())
	var low_life := ember.hp_percent / 100.0 - 0.01

	assert_almost_eq(
		spell.adapt(stats, low_life).damage_per_hit,
		stats.damage_per_hit * (1.0 + ember.damage_percent / 100.0),
		0.0001
	)
	assert_eq(spell.adapt(stats, 1.0).damage_per_hit, stats.damage_per_hit)
