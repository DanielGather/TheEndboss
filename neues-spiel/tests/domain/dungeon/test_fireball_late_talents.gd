extends GutTest

# Neu (Talentbaum-Umbau 25.11.2026): die Talente der Ränge 4 bis 8 von Ascheschleier bis Feuertanz.

const WORLD: Vector2 = Vector2(3000.0, 1688.0)


func _enemy_at(horde: EnemyHorde, position: Vector2) -> DungeonEnemy:
	var enemy := horde.spawn(EnemyFixture.build_melee(), position, RandomNumberGenerator.new())
	enemy.has_entered_world = true
	return enemy


func _talents(effects: Array[AbilityUpgradeEffect]) -> FireballTalents:
	return AbilityEffectTally.from_effects(effects).fireball_talents


func _flight(effects: Array[AbilityUpgradeEffect]) -> FireballFlight:
	var flight := FireballFlight.launch(
		Vector2(100.0, 100.0), 0.0, 500.0, DamageRoll.create(100.0, false)
	)
	flight.talents = _talents(effects)
	return flight


func _candidate(position: Vector2) -> TargetCandidate:
	return TargetCandidate.create("1", position, 10.0)


func _stats(effects: Array[AbilityUpgradeEffect]) -> EffectiveAbilityStats:
	return AbilityStats.compute(
		AbilityStatsFixture.build_fireball(),
		AbilityStatsFixture.build_baseline_stats(),
		[],
		null,
		effects
	)


func test_the_effects_are_valid_and_describe_their_strength() -> void:
	for effect: AbilityUpgradeEffect in [
		AshVeilEffect.new(),
		HeadwindEffect.new(),
		SpreadingFireEffect.new(),
		FocusEffect.new(),
		TailwindEffect.new(),
		SolsticeEffect.new(),
		SeekingShardsEffect.new(),
		AfterglowEffect.new(),
		LastEmberEffect.new(),
		FireDanceEffect.new(),
	]:
		assert_eq(effect.validate(), [] as Array[String])
		var text := effect.describe_strength(UpgradeStrengthTexts.new())
		assert_false(text.is_empty() or text.contains("{"), text)


# Ascheschleier


func test_only_a_scorched_enemy_with_ash_veil_deals_less_damage() -> void:
	var enemy := _enemy_at(EnemyHorde.new(), Vector2(500.0, 500.0))
	enemy.marks.on_hit(_talents([AshVeilEffect.new()] as Array[AbilityUpgradeEffect]))

	assert_eq(enemy.marks.get_damage_factor(false), 1.0)
	assert_almost_eq(enemy.marks.get_damage_factor(true), 0.9, 0.0001)


# Gegenwind


func test_a_pushed_enemy_walks_slower_for_a_while() -> void:
	var fresh := _enemy_at(EnemyHorde.new(), Vector2(500.0, 500.0))
	var slowed := _enemy_at(EnemyHorde.new(), Vector2(500.0, 500.0))
	var player := Vector2(1500.0, 500.0)
	slowed.marks.on_pushed(_talents([HeadwindEffect.new()] as Array[AbilityUpgradeEffect]))

	fresh.move(100.0, player, WORLD, 0.0)
	slowed.move(100.0, player, WORLD, 0.0)

	assert_almost_eq(slowed.position.x - 500.0, (fresh.position.x - 500.0) * 0.7, 0.001)
	slowed.advance_conditions(1500.0)
	assert_eq(slowed.marks.get_speed_factor(), 1.0)


# Brennpunkt


func test_focus_grows_per_hit_up_to_its_cap_and_vanishes() -> void:
	var enemy := _enemy_at(EnemyHorde.new(), Vector2(500.0, 500.0))
	var talents := _talents([FocusEffect.new()] as Array[AbilityUpgradeEffect])
	assert_eq(enemy.marks.get_focus_factor(talents), 1.0, "der erste Treffer")

	enemy.marks.on_hit(talents)
	assert_almost_eq(enemy.marks.get_focus_factor(talents), 1.08, 0.0001)
	for _hit in 20:
		enemy.marks.on_hit(talents)
	assert_almost_eq(enemy.marks.get_focus_factor(talents), 1.4, 0.0001)
	assert_eq(enemy.marks.get_focus_factor(null), 1.0, "andere Fähigkeiten nicht")

	enemy.advance_conditions(2000.0)
	assert_eq(enemy.marks.get_focus_factor(talents), 1.0)


# Lauffeuer


