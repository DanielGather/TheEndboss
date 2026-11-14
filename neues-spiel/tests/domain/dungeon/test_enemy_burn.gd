extends GutTest

# Neu (PRD Feuerball-Talentbaum 5, Rang 3): Brand. Ein entzündeter Gegner brennt eine Zeit lang und
# nimmt in festen Takten Schaden, je Sekunde einen Anteil des entzündenden Treffers; ein neuer
# Treffer frischt die Zeit auf, es gilt der stärkere Brand. Die Horde gibt die Takte als Treffer der
# Fähigkeit zurück, die ihn entzündet hat. Werte wie im Baum: 3 s, 15 % pro s, Takt 500 ms.


func _talents() -> FireballTalents:
	var effect := BurnEffect.new()
	effect.duration_ms = 3000.0
	effect.damage_per_s_percent = 15.0
	effect.tick_ms = 500.0
	effect.lifesteal_coefficient = 0.1
	return AbilityEffectTally.from_effects([effect] as Array[AbilityUpgradeEffect]).fireball_talents


func test_a_burn_deals_its_share_per_tick_for_its_duration() -> void:
	var burn := EnemyBurn.new()

	burn.ignite(_talents(), 100.0, &"fireball")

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
	burn.ignite(_talents(), 100.0, &"fireball")

	assert_almost_eq(burn.advance(1000.0), 15.0, 0.0001)


func test_a_new_hit_refreshes_the_time_and_the_stronger_burn_counts() -> void:
	var burn := EnemyBurn.new()
	burn.ignite(_talents(), 100.0, &"fireball")
	burn.advance(2000.0)

	burn.ignite(_talents(), 40.0, &"fireball")

	assert_eq(burn.remaining_ms, 3000.0)
	assert_almost_eq(burn.damage_per_tick, 7.5, 0.0001, "der schwächere ersetzt nicht")


func test_a_burn_keeps_its_source_and_lifesteal_coefficient() -> void:
	var burn := EnemyBurn.new()

	burn.ignite(_talents(), 100.0, &"fireball")

	assert_eq(burn.source_ability_id, &"fireball")
	assert_eq(burn.lifesteal_coefficient, 0.1)


func test_the_horde_returns_the_ticks_as_hits_of_the_igniting_ability() -> void:
	var horde := EnemyHorde.new()
	var rng := RandomNumberGenerator.new()
	var enemy := horde.spawn(EnemyFixture.build_melee(), Vector2(500.0, 500.0), rng)
	enemy.burn.ignite(_talents(), 100.0, &"fireball")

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
	var talents := _talents()
	talents.set_scorch(3000.0, 10.0, Color.YELLOW)
	talents.burn_tint = Color.RED

	assert_eq(enemy.get_condition_tint(), Color.WHITE)
	enemy.scorch(talents)
	assert_eq(enemy.get_condition_tint(), Color.YELLOW)
	enemy.burn.ignite(talents, 100.0, &"fireball")
	assert_eq(enemy.get_condition_tint(), Color.RED)


func test_the_effect_checks_itself_and_names_its_values() -> void:
	var effect := BurnEffect.new()
	var broken := BurnEffect.new()
	broken.tick_ms = 0.0

	assert_eq(effect.validate(), [] as Array[String])
	assert_false(broken.validate().is_empty())
	assert_eq(
		effect.describe_strength(UpgradeStrengthTexts.new()),
		"Gegner brennen 3 s lang, 15 % Schaden pro s"
	)
