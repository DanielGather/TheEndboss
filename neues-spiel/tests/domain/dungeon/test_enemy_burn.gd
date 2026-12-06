extends GutTest

# Brand (PRD Elemente und Zustände 6.2, Etappe 3; vorher Feuerball-Talent "Brand"): Ein entzündeter
# Gegner brennt eine Zeit lang und nimmt in festen Takten Schaden, je Sekunde einen Anteil des
# entzündenden Treffers; ein neuer Treffer frischt die Zeit auf, es gilt der stärkere Brand (ihm
# gehören Quelle und Lauffeuer). Die Horde gibt die Takte als Treffer der Fähigkeit zurück, die ihn
# entzündet hat. Werte wie der Feuerball mit Talent: 3 s, 15 % pro s, Takt 500 ms.


func _status(percent: float = 15.0, spread_count: int = 0) -> StatusParams:
	return StatusParams.create_burn(3000.0, percent, 500.0, 0.1, Color.RED, spread_count, 100.0)


func test_a_burn_deals_its_share_per_tick_for_its_duration() -> void:
	var burn := EnemyBurn.new()

	burn.ignite(_status(), 100.0, &"fireball")

	assert_true(burn.is_burning())
	assert_eq(burn.advance(499.0), 0.0, "vor dem ersten Takt")
	assert_almost_eq(burn.advance(1.0), 7.5, 0.0001, "15 % pro s, halbe Sekunde")
	var rest := 0.0
	for _step in 100:
		rest += burn.advance(50.0)
	assert_almost_eq(rest, 7.5 * 5.0, 0.0001, "insgesamt 6 Takte in 3 s")
	assert_false(burn.is_burning())


func test_a_long_frame_gives_every_tick_that_falls_into_it() -> void:
	var burn := EnemyBurn.new()
	burn.ignite(_status(), 100.0, &"fireball")

	assert_almost_eq(burn.advance(1000.0), 15.0, 0.0001)


func test_a_weaker_hit_only_refreshes_the_time() -> void:
	var burn := EnemyBurn.new()
	burn.ignite(_status(), 100.0, &"fireball")
	burn.advance(2000.0)

	burn.ignite(_status(5.0), 100.0, &"firewave")

	assert_eq(burn.remaining_ms, 3000.0)
	assert_almost_eq(burn.damage_per_tick, 7.5, 0.0001, "der schwächere ersetzt nicht")
	assert_eq(burn.source_ability_id, &"fireball", "die Quelle bleibt die des stärkeren")


func test_a_stronger_hit_takes_over_damage_and_source() -> void:
	var burn := EnemyBurn.new()
	burn.ignite(_status(5.0), 100.0, &"firewave")

	burn.ignite(_status(), 100.0, &"fireball")

	assert_almost_eq(burn.damage_per_tick, 7.5, 0.0001)
	assert_eq(burn.source_ability_id, &"fireball")


func test_a_burn_keeps_its_source_and_lifesteal_coefficient() -> void:
	var burn := EnemyBurn.new()

	burn.ignite(_status(), 100.0, &"fireball")

	assert_eq(burn.source_ability_id, &"fireball")
	assert_eq(burn.lifesteal_coefficient, 0.1)


func test_a_new_burn_after_a_spreading_one_has_gone_out_does_not_spread() -> void:
	var burn := EnemyBurn.new()
	burn.ignite(_status(15.0, 2), 100.0, &"fireball")
	burn.advance(5000.0)

	burn.ignite(_status(5.0), 100.0, &"firewave")

	assert_eq(burn.spread_count, 0)


func test_a_weaker_fireball_with_spreading_fire_still_lets_a_stronger_burn_jump() -> void:
	var burn := EnemyBurn.new()
	burn.ignite(_status(5.0), 1000.0, &"meteor_shower")

	burn.ignite(_status(15.0, 2), 100.0, &"fireball")

	assert_eq(burn.spread_count, 2)
	assert_almost_eq(burn.damage_per_tick, 25.0, 0.0001, "der stärkere Brand bleibt")
	assert_eq(burn.source_ability_id, &"meteor_shower")


func test_the_horde_returns_the_ticks_as_hits_of_the_igniting_ability() -> void:
	var horde := EnemyHorde.new()
	var rng := RandomNumberGenerator.new()
	var enemy := horde.spawn(EnemyFixture.build_melee(), Vector2(500.0, 500.0), rng)
	enemy.conditions.burn.ignite(_status(), 100.0, &"fireball")

	var step := horde.update(
		500.0,
		CircleHitbox.create(Vector2(2500.0, 1500.0), 10.0),
		DungeonConfigFixture.build_config(),
		rng
	)

	assert_eq(step.burn_hits.size(), 1)
	var hit := step.burn_hits[0]
	assert_eq(hit.target_id, str(enemy.id))
	assert_almost_eq(hit.amount, 7.5, 0.0001)
	assert_true(hit.is_burn)
	assert_eq(hit.source_ability_id, &"fireball")
	assert_eq(hit.lifesteal_coefficient, 0.1)