func test_the_burn_of_a_dead_enemy_jumps_to_its_two_nearest_neighbours_once() -> void:
	var horde := EnemyHorde.new()
	var dead := _enemy_at(horde, Vector2(500.0, 500.0))
	var near := _enemy_at(horde, Vector2(560.0, 500.0))
	var second := _enemy_at(horde, Vector2(440.0, 500.0))
	var third := _enemy_at(horde, Vector2(500.0, 620.0))
	var far := _enemy_at(horde, Vector2(1500.0, 500.0))
	var hit := AbilityHit.create(str(dead.id), 100.0)
	hit.element = Element.Kind.FIRE
	hit.talents = _talents(
		[BurnEffect.new(), SpreadingFireEffect.new()] as Array[AbilityUpgradeEffect]
	)
	var status := StatusParams.for_hit(StatusEffectConfig.new(), hit)
	dead.conditions.burn.ignite(status, 100.0, AbilityHit.SOURCE_FIREBALL)
	var damage_per_tick := dead.conditions.burn.damage_per_tick
	horde.apply_damage(dead.id, 999999.0, AbilityHit.SOURCE_FIREBALL)

	horde._reap_dead()

	assert_true(near.conditions.burn.is_burning() and second.conditions.burn.is_burning())
	assert_false(third.conditions.burn.is_burning() or far.conditions.burn.is_burning())
	assert_almost_eq(near.conditions.burn.damage_per_tick, damage_per_tick, 0.0001)
	assert_eq(near.conditions.burn.source_ability_id, AbilityHit.SOURCE_FIREBALL)

	horde.apply_damage(near.id, 999999.0, AbilityHit.SOURCE_FIREBALL)
	horde._reap_dead()
	assert_false(third.conditions.burn.is_burning(), "ein übergesprungener springt nicht weiter")


# Rückenwind


func test_the_way_back_is_faster_and_hits_harder_with_the_distance() -> void:
	var flight := _flight(
		[BoomerangEffect.new(), TailwindEffect.new()] as Array[AbilityUpgradeEffect]
	)
	flight.advance(0.4)
	flight.turn_back()

	assert_almost_eq(flight.velocity.length(), 650.0, 0.01)
	assert_eq(flight.talents.get_tailwind_factor(0.0), 1.0)
	assert_almost_eq(flight.talents.get_tailwind_factor(200.0), 1.15, 0.0001)
	assert_almost_eq(flight.talents.get_tailwind_factor(900.0), 1.3, 0.0001)


# Sonnenwende


func test_the_fireball_grows_in_flight() -> void:
	var flight := _flight([SolsticeEffect.new()] as Array[AbilityUpgradeEffect])
	assert_eq(flight.get_size_growth(), 1.0)

	flight.advance(0.4)
	assert_almost_eq(flight.get_size_growth(), 1.15, 0.0001)
	var strike := flight.strike_crowd([_candidate(flight.position)], 10.0)
	assert_almost_eq(strike.hits[0].amount, 115.0, 0.001)

	flight.advance(2.0)
	assert_almost_eq(flight.get_size_growth(), 1.3, 0.0001)


# Suchsplitter


func test_a_shard_turns_toward_the_nearest_enemy_it_has_not_hit() -> void:
	var shard := _flight([SeekingShardsEffect.new()] as Array[AbilityUpgradeEffect])
	var enemies: Array[TargetCandidate] = [_candidate(Vector2(100.0, 200.0))]
	FireballShatter.seek(shard, enemies, 100.0)
	assert_eq(shard.velocity.angle(), 0.0, "kein Splitter")

	shard.shard_generation = 1
	FireballShatter.seek(shard, enemies, 100.0)
	assert_almost_eq(rad_to_deg(shard.velocity.angle()), 54.0, 0.01)
	FireballShatter.seek(shard, enemies, 1000.0)
	assert_almost_eq(rad_to_deg(shard.velocity.angle()), 90.0, 0.01)

	shard.velocity = Vector2(500.0, 0.0)
	shard.register_strike(1)
	FireballShatter.seek(shard, enemies, 100.0)
	assert_eq(shard.velocity.angle(), 0.0, "schon getroffen")


# Daniel (25.11.2026): Splitter verfehlten ihr Ziel. Mit den Werten des Spiels trifft einer jeden
# Gegner in Sicht, egal in welcher Richtung er steht oder flieht.
func test_a_seeking_shard_hits_a_target_in_any_direction() -> void:
	var mastery := load("res://src/config/mastery/mastery_pool_config.tres") as MasteryPoolConfig
	var effects: Array[AbilityUpgradeEffect] = []
	for node_id: StringName in [&"fireball_splitterglut", &"fireball_suchsplitter"]:
		effects.append_array(mastery.find_node(node_id).effects)
	var spec := _talents(effects).shatter
	for delta_ms: float in [1000.0 / 144.0, 1000.0 / 60.0, 1000.0 / 30.0]:
		for distance: float in [40.0, 90.0, 140.0]:
			for step in 12:
				var direction := Vector2.from_angle(TAU * step / 12.0)
				var label := "%.0f ms, %.0f px, %d°" % [delta_ms, distance, step * 30]
				assert_true(_seeks_and_hits(effects, spec, direction * distance, delta_ms), label)


