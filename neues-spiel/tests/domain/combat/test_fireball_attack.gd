extends GutTest

# Neu, ohne TS-Vorlage: `FireballAttack` (fireball.behavior.ts in TheIdle) ohne die Darstellung:
# Abklingzeit und Abschuss. Abklingzeit und Abschuss sind getrennt (`startCooldown`/`launch`): Die
# Abklingzeit startet beim Befehl, der Feuerball erscheint erst, wenn die Cast-Animation ihn
# freigibt. Regel 9: Die Abklingzeit kommt aus `cooldown_reduction` (die Basis aus der Config), der
# Schaden aus den Charakterwerten des Abschusses. Erwartet wird von Hand gerechnet: Basis 0,5 s sind
# 500 ms, mit 40 % Verringerung 300 ms, mit 20 % 400 ms.

const TOLERANCE: float = 0.001


func _attack(speed: float = 700.0, base_cooldown_s: float = 0.5) -> FireballAttack:
	var config := FireballConfig.new()
	config.projectile_speed = speed
	config.base_cooldown_s = base_cooldown_s
	return FireballAttack.create(config)


func _stats(
	damage: float = 10.0, crit_chance: float = 0.0, crit_damage: float = 2.0
) -> FireballCombatStats:
	return FireballCombatStats.create(damage, crit_chance, crit_damage, 0.0)


func _seeded(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


# Abklingzeit


func test_a_new_attack_can_throw() -> void:
	assert_true(_attack().can_throw())


func test_starting_the_cooldown_blocks_the_next_throw_for_the_base_cooldown() -> void:
	var attack := _attack()

	attack.start_cooldown(0.0)
	assert_false(attack.can_throw())

	attack.tick(499.0)
	assert_false(attack.can_throw())
	attack.tick(1.0)
	assert_true(attack.can_throw())


func test_the_cooldown_reduction_shortens_the_wait() -> void:
	var attack := _attack()

	attack.start_cooldown(0.4)

	attack.tick(299.0)
	assert_false(attack.can_throw())
	attack.tick(1.0)
	assert_true(attack.can_throw())


func test_a_smaller_reduction_gives_a_longer_wait() -> void:
	var attack := _attack()

	attack.start_cooldown(0.2)

	attack.tick(399.0)
	assert_false(attack.can_throw())
	attack.tick(1.0)
	assert_true(attack.can_throw())


func test_the_base_cooldown_comes_from_the_config() -> void:
	var attack := _attack(700.0, 2.0)

	attack.start_cooldown(0.0)

	attack.tick(1999.0)
	assert_false(attack.can_throw())
	attack.tick(1.0)
	assert_true(attack.can_throw())


func test_the_cooldown_object_is_the_one_the_attack_uses() -> void:
	# Die Anzeige liest Restzeit und Fortschritt von dort.
	var attack := _attack()

	attack.start_cooldown(0.0)
	attack.tick(100.0)

	assert_eq(attack.cooldown.get_remaining_ms(), 400.0)
	assert_eq(attack.cooldown.get_progress(), 0.8)


# Abschuss


func test_launching_does_not_start_the_cooldown() -> void:
	# Die Abklingzeit startet beim Befehl (`start_cooldown`), nicht beim Erzeugen des Feuerballs.
	var attack := _attack()

	attack.launch(Vector2.ZERO, 0.0, _stats(), _seeded(1))

	assert_true(attack.can_throw())


func test_a_launch_starts_at_the_origin_with_the_speed_of_the_config() -> void:
	var attack := _attack(123.0)

	var flight := attack.launch(Vector2(300.0, 400.0), 0.0, _stats(), _seeded(1))

	assert_eq(flight.position, Vector2(300.0, 400.0))
	assert_almost_eq(flight.velocity.x, 123.0, TOLERANCE)
	assert_almost_eq(flight.velocity.y, 0.0, TOLERANCE)


func test_a_launch_flies_in_the_given_direction() -> void:
	var attack := _attack()

	var flight := attack.launch(Vector2.ZERO, atan2(3.0, 4.0), _stats(), _seeded(1))

	assert_almost_eq(flight.velocity.x, 560.0, TOLERANCE)
	assert_almost_eq(flight.velocity.y, 420.0, TOLERANCE)


func test_the_damage_is_rolled_at_the_launch_from_the_character_stats() -> void:
	var attack := _attack()

	var plain := attack.launch(Vector2.ZERO, 0.0, _stats(7.5, 0.0, 2.0), _seeded(1))
	var crit := attack.launch(Vector2.ZERO, 0.0, _stats(7.5, 1.0, 2.0), _seeded(1))

	assert_eq(plain.damage_roll.damage, 7.5)
	assert_false(plain.damage_roll.is_crit)
	assert_eq(crit.damage_roll.damage, 15.0)
	assert_true(crit.damage_roll.is_crit)


func test_a_launch_uses_the_given_generator_once() -> void:
	# Seed 28: erster Wurf 0,0386 (Krit bei 50 %), zweiter 0,9845 (kein Krit). Zwei Abschüsse
	# verbrauchen zwei Würfe.
	var attack := _attack()
	var rng := _seeded(28)

	var first := attack.launch(Vector2.ZERO, 0.0, _stats(10.0, 0.5), rng)
	var second := attack.launch(Vector2.ZERO, 0.0, _stats(10.0, 0.5), rng)

	assert_true(first.damage_roll.is_crit)
	assert_false(second.damage_roll.is_crit)
