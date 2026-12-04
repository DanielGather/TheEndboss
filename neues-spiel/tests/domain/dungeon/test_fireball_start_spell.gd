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


func test_the_volley_of_the_staff_paces_the_start_spell() -> void:
	# Stabeigenschaft Salve: Der Schussrhythmus (`CastPattern`) gilt für jeden Start-Zauber.
	var spell := FireballStartSpell.create(DungeonFireballShots.new())

	assert_same(spell.get_cooldown(), spell.auto_cast.cooldown)
	assert_not_null(spell.auto_cast.pattern)


func test_a_blink_makes_the_next_shots_of_its_fireballs_critical() -> void:
	var shots := DungeonFireballShots.new()
	shots.blink_crits = BlinkCritShots.create(2)
	var spell := FireballStartSpell.create(shots)

	spell.on_blink()

	assert_true(shots.blink_crits.take_shot())
	assert_true(shots.blink_crits.take_shot())
	assert_false(shots.blink_crits.take_shot())


func test_it_adapts_the_stats_like_its_fireballs() -> void:
	var shots := DungeonFireballShots.new()
	var spell := FireballStartSpell.create(shots)
	var stats := _stats()

	assert_eq(spell.adapt(stats, 0.2).damage_per_hit, shots.adapt(stats, 0.2).damage_per_hit)
	assert_eq(spell.adapt(stats, 0.2).cooldown_ms, shots.adapt(stats, 0.2).cooldown_ms)