func test_seeking_shards_deal_their_own_share_of_the_hit() -> void:
	var flight := _flight([ShatterEffect.new()] as Array[AbilityUpgradeEffect])
	assert_almost_eq(FireballShatter.split(flight, 100.0)[0].damage_roll.damage, 35.0, 0.001)

	flight = _flight(
		[ShatterEffect.new(), SeekingShardsEffect.new()] as Array[AbilityUpgradeEffect]
	)
	assert_almost_eq(FireballShatter.split(flight, 100.0)[0].damage_roll.damage, 15.0, 0.001)


func _seeks_and_hits(
	effects: Array[AbilityUpgradeEffect], spec: ShatterEffect, offset: Vector2, delta_ms: float
) -> bool:
	var shots := DungeonFireballShots.create(FireballConfig.new())
	var shard := FireballFlight.launch(
		Vector2(1500.0, 800.0), 0.0, spec.speed_px, DamageRoll.create(10.0, false)
	)
	shard.shard_generation = 1
	shard.talents = _talents(effects)
	shard.max_range_px = spec.range_px
	shots.launch_volley([shard] as Array[FireballFlight])
	var position := shard.position + offset
	while not shots.get_flights().is_empty():
		position += offset.normalized() * 100.0 * delta_ms / 1000.0
		var step := shots.advance(delta_ms, [_candidate(position)], WORLD, Vector2.ZERO)
		if not step.hits.is_empty():
			return true
	return false


# Nachglut


func test_an_ending_puddle_explodes_but_hits_each_enemy_once_per_wait() -> void:
	var field := EmberPuddleField.new()
	var spec := FirePuddleParams.new()
	var talents := _talents([AfterglowEffect.new()] as Array[AbilityUpgradeEffect])
	for _puddle in 3:
		field.spawn(Vector2(100.0, 100.0), 100.0, spec, talents)

	var hits := field.advance(spec.duration_ms, [_candidate(Vector2(100.0, 100.0))])
	var blasts := hits.filter(func(hit: AbilityHit) -> bool: return is_equal_approx(hit.amount, 60))

	assert_eq(blasts.size(), 1)
	assert_eq(field.take_explosions().size(), 3)
	assert_eq(field.take_explosions().size(), 0)


func test_a_puddle_without_afterglow_just_ends() -> void:
	var field := EmberPuddleField.new()
	field.spawn(Vector2(100.0, 100.0), 100.0, FirePuddleParams.new())

	field.advance(99999.0, [] as Array[TargetCandidate])

	assert_eq(field.take_explosions().size(), 0)


# Letzte Glut


func test_low_life_adds_damage_and_lifesteal_to_the_next_shot() -> void:
	var shots := DungeonFireballShots.create(FireballConfig.new())
	var stats := _stats([LastEmberEffect.new()] as Array[AbilityUpgradeEffect])
	var rng := RandomNumberGenerator.new()

	assert_eq(shots.adapt(stats, 0.35).damage_per_hit, stats.damage_per_hit)
	var healthy := shots.launch_shot(stats, 0.0, Vector2.ZERO, rng)
	var adapted := shots.adapt(stats, 0.34)
	var dying := shots.launch_shot(adapted, 0.0, Vector2.ZERO, rng)

	assert_almost_eq(adapted.damage_per_hit, stats.damage_per_hit * 1.4, 0.0001)
	assert_almost_eq(dying[0].lifesteal_coefficient, healthy[0].lifesteal_coefficient * 1.5, 0.0001)


# Feuertanz


func test_moving_shortens_the_cooldown() -> void:
	var shots := DungeonFireballShots.create(FireballConfig.new())
	var stats := _stats([FireDanceEffect.new()] as Array[AbilityUpgradeEffect])
	var none: Array[TargetCandidate] = []
	shots.advance(16.0, none, WORLD, Vector2(100.0, 100.0))
	assert_eq(shots.adapt(stats, 1.0).cooldown_ms, stats.cooldown_ms)

	shots.advance(16.0, none, WORLD, Vector2(110.0, 100.0))
	assert_almost_eq(shots.adapt(stats, 1.0).cooldown_ms, stats.cooldown_ms * 0.85, 0.0001)

	shots.advance(16.0, none, WORLD, Vector2(110.0, 100.0))
	assert_eq(shots.adapt(stats, 1.0).cooldown_ms, stats.cooldown_ms)