func test_a_burning_enemy_glows_in_the_burn_tint_before_the_scorch_tint() -> void:
	var enemy := MeleeDungeonEnemy.create(1, EnemyFixture.build_melee(), Vector2.ZERO, 0.0)
	var talents := FireballTalents.new()
	talents.set_scorch(3000.0, 10.0, Color.YELLOW)

	assert_eq(enemy.get_condition_tint(), Color.WHITE)
	enemy.scorch(talents)
	assert_eq(enemy.get_condition_tint(), Color.YELLOW)
	enemy.conditions.apply(_status(), 100.0, &"fireball", 10.0, false)
	assert_eq(enemy.get_condition_tint(), Color.RED)


func test_the_talent_checks_itself_and_names_its_bonus() -> void:
	var effect := BurnEffect.new()
	var broken := BurnEffect.new()
	broken.bonus_damage_per_s_percent = 0.0

	assert_eq(effect.validate(), [] as Array[String])
	assert_false(broken.validate().is_empty())
	assert_eq(
		effect.describe_strength(UpgradeStrengthTexts.new()),
		"Brand der Feuerbälle +10 % des Treffers pro s"
	)


func _meter(owner_id: StringName) -> DamageMeterSource:
	return DamageMeterSource.create(owner_id, DamageMeterSource.PART_DIRECT)


func test_a_burn_counts_for_the_meter_as_the_burn_part_of_its_hit() -> void:
	var burn := EnemyBurn.new()

	burn.ignite(_status(), 100.0, &"fireball", _meter(DamageMeterSource.OWNER_FIREWAVE))

	assert_eq(burn.meter_source.owner_id, DamageMeterSource.OWNER_FIREWAVE)
	assert_eq(burn.meter_source.part_id, DamageMeterSource.PART_BURN)
	assert_eq(burn.source_ability_id, &"fireball", "die Spielmechanik bleibt unberührt")


func test_a_burn_without_meter_source_counts_as_none() -> void:
	var burn := EnemyBurn.new()

	burn.ignite(_status(), 100.0, &"fireball")

	assert_null(burn.meter_source)


func test_a_weaker_hit_keeps_the_meter_source_of_the_stronger_burn() -> void:
	var burn := EnemyBurn.new()
	burn.ignite(_status(), 100.0, &"fireball", _meter(DamageMeterSource.OWNER_FIREBALL))

	burn.ignite(_status(5.0), 100.0, &"firewave", _meter(DamageMeterSource.OWNER_FIREWAVE))

	assert_eq(burn.meter_source.owner_id, DamageMeterSource.OWNER_FIREBALL)


func test_a_stronger_hit_takes_over_the_meter_source() -> void:
	var burn := EnemyBurn.new()
	burn.ignite(_status(5.0), 100.0, &"firewave", _meter(DamageMeterSource.OWNER_FIREWAVE))

	burn.ignite(_status(), 100.0, &"fireball", _meter(DamageMeterSource.OWNER_FIREBALL))

	assert_eq(burn.meter_source.owner_id, DamageMeterSource.OWNER_FIREBALL)


func test_a_stacking_burn_keeps_the_meter_source_of_the_first() -> void:
	var stacking := _status()
	stacking.burn_stacks = true
	var burn := EnemyBurn.new()
	burn.ignite(stacking, 100.0, &"fireball", _meter(DamageMeterSource.OWNER_FIREBALL))

	burn.ignite(stacking, 1000.0, &"firewave", _meter(DamageMeterSource.OWNER_FIREWAVE))

	assert_eq(burn.meter_source.owner_id, DamageMeterSource.OWNER_FIREBALL)
	assert_eq(burn.source_ability_id, &"fireball")


func test_a_caught_burn_takes_the_meter_source_of_the_dead() -> void:
	var dead := EnemyBurn.new()
	dead.ignite(_status(15.0, 2), 100.0, &"fireball", _meter(DamageMeterSource.OWNER_METEOR_SHOWER))
	var neighbour := EnemyBurn.new()

	neighbour.catch_from(dead, 1.0)

	assert_eq(neighbour.meter_source, dead.meter_source)
	assert_eq(neighbour.meter_source.part_id, DamageMeterSource.PART_BURN)
