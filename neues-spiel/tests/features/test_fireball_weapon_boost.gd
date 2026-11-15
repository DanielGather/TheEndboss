extends FireballWeaponTestCase

# Neu (Wunsch von Daniel vom 15.11.2026): Die Waffe des Boss-Kampfs setzt die Features der
# Schlüsselknoten um (`FireballWeapon.boost`): zusätzliche Feuerbälle je Schuss, Durchschlag,
# Explosion beim Einschlag, schnellere Feuerbälle und eine kürzere Abklingzeit.


func _use_boost(effects: Array[AbilityUpgradeEffect]) -> void:
	weapon.boost = BossFireballBoost.from_effects(effects)


func _target(target_id: int, center: Vector2, radius: float) -> CombatTarget:
	return CombatTarget.create(
		target_id, CircleHitbox.create(center, radius), CombatTarget.Kind.ADD
	)


func test_extra_projectiles_fly_with_their_angle_and_share_of_the_damage() -> void:
	var extra := AdditionalProjectilesEffect.new()
	extra.count = 2
	extra.angle_offset_deg = 25.0
	extra.damage_multiplier = 0.5
	_use_boost([extra] as Array[AbilityUpgradeEffect])

	weapon.launch(Vector2(300.0, 400.0), 0.0, stats(10.0))

	var projectiles := weapon.get_projectiles()
	assert_eq(projectiles.size(), 3)
	assert_eq(projectiles[0].flight.damage_roll.damage, 10.0)
	assert_eq(projectiles[1].flight.damage_roll.damage, 5.0)
	assert_almost_eq(projectiles[1].flight.velocity.angle(), deg_to_rad(-25.0), 0.0001)
	assert_almost_eq(projectiles[2].flight.velocity.angle(), deg_to_rad(25.0), 0.0001)


func test_a_piercing_fireball_hits_the_first_target_and_flies_on_to_the_next() -> void:
	var pierce := PiercingEffect.new()
	pierce.additional_hits = 1
	_use_boost([pierce] as Array[AbilityUpgradeEffect])
	var targets: Array[CombatTarget] = [
		_target(5, Vector2(500.0, 400.0), 20.0), _target(6, Vector2(800.0, 400.0), 20.0)
	]
	watch_signals(weapon)
	weapon.launch(Vector2(300.0, 400.0), 0.0, stats())

	advance_until_resolved(targets)

	assert_signal_emit_count(weapon, "hit_registered", 2, "erst 5, dann 6")
	assert_eq(get_signal_parameters(weapon, "hit_registered", 0)[2], 5)
	assert_eq(get_signal_parameters(weapon, "hit_registered", 1)[2], 6)


func test_without_pierce_the_first_hit_ends_the_flight() -> void:
	var targets: Array[CombatTarget] = [
		_target(5, Vector2(500.0, 400.0), 20.0), _target(6, Vector2(800.0, 400.0), 20.0)
	]
	watch_signals(weapon)
	weapon.launch(Vector2(300.0, 400.0), 0.0, stats())

	advance_until_resolved(targets)

	assert_signal_emit_count(weapon, "hit_registered", 1)


func test_an_explosion_hits_every_target_in_its_radius() -> void:
	var explosion := ExplosionOnImpactEffect.new()
	explosion.radius_px = 120.0
	explosion.damage_multiplier = 0.5
	_use_boost([explosion] as Array[AbilityUpgradeEffect])
	var targets: Array[CombatTarget] = [
		_target(5, Vector2(500.0, 400.0), 20.0), _target(6, Vector2(560.0, 470.0), 20.0)
	]
	watch_signals(weapon)
	weapon.launch(Vector2(300.0, 400.0), 0.0, stats(10.0))

	advance_until_resolved(targets)

	assert_signal_emit_count(weapon, "effect_hit_registered", 2, "beide im Radius")
	var explosion_roll := get_signal_parameters(weapon, "effect_hit_registered", 0)[1] as DamageRoll
	assert_eq(explosion_roll.damage, 5.0)


func test_a_shorter_cooldown_and_a_faster_fireball() -> void:
	var cooldown := CooldownReductionEffect.new()
	cooldown.percent = 10.0
	var speed := ProjectileSpeedBonusEffect.new()
	speed.percent = 30.0
	_use_boost([cooldown, speed] as Array[AbilityUpgradeEffect])

	weapon.start_cooldown(0.0)
	weapon.launch(Vector2.ZERO, 0.0, stats())

	var base_ms := weapon.fireball_config.base_cooldown_s * 1000.0
	assert_almost_eq(weapon.get_cooldown().get_remaining_ms(), base_ms * 0.9, 0.001)
	assert_almost_eq(
		weapon.get_projectiles()[0].flight.velocity.length(),
		weapon.fireball_config.projectile_speed * 1.3,
		0.001
	)
