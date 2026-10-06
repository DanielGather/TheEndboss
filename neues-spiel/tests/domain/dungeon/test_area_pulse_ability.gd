extends GutTest

# Neu (die Referenz hat keine Tests zu FirewaveController.ts und FlameCloakController.ts): der Takt
# beider Fähigkeiten. Läuft der Takt ab, startet er neu mit dem Intervall, es wird EIN Schaden
# gewürfelt (`rollFireballDamage`), und jeder Gegner im Radius (sein eigener Radius zählt mit)
# bekommt ihn, ohne Krit-Flag (die Referenz meldet es für diese Quellen nicht). Der erste Puls kommt
# sofort nach dem Freischalten.


func _enemies(xs: Array[float]) -> Array[TargetCandidate]:
	var enemies: Array[TargetCandidate] = []
	for index in xs.size():
		enemies.append(TargetCandidate.create(str(index), Vector2(xs[index], 0.0), 24.0))
	return enemies


func _stats(damage: float = 10.0, crit_chance: float = 0.0) -> FireballCombatStats:
	return FireballCombatStats.create(damage, crit_chance, 2.0, 0.0)


func test_the_first_pulse_comes_at_once_and_hits_every_enemy_in_the_radius() -> void:
	# Radius 220 + Gegnerradius 24: bis 244.
	var pulse := AreaPulseAbility.new().advance(
		16.0,
		4000.0,
		Vector2.ZERO,
		220.0,
		_enemies([100.0, 244.0, 244.1]),
		_stats(),
		RandomNumberGenerator.new()
	)

	assert_not_null(pulse)
	assert_eq(pulse.center, Vector2.ZERO)
	assert_eq(pulse.radius, 220.0)
	assert_eq(pulse.hits.size(), 2)
	assert_eq(pulse.hits[0].target_id, "0")
	assert_eq(pulse.hits[1].target_id, "1")
	assert_eq(pulse.hits[0].amount, 10.0)
	assert_false(pulse.hits[0].is_crit)


func test_the_next_pulse_waits_for_the_interval() -> void:
	var ability := AreaPulseAbility.new()
	var rng := RandomNumberGenerator.new()
	ability.advance(16.0, 4000.0, Vector2.ZERO, 220.0, _enemies([]), _stats(), rng)

	assert_null(ability.advance(3999.0, 4000.0, Vector2.ZERO, 220.0, _enemies([]), _stats(), rng))
	assert_not_null(ability.advance(1.0, 4000.0, Vector2.ZERO, 220.0, _enemies([]), _stats(), rng))


func test_a_pulse_without_enemies_still_pulses() -> void:
	var pulse := AreaPulseAbility.new().advance(
		16.0, 4000.0, Vector2(5.0, 6.0), 220.0, _enemies([]), _stats(), RandomNumberGenerator.new()
	)

	assert_not_null(pulse)
	assert_eq(pulse.hits.size(), 0)


func test_one_roll_for_all_enemies_of_a_pulse() -> void:
	# Krit-Chance 0,5: Alle Gegner eines Pulses bekommen denselben Wurf; genau ein Wurf.
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	var twin := RandomNumberGenerator.new()
	twin.seed = 6
	var expected := 20.0 if twin.randf() < 0.5 else 10.0

	var pulse := AreaPulseAbility.new().advance(
		16.0, 4000.0, Vector2.ZERO, 220.0, _enemies([10.0, 20.0, 30.0]), _stats(10.0, 0.5), rng
	)

	for hit in pulse.hits:
		assert_eq(hit.amount, expected)
	assert_eq(rng.state, twin.state)


func test_the_center_and_radius_are_those_of_the_call() -> void:
	var pulse := AreaPulseAbility.new().advance(
		16.0,
		500.0,
		Vector2(1000.0, 0.0),
		50.0,
		_enemies([1000.0, 1100.0]),
		_stats(),
		RandomNumberGenerator.new()
	)

	assert_eq(pulse.center, Vector2(1000.0, 0.0))
	assert_eq(pulse.radius, 50.0)
	assert_eq(pulse.hits.size(), 1)
	assert_eq(pulse.hits[0].target_id, "0")
